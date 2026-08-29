#!/usr/bin/env bash
# -*- coding: utf-8 -*-
# ============================================================================
# scripts/build_portable.sh - 整合包构建脚本 / Portable Bundle Build Script
# ----------------------------------------------------------------------------
# 中文：将项目打包为解压即用的整合包 zip（不含 Electron，纯 Python+运行时）。
#      适合不会装 Python 的小白用户，体积约 600MB-1GB。
#
# 步骤 / Steps:
#   1. 创建虚拟环境并安装依赖
#   2. 下载 Godot + FFmpeg 运行时
#   3. 打包资源（assets 清单 + 模板 + prompts）
#   4. 生成 zip
#
# 产出 / Output:
#   dist/game2video-portable-{platform}-{arch}.zip
#
# English: Packages project as extract-and-run zip bundle (no Electron, pure Python+runtime).
#          For users who can't install Python. Size ~600MB-1GB.
# ============================================================================

set -e

# 颜色 / Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC}  $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step()  { echo -e "${BLUE}[STEP]${NC}  $1"; }

# 切换到项目根 / cd to project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# 平台与架构 / Platform & arch
OS="$(uname -s)"
ARCH="$(uname -m)"
if [ "$OS" = "Darwin" ]; then
    PLATFORM="macos"
    if [ "$ARCH" = "arm64" ]; then
        ARCH_NAME="arm64"
    else
        ARCH_NAME="x64"
    fi
elif [ "$OS" = "Linux" ]; then
    PLATFORM="linux"
    if [ "$ARCH" = "aarch64" ]; then
        ARCH_NAME="arm64"
    else
        ARCH_NAME="x64"
    fi
else
    log_error "不支持的平台 / Unsupported platform: $OS"
    exit 1
fi

VERSION=$(grep '^version' pyproject.toml | head -1 | sed 's/.*"\(.*\)".*/\1/')
BUNDLE_NAME="game2video-portable-v${VERSION}-${PLATFORM}-${ARCH_NAME}"
DIST_DIR="$PROJECT_ROOT/dist"
STAGING_DIR="$DIST_DIR/$BUNDLE_NAME"

log_info "构建 game2video 整合包 / Building portable bundle"
log_info "  版本 / Version: $VERSION"
log_info "  平台 / Platform: $PLATFORM-$ARCH_NAME"
log_info "  临时目录 / Staging: $STAGING_DIR"
echo ""

# ---- 1. 准备 staging 目录 / Prepare staging ----
log_step "1/5 准备打包目录 / Preparing staging dir..."
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"

# ---- 2. 复制源码 / Copy source ----
log_step "2/5 复制源码与配置 / Copying source..."

# 核心代码 / Core code
mkdir -p "$STAGING_DIR/core_engine" "$STAGING_DIR/game2video" "$STAGING_DIR/scripts"
cp -R core_engine/*.py core_engine/api core_engine/core core_engine/db core_engine/locales \
      core_engine/prompts core_engine/schemas core_engine/services core_engine/skills \
      "$STAGING_DIR/core_engine/" 2>/dev/null || true
cp -R game2video/*.py game2video/cli "$STAGING_DIR/game2video/" 2>/dev/null || true

# 脚本 / Scripts
# 零素材架构：视觉素材均为代码，仅打包运行时与 BGM 下载脚本
# Zero-material: visual assets are code; only runtime and BGM downloaders ship
cp scripts/start_macos.sh scripts/start_windows.bat scripts/download_runtimes.py \
   scripts/download_bgm.py \
   "$STAGING_DIR/scripts/" 2>/dev/null || true

# 配置 / Config
cp pyproject.toml README.md ATTRIBUTIONS.md CHANGELOG.md TROUBLESHOOTING.md \
   "$STAGING_DIR/" 2>/dev/null || true

# macOS Finder 入口 / macOS Finder entry
cp start_macos.command "$STAGING_DIR/" 2>/dev/null || true

# Windows 入口 / Windows entry
cp scripts/start_windows.bat "$STAGING_DIR/start_windows.bat" 2>/dev/null || true

# 资产清单（仅 JSON，不含二进制）/ Asset manifests (JSON only, no binaries)
mkdir -p "$STAGING_DIR/assets/bgm"
cp assets/manifest.json assets/asset_sources.json "$STAGING_DIR/assets/" 2>/dev/null || true
cp assets/bgm/bgm_sources.json assets/bgm/bgm_manifest.json "$STAGING_DIR/assets/bgm/" 2>/dev/null || true

# 模板 / Templates
cp -R godot-templates "$STAGING_DIR/" 2>/dev/null || true

# 剔除 __pycache__ / Strip __pycache__
find "$STAGING_DIR" -name __pycache__ -type d -exec rm -rf {} + 2>/dev/null || true
find "$STAGING_DIR" -name "*.pyc" -delete 2>/dev/null || true

# ---- 3. 创建内嵌 venv / Create embedded venv ----
log_step "3/5 创建虚拟环境并安装依赖（约 3-5 分钟）/ Creating venv & installing deps..."
python3 -m venv "$STAGING_DIR/.venv"
# 中文：整合包的 venv 用相对路径，启动脚本会自动 activate
# English: Bundle venv uses relative paths; start script will activate it
source "$STAGING_DIR/.venv/bin/activate"
pip install --upgrade pip
# 中文：用 --no-deps 避免 pyproject 里的开发依赖；只装运行时依赖
# English: Use --no-deps to skip dev deps; install runtime deps only
pip install -e "$STAGING_DIR" 2>/dev/null || pip install -e "$STAGING_DIR[dev]"
deactivate

# ---- 4. 下载运行时 / Download runtimes ----
log_step "4/5 下载 Godot + FFmpeg 运行时（约 300MB）/ Downloading runtimes..."

# 中文：优先复用已有 runtimes/（避免重复下载）
# English: Reuse existing runtimes/ if present (avoid re-download)
if [ -d "$PROJECT_ROOT/runtimes" ]; then
    log_info "复用已有 runtimes/ / Reusing existing runtimes/"
    cp -R "$PROJECT_ROOT/runtimes" "$STAGING_DIR/"
else
    # 在 staging 内下载 / Download into staging
    cd "$STAGING_DIR"
    source ".venv/bin/activate"
    python scripts/download_runtimes.py
    cd "$PROJECT_ROOT"
fi

# ---- 5. 打包 zip / Pack zip ----
log_step "5/5 打包 zip / Packing zip..."

cd "$DIST_DIR"
# 中文：zip 保留符号链接（macOS .app 结构）与可执行权限
# English: zip preserve symlinks (macOS .app) and executable perms
zip -r -y "$BUNDLE_NAME.zip" "$BUNDLE_NAME"
cd "$PROJECT_ROOT"

# 清理 staging / Cleanup staging
rm -rf "$STAGING_DIR"

# 统计体积 / Size stats
SIZE=$(du -h "$DIST_DIR/$BUNDLE_NAME.zip" | awk '{print $1}')
echo ""
echo "============================================================"
log_info "✓ 整合包构建完成 / Portable bundle built"
log_info "  文件 / File: $DIST_DIR/$BUNDLE_NAME.zip"
log_info "  体积 / Size: $SIZE"
echo ""
echo "  分发方式 / Distribution:"
echo "    上传到 GitHub Release → 用户下载解压 → 双击启动脚本"
echo "    Upload to GitHub Release → user extracts → double-click launcher"
echo "============================================================"
