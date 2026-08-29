# 📦 整合包分发指南 / Portable Bundle Distribution Guide

> 中文：game2video 整合包是面向"不会装 Python 的用户"的解压即用版本。包含完整 Python 运行环境、Godot、FFmpeg 与全部依赖。
> English: The portable bundle is an extract-and-run version for users who can't install Python. Includes full Python env, Godot, FFmpeg, all deps.

---

## 🎯 为什么需要整合包 / Why Portable Bundle

**最大拉新漏斗损失点**：根据 MoneyPrinterTurbo/NarratoAI 等同类项目经验，**60-80% 的潜在用户在"环境搭建"阶段流失**（Python 版本冲突、虚拟环境、依赖装不上、Godot 路径配置等）。

game2video 提供 3 种安装方式，按上手难度递增 / game2video offers 3 install methods, by increasing difficulty:

| 方式 | 体积 | 上手难度 | 目标用户 |
|---|---|---|---|
| 🟢 **整合包**（推荐 / Recommended）| 600MB-1GB | ⭐ 双击即用 | 不会装 Python 的小白用户 / Non-technical users |
| 🟡 PyPI + 源码 | 50MB | ⭐⭐⭐ 需装 Python | 开发者 / Developers |
| 🔴 源码 clone | 50MB | ⭐⭐⭐⭐ 需懂 git | 贡献者 / Contributors |

---

## 🚀 用户使用流程 / User Flow

### 步骤 1：下载整合包 / Download Bundle

从 GitHub Releases 下载对应平台的 zip / Download platform-specific zip from GitHub Releases:

- **macOS (Apple Silicon M1/M2/M3/M4)**: `game2video-portable-v0.1.0-macos-arm64.zip`
- **macOS (Intel)**: `game2video-portable-v0.1.0-macos-x64.zip`
- **Windows x64**: `game2video-portable-v0.1.0-windows-x64.zip`
- **Linux x64**: `game2video-portable-v0.1.0-linux-x64.zip`

### 步骤 2：解压 / Extract

```bash
# macOS / Linux
unzip game2video-portable-v0.1.0-macos-arm64.zip
cd game2video-portable-v0.1.0-macos-arm64

# Windows
# 右键 zip → 解压到当前文件夹
```

### 步骤 3：双击启动 / Double-Click to Start

| 平台 | 启动文件 | 说明 |
|---|---|---|
| **macOS** | `start_macos.command` | 首次右键 → 打开（绕过 Gatekeeper） |
| **Windows** | `start_windows.bat` | 直接双击 |
| **Linux** | `scripts/start_macos.sh` | 终端运行 `./scripts/start_macos.sh` |

### 步骤 4：访问应用 / Access App

启动后浏览器自动打开 / After launch, browser opens automatically:

```
http://127.0.0.1:7878
```

首次启动会自动下载运行时（Godot + FFmpeg，约 300MB）/ First launch auto-downloads runtimes (~300MB).

### 步骤 5（可选）：CLI 与 Ex_IDE 手写模式 / Optional: CLI & Ex_IDE

整合包含完整 `g2v` CLI（激活包内 `.venv` 后可用，18 个命令组）。高级用户可绕过 UI，用 **Ex_IDE 手写模式**（手写故事 → 手写代码 → TTS → 成片，零 LLM 成本）出片：
The bundle ships the full `g2v` CLI (18 command groups, available after activating the bundled `.venv`). Advanced users can bypass the UI with the **Ex_IDE hand-written mode** (story → code → TTS → video, zero LLM cost):

```bash
g2v ex-ide init
# 手写 Ex_IDE/stories/*.md 与 Ex_IDE/handwritten/<故事名>/main.gd + storyboard.json
g2v ex-ide run
```

详见仓库 `docs/EX_IDE_GUIDE.md` / See `docs/EX_IDE_GUIDE.md` in the repository.

---

## 🏗️ 维护者：如何构建整合包 / Maintainer: How to Build

### 自动构建（推荐）/ Auto Build (Recommended)

CI 已配置 GitHub Actions，push tag `v*` 时自动构建整合包并上传到 Release:

```bash
git tag v0.1.1
git push origin v0.1.1
# CI 自动在 macOS/Windows/Linux 各跑一遍，产出对应平台整合包
```

### 手动构建 / Manual Build

```bash
# 在项目根目录运行 / Run from project root
bash scripts/build_portable.sh

# 产出 / Output
# dist/game2video-portable-v0.1.0-{platform}-{arch}.zip
```

