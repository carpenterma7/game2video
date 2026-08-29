#!/usr/bin/env bash
# -*- coding: utf-8 -*-
# ============================================================================
# scripts/start_macos.sh - macOS 一键启动脚本 / macOS One-Click Launcher
# ----------------------------------------------------------------------------
# 中文：双击或终端执行即可启动 game2video 完整应用（后端 + 前端）。
#      面向"整合包"分发场景：用户下载 zip 解压后，双击本脚本即用。
#
# 使用方式 / Usage:
#   1. 终端：./scripts/start_macos.sh
#   2. Finder：右键 start_macos.command → 打开（首次需在"隐私与安全性"中允许）
#   3. 双击 start_macos.command（需先 chmod +x，本仓库已处理）
#
# 前置条件 / Prerequisites:
#   - macOS 11.0+
#   - Python 3.11+（或本整合包内嵌的 Python）
#   - Godot 4.4.1（脚本会自动下载到 runtimes/）
#   - FFmpeg（脚本会自动下载到 runtimes/）
#
# English: Double-click or run from terminal to start game2video.
#          Designed for "portable bundle" distribution: extract zip, run this script.
# ============================================================================

set -e  # 任意命令失败立即退出 / Exit on any error

# ---- 颜色与日志 / Colors & Logging ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'  # No Color

log_info()  { echo -e "${GREEN}[INFO]${NC}  $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step()  { echo -e "${BLUE}[STEP]${NC}  $1"; }

# ---- 切换到项目根目录 / cd to project root ----
# 中文：脚本可能在 scripts/ 下被调用，需要回到项目根
# English: Script may be invoked from scripts/, cd back to project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

log_info "game2video 启动中 / Starting game2video..."
log_info "项目根目录 / Project root: $PROJECT_ROOT"
echo ""

# ---- 1. 检测 Python / Detect Python ----
log_step "1/5 检测 Python 环境 / Detecting Python..."

# 优先使用内嵌 .venv（整合包场景）/ Prefer embedded .venv (bundle scenario)
if [ -d "$PROJECT_ROOT/.venv" ]; then
    log_info "发现内嵌虚拟环境 / Found embedded venv"
    source "$PROJECT_ROOT/.venv/bin/activate"
    PYTHON="python"
else
    # 使用系统 Python / Use system Python
    if command -v python3 &> /dev/null; then
        PYTHON="python3"
    elif command -v python &> /dev/null; then
        PYTHON="python"
    else
        log_error "未找到 Python！请安装 Python 3.11+ / Python not found! Install Python 3.11+"
        log_error "下载 / Download: https://www.python.org/downloads/"
        read -p "按回车退出 / Press Enter to exit..."
        exit 1
    fi
fi

# 验证 Python 版本 / Verify Python version
PY_VERSION=$($PYTHON --version 2>&1 | awk '{print $2}')
PY_MAJOR=$(echo "$PY_VERSION" | cut -d. -f1)
PY_MINOR=$(echo "$PY_VERSION" | cut -d. -f2)
if [ "$PY_MAJOR" -lt 3 ] || ([ "$PY_MAJOR" -eq 3 ] && [ "$PY_MINOR" -lt 11 ]); then
    log_error "Python 版本过低: $PY_VERSION，需要 3.11+"
    log_error "Python version too low: $PY_VERSION, requires 3.11+"
    read -p "按回车退出 / Press Enter to exit..."
    exit 1
fi
log_info "✓ Python $PY_VERSION ($PYTHON)"

# ---- 2. 检测并安装依赖 / Detect & install dependencies ----
log_step "2/5 检测依赖 / Checking dependencies..."

# 中文：通过 import 测试关键依赖是否已安装
# English: Test if key deps are installed via import
if ! $PYTHON -c "import fastapi, uvicorn, typer" 2>/dev/null; then
    log_warn "首次运行，正在安装 Python 依赖（约 2-5 分钟）..."
    log_warn "First run, installing Python dependencies (~2-5 min)..."

    # 优先用内嵌 venv；否则尝试 pip install --user
    # Prefer embedded venv; else try pip install --user
    if [ -d "$PROJECT_ROOT/.venv" ]; then
        $PYTHON -m pip install --upgrade pip
        $PYTHON -m pip install -e "$PROJECT_ROOT"
    else
        # 创建虚拟环境避免污染系统 Python / Create venv to avoid polluting system Python
        log_info "创建虚拟环境 / Creating virtual environment..."
        $PYTHON -m venv "$PROJECT_ROOT/.venv"
        source "$PROJECT_ROOT/.venv/bin/activate"
        $PYTHON -m pip install --upgrade pip
        $PYTHON -m pip install -e "$PROJECT_ROOT"
        PYTHON="python"
    fi
    log_info "✓ Python 依赖安装完成 / Python dependencies installed"
else
    log_info "✓ Python 依赖已就绪 / Python dependencies ready"
fi

# ---- 3. 检测 Godot 运行时 / Detect Godot runtime ----
log_step "3/5 检测 Godot 引擎 / Detecting Godot engine..."

GODOT_APP="$PROJECT_ROOT/runtimes/godot/Godot.app"
if [ -d "$GODOT_APP" ]; then
    log_info "✓ Godot 已存在 / Godot exists: $GODOT_APP"
else
    log_warn "Godot 未找到，正在下载（约 200MB）..."
    log_warn "Godot not found, downloading (~200MB)..."
    $PYTHON "$PROJECT_ROOT/scripts/download_runtimes.py" --godot || {
        log_error "Godot 下载失败 / Godot download failed"
        log_error "请手动下载 Godot 4.4.1 到 runtimes/godot/ / Please manually download Godot 4.4.1 to runtimes/godot/"
    }
fi

# ---- 4. 检测 FFmpeg / Detect FFmpeg ----
log_step "4/5 检测 FFmpeg / Detecting FFmpeg..."

FFMPEG_BIN="$PROJECT_ROOT/runtimes/ffmpeg/ffmpeg"
if [ -f "$FFMPEG_BIN" ] && [ -x "$FFMPEG_BIN" ]; then
    log_info "✓ FFmpeg 已存在 / FFmpeg exists"
else
    log_warn "FFmpeg 未找到，正在下载（约 100MB）..."
    log_warn "FFmpeg not found, downloading (~100MB)..."
    $PYTHON "$PROJECT_ROOT/scripts/download_runtimes.py" --ffmpeg || {
        log_error "FFmpeg 下载失败 / FFmpeg download failed"
    }
fi

# 清除 macOS quarantine（首次运行 Gatekeeper 拦截）/ Clear quarantine attr
if command -v xattr &> /dev/null; then
    log_info "清除 macOS 隔离属性 / Clearing macOS quarantine..."
    xattr -cr "$GODOT_APP" 2>/dev/null || true
    xattr -cr "$FFMPEG_BIN" 2>/dev/null || true
fi

# ---- 5. 启动服务 / Start services ----
log_step "5/5 启动 game2video / Starting game2video..."
echo ""

# 中文：启动 FastAPI 核心引擎（端口 7878），后台运行
# English: Start FastAPI core engine (port 7878), run in background
log_info "启动核心引擎（FastAPI @ :7878）/ Starting core engine..."

# 优先尝试启动 Electron 前端（如已构建）/ Prefer Electron frontend if built
ELECTRON_BIN="$PROJECT_ROOT/frontend/node_modules/.bin/electron"
FRONTEND_BUILT="$PROJECT_ROOT/frontend/out/index.html"

if [ -d "$PROJECT_ROOT/frontend/node_modules" ] && [ -f "$FRONTEND_BUILT" ]; then
    # 启动后端 + Electron / Start backend + Electron
    log_info "检测到前端已构建，启动 Electron 桌面应用 / Frontend built, launching Electron app"

    # 后台启动后端 / Start backend in background
    $PYTHON -m uvicorn core_engine.server:app --host 127.0.0.1 --port 7878 --log-level info &
    BACKEND_PID=$!
    log_info "后端进程 PID: $BACKEND_PID"

    # 等待后端就绪 / Wait for backend ready
    log_info "等待后端就绪 / Waiting for backend ready..."
    for i in {1..30}; do
        if curl -s "http://127.0.0.1:7878/api/health" | grep -q "ok\|degraded" 2>/dev/null; then
            log_info "✓ 后端已就绪 / Backend ready"
            break
        fi
        sleep 1
    done

    # 启动 Electron / Launch Electron
    cd "$PROJECT_ROOT/frontend"
    npx electron . &
    ELECTRON_PID=$!
    log_info "Electron 进程 PID: $ELECTRON_PID"

    # 等待任一进程退出 / Wait for either process to exit
    wait -n $BACKEND_PID $ELECTRON_PID 2>/dev/null || true

    # 清理 / Cleanup
    log_info "应用退出，清理进程 / App exited, cleaning up..."
    kill $BACKEND_PID 2>/dev/null || true
    kill $ELECTRON_PID 2>/dev/null || true
else
    # 无 Electron，启动 Web 模式 / No Electron, start Web mode
    log_warn "前端未构建或未安装，启动 Web 模式 / Frontend not built, starting Web mode"
    log_info "访问 / Visit: http://127.0.0.1:7878"

    # 中文：FastAPI 直接托管前端静态文件（需 frontend 已 build 到 frontend/out）
    # English: FastAPI serves frontend static files (requires frontend built to frontend/out)
    exec $PYTHON -m uvicorn core_engine.server:app --host 127.0.0.1 --port 7878 --log-level info
fi