构建脚本会 / Build script will:
1. 创建 staging 目录
2. 复制源码 + 配置 + 资产清单（不含素材二进制）
3. 创建内嵌 venv 并安装依赖
4. 下载 Godot + FFmpeg 运行时
5. 打包为 zip

> ⚠️ 维护者注意 / Maintainer note: 零素材架构下，整合包需包含代码素材库 `assets/code_assets/`（165+ 个 .gd 源码 + JSON 清单，渲染管线的角色/兵器/场景/特效全部来自这里）；当前 `build_portable.sh` 尚未复制该目录，构建支持 Ex_IDE / 代码素材的整合包前需补上。
> Under the zero-material architecture the bundle must include `assets/code_assets/` (165+ .gd sources + JSON manifests — the render pipeline's entire visual library); `build_portable.sh` does not copy it yet and needs updating first.

---

## 📐 整合包目录结构 / Bundle Structure

```
game2video-portable-v0.1.0-macos-arm64/
├── start_macos.command          # ← macOS 双击入口
├── start_windows.bat            # ← Windows 双击入口（跨平台冗余）
├── .venv/                       # ← 内嵌 Python 虚拟环境（~150MB）
│   ├── bin/
│   └── lib/
├── runtimes/                    # ← 运行时二进制（~300MB）
│   ├── godot/
│   │   └── Godot.app/           # macOS bundle / Windows: godot.exe
│   └── ffmpeg/
│       ├── ffmpeg
│       └── ffprobe
├── core_engine/                 # ← 后端源码
├── game2video/                  # ← CLI/SDK 源码
├── scripts/
│   ├── start_macos.sh           # 实际启动逻辑
│   ├── start_windows.bat
│   ├── download_runtimes.py     # 运行时下载器（缺失时调用）
│   └── download_bgm.py          # BGM 下载器（可选）
├── assets/                      # 素材（零素材架构：代码素材 + BGM 清单）
│   ├── code_assets/             # 代码素材库（165+ 个 .gd 源码 + JSON 清单）※见上方维护者注意
│   └── bgm/
│       ├── bgm_sources.json
│       └── bgm_manifest.json
├── godot-templates/             # 场景模板
├── pyproject.toml
├── README.md
├── ATTRIBUTIONS.md
├── CHANGELOG.md
└── TROUBLESHOOTING.md
```

---

## ⚠️ 注意事项 / Notes

### macOS Gatekeeper

整合包未签名，首次运行会被 Gatekeeper 拦截 / Bundle is unsigned; Gatekeeper blocks first run:

1. 右键 `start_macos.command` → **打开** / Right-click → **Open**
2. 弹窗点 **打开** / Click **Open** in dialog
3. 或终端运行 `xattr -cr /path/to/game2video-portable-*`

### Windows SmartScreen

整合包未签名，首次运行会被 SmartScreen 拦截 / Bundle is unsigned; SmartScreen blocks first run:

1. 弹窗点 **更多信息** / Click **More info**
2. 点 **仍要运行** / Click **Run anyway**

### 防病毒误报

Python 打包的二进制可能被杀毒软件误报 / Python-packaged binaries may trigger AV false positives:
- 将整合包目录加入杀毒白名单 / Add bundle dir to AV whitelist
- 或使用 PyPI 源码方式安装 / Or install from PyPI source instead

### 素材与 BGM / Assets & BGM

**视觉素材已全部代码化**：165+ 个角色/兵器/场景/特效均为 GDScript 代码素材（`assets/code_assets/`），随源码分发，没有二进制素材需要下载。
**Visual assets are pure code now**: 165+ procedural .gd assets live in `assets/code_assets/` and ship with the source — no binary asset downloads.

BGM 为可选下载 / BGM is optional:
- 命令行：`python scripts/download_bgm.py`
- 或前端「素材」页面 / Or the frontend Materials page

### 开发者提示 / Developer Note

源码仓库另提供交互式开发管理菜单 `./dev.sh`（全栈开发 / 打包 / 测试 / 清理等 29 项功能），面向贡献者，**不随整合包分发**；整合包用户通过 `start_macos.command` / `start_windows.bat` 启动。
The source repo also ships an interactive dev menu `./dev.sh` (full-stack dev / build / test / clean — 29 items) for contributors; it is **NOT part of the bundle**. Bundle users launch via `start_macos.command` / `start_windows.bat`.

### 更新

整合包不自动更新。检查新版本 / Bundle does NOT auto-update. Check new versions at:
- https://github.com/carpenterma7/game2video/releases
