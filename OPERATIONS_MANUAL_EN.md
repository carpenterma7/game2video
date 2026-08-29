# game2video System Operation Manual (English Edition)

> **Document Version**: v1.0 ｜ **Created**: 2026-07-07 ｜ **Applies To**: game2video 0.1.0 (Standalone MVP)
> **Target Audience**: End users, content creators, integration developers, operators
> **Companion Docs**: [CLI Reference](./docs/CLI_REFERENCE.md), [Ex_IDE Mode Workbook](./docs/EX_IDE_GUIDE.md), [Code Assets Catalog](./docs/CODE_ASSETS.md)
> **Chinese Edition**: [OPERATIONS_MANUAL_ZH.md](./OPERATIONS_MANUAL_ZH.md)

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [Environment Setup](#2-environment-setup)
3. [Project Structure](#3-project-structure)
4. [Configuration Guide](#4-configuration-guide)
5. [Startup Methods](#5-startup-methods)
6. [Usage](#6-usage)
7. [System Features](#7-system-features)
8. [Key Points and Cautions](#8-key-points-and-cautions)
9. [Troubleshooting](#9-troubleshooting)
10. [CLI Command Reference](#10-cli-command-reference)
11. [Ex_IDE Mode](#11-ex_ide-mode)

---

## 1. System Overview

### 1.1 Project Positioning

**game2video** is an **AI-driven interactive content generation system built on a game engine**. Users describe their needs in natural language, an AI (LLM) generates GDScript code that drives the Godot engine to render, and **the same project outputs both video and game forms**. Everything runs locally (except LLM API calls; no online account required).

The system offers **three ways to use it**: the **Electron desktop UI** (graphical interface, see Section 6.1), the **g2v CLI** (command line, see Section 6.2 and Chapter 10), and **Ex_IDE mode** (a pure-CLI pipeline coded in external AI IDEs, with zero LLM cost during rendering; see Chapter 11).

> game2video 是基于 AI 驱动游戏引擎的互动内容生成系统。

### 1.2 Core Value

| Value Point | Description |
|---|---|
| **Cost & Speed Advantage** | Replaces "diffusion model frame-by-frame generation" with "LLM code generation + local game engine rendering". 60s video cost < ¥1.5 (vs Sora ¥6+), takes 5-8 minutes |
| **Dual-Output Generational Moat** | The same Godot project outputs both watchable video and interactive game, with only ~7% incremental cost doubling the value |
| **Local & Private** | Standalone MVP, no account, no cloud upload, all data stays on your machine (except LLM API calls) |
| **Controllable & Iterative** | Output is an "executable content program" — code is editable, templates adjustable, regeneration supported |
| **Full Bilingual (zh/en)** | Frontend, CLI, and API error messages all support both Chinese and English |

### 1.3 Dual-Output Feature

```
User requirement (natural language)
        ↓
AI (LLM) generates GDScript code
        ↓
Godot engine loads & executes
        ↓
Same project, polymorphic output:
  ├── Video mode: --write-movie recording → MP4 video (passive viewing)
  └── Game mode:  --export-release export → Web game (active interaction)
```

**Core thesis**: The system does not output "video" but an "executable content program". Video is one rendering output of this program; a game is another runtime form of it. This is a generational gap that diffusion models (which generate pixels, not code) cannot cross.

### 1.4 Technical Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│  Electron Main Process (Node.js)                                │
│  ├─ Window management (BrowserWindow)                            │
│  ├─ Python Sidecar process management (child_process.spawn)      │
│  ├─ System integration: file dialogs/notifications/drag/native   │
│  │  menu/tray                                                    │
│  ├─ App lifecycle (start Python on launch, cleanup on exit)      │
│  └─ Auto-update (electron-updater, optional)                     │
├─────────────────────────────────────────────────────────────────┤
│  React + TypeScript Renderer (Electron WebView)                  │
│  ├─ Creation home (prompt input + template + output modes)       │
│  ├─ Project management (list/detail/history)                     │
│  ├─ Generation progress (SSE real-time push)                     │
│  ├─ Video preview (HTML5 video)                                  │
│  ├─ Game trial play (iframe embedded WebAssembly game)           │
│  └─ Settings (LLM/paths/templates/language switch)               │
├─────────────────────────────────────────────────────────────────┤
│  Communication: IPC (Electron main ↔ renderer) + HTTP/SSE (↔ Py)│
├─────────────────────────────────────────────────────────────────┤
│  Python Core Engine (FastAPI, localhost:7878)                    │
│  ├─ /api/*        REST endpoints (project/render/asset/config)   │
│  ├─ /sse/*        SSE progress push                              │
│  ├─ LLM engine (GLM-5.2 + multi-provider abstraction)            │
│  ├─ Godot executor (local subprocess, timeout + resource limits) │
│  ├─ Dual-output engine (Movie Maker recording + Web export)       │
│  ├─ Asset management (local CC0 library)                         │
│  ├─ Post-production (FFmpeg + edge-tts)                          │
│  ├─ Auto-repair loop (errors back to LLM, up to 3 rounds)        │
│  └─ Local storage (SQLite + filesystem)                          │
├─────────────────────────────────────────────────────────────────┤
│  Local Runtime                                                   │
│  ├─ Godot 4.4.1+ (headless, bundled or standalone)               │
│  ├─ FFmpeg 6.x (bundled)                                         │
│  ├─ Asset directory (CC0 models/textures/audio)                  │
│  └─ Output directory (video/game/project files)                  │
└─────────────────────────────────────────────────────────────────┘
```

### 1.5 Tech Stack Overview

| Component | Choice | Version |
|---|---|---|
| Game Engine | Godot Engine | 4.4.1+ |
| Primary LLM | GLM-5.2 (Zhipu AI) | Latest |
| LLM Abstraction | Self-built Provider interface (GLM/DeepSeek/Claude/Ollama) | - |
| Desktop Shell | Electron | 30+ |
| Frontend | React + TypeScript | 18 / 5.x |
| UI Library | Ant Design | 5.x |
| State Management | Zustand | 4.x |
| Build Tool | Vite + electron-vite | 5.x |
| Core Engine | Python + FastAPI | 3.12 / 0.110+ |
| Database | SQLite | 3.45+ |
| Video Processing | FFmpeg | 6.x |
| TTS | edge-tts (Microsoft free) | 6.1+ |
| CLI Framework | Typer + Rich | 0.12+ / 13.7+ |
| Frontend i18n | react-i18next | 14.x |
| CLI/Backend i18n | Python gettext | Built-in |
| Python Packaging | PyInstaller | 6.x |
| Desktop Packaging | electron-builder | 24+ |

---

## 2. Environment Setup

### 2.1 Prerequisites

| Item | Minimum | Recommended | Purpose |
|---|---|---|---|
| OS | macOS 12 / Windows 10 / Ubuntu 22.04 | macOS 14 / Windows 11 / Ubuntu 24.04 | Run desktop app |
| CPU | 8 cores | Apple M2 / 12 cores+ | Local rendering |
| Memory | 16 GB | 32 GB | High-res video rendering |
| Storage | 30 GB free | 80 GB SSD | Asset library + outputs |
| GPU | Optional (CPU headless works) | NVIDIA RTX 3060 / Apple Silicon | Accelerate rendering |
| Python | 3.11 | **3.12** | Core engine, CLI, SDK |
| Node.js | 20 LTS | 22 LTS | Frontend dev & build |
| Godot | **4.4.1 stable** | 4.4.1+ | Engine rendering & export |
| FFmpeg | 6.0 | 6.x | Video post-production |
| Git | 2.40+ | Latest | Clone source |

> Note: The packaged desktop app bundles Python engine, Godot runtime, and FFmpeg — **end users do not need to install these**. The following steps are for **developers** and **source builders**.

### 2.2 macOS Installation Steps

```bash
# 1. Install Homebrew if missing / 如未安装 Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Install base tools / 安装基础工具
brew install node python@3.12 ffmpeg git

# 3. Download Godot 4.4.1 Stable / 下载 Godot 4.4.1 Stable
# Official page: https://godotengine.org/download/macos/
# Or via command line / 或命令行下载:
curl -L -o Godot.zip https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_macos.universal.zip
unzip Godot.zip
# Drag Godot.app into /Applications / 将 Godot.app 拖入 /Applications
# Executable path / 可执行文件路径:
#   /Applications/Godot.app/Contents/MacOS/Godot

# 4. Install Godot export templates (required for Web export)
# 安装 Godot 导出模板（Web 导出必需）
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --export-templates-install

# 5. Verify / 验证
node --version          # >= v20.x
python3 --version       # >= 3.12
ffmpeg -version         # >= 6.0
"/Applications/Godot.app/Contents/MacOS/Godot" --version   # 4.4.1.stable
```

### 2.3 Windows Installation Steps

```powershell
# 1. Install winget (built-in on Windows 10 1809+)
#    或使用 Chocolatey: https://chocolatey.org
# Install winget (Windows 10 1809+ 自带)

# 2. Install base tools / 安装基础工具
winget install OpenJS.NodeJS Python.Python.3.12 Gyan.FFmpeg Git.Git

# 3. Download Godot 4.4.1 Stable / 下载 Godot 4.4.1 Stable
# Download URL / 下载地址:
#   https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_win64.exe
# Recommended location: C:\Tools\godot\godot.exe / 建议路径

# 4. Install export templates / 安装导出模板
C:\Tools\godot\godot.exe --headless --export-templates-install

# 5. Verify / 验证
node --version          # >= v20.x
python --version        # >= 3.12
ffmpeg -version         # >= 6.0
C:\Tools\godot\godot.exe --version   # 4.4.1.stable
```

> Windows Note: After installing FFmpeg, add its `bin` directory to the system `PATH` environment variable; otherwise explicitly set `paths.ffmpeg_bin` to an absolute path in `config.json`.

### 2.4 Linux Installation Steps (Ubuntu/Debian)

```bash
# 1. Update package manager / 更新包管理器
sudo apt update

# 2. Install base tools / 安装基础工具
sudo apt install -y nodejs python3.12 python3.12-venv python3-pip ffmpeg git

# 3. Download Godot 4.4.1 Stable / 下载 Godot 4.4.1 Stable
wget https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip
unzip Godot_v4.4.1-stable_linux.x86_64.zip
sudo mv Godot_v4.4.1-stable_linux.x86_64 /usr/local/bin/godot
sudo chmod +x /usr/local/bin/godot

# 4. Install export templates / 安装导出模板
godot --headless --export-templates-install

# 5. Verify / 验证
node --version          # >= v20.x
python3 --version       # >= 3.12
ffmpeg -version         # >= 6.0
godot --version         # 4.4.1.stable
```

> For headless Linux servers, always add `--headless`; for pure CLI servers use `xvfb-run -a godot ...` to provide a virtual display.

### 2.5 Get Source & Install Dependencies

```bash
# 1. Clone repository / 克隆仓库
git clone https://github.com/carpenterma7/game2video.git
cd game2video

# 2. Frontend dependencies / 前端依赖
npm install

# Core runtime deps / 核心运行时依赖
npm install antd zustand axios @ant-design/icons react-i18next i18next
# Dev deps / 开发依赖
npm install -D @types/node electron-builder

# 3. Python core engine deps / Python 核心引擎依赖
cd core_engine
python3.12 -m venv venv
source venv/bin/activate     # Windows: venv\Scripts\activate
pip install -e "..[dev]"     # Install game2video package + dev deps
# Or runtime-only / 或仅安装运行时:
# pip install -r requirements.txt
```

### 2.6 Verify Installation

```bash
# 1. Use built-in doctor command / 使用内置诊断命令
g2v doctor
# Expected output / 预期输出:
# ✓ Python 3.12.x
# ✓ game2video 0.1.0
# ✓ Godot 4.4.1 (/usr/local/bin/godot)
# ✓ FFmpeg 6.x
# ✓ GLM-5.2 connected (latency: 230ms)    ← API Key must be configured first
# ✓ Export templates installed (Web)
# ✓ Assets library: N items
# ✓ Templates: 8 available
# ✓ SQLite: ~/.config/game2video/game2video.db
# All checks passed

# 2. Manually verify Python engine / 手动验证 Python 引擎
cd core_engine && source venv/bin/activate
uvicorn server:app --port 7878
# In another terminal / 另开终端:
curl http://localhost:7878/api/health
# Expected: {"status":"ok","godot":"4.4.1"}
```

---

## 3. Project Structure

### 3.1 Top-Level Directory Layout

```
game2video/
├── docs/                       # Documentation / 文档目录
├── electron/                   # Electron main process / Electron 主进程
│   ├── main.ts                 # Main entry / 主进程入口
│   ├── preload.ts              # Preload (IPC bridge) / 预加载脚本（IPC 桥）
│   ├── python-manager.ts       # Python sidecar manager / Python sidecar 管理
│   ├── ipc-handlers.ts         # IPC handlers / IPC 处理器
│   └── menu.ts                 # Native menu / 原生菜单
├── src/                        # React renderer / React 渲染进程
│   ├── main.tsx                # React entry / React 入口
│   ├── App.tsx
│   ├── pages/                  # Pages / 页面
│   │   ├── Home.tsx            # Creation home / 创作主页
│   │   ├── Projects.tsx        # Project management / 项目管理
│   │   ├── Preview.tsx         # Video/game preview / 视频/游戏预览
│   │   └── Settings.tsx        # Settings / 设置
│   ├── components/             # Components / 组件
│   ├── services/               # API calls / API 调用
│   ├── stores/                 # Zustand state / Zustand 状态
│   ├── locales/                # i18n locales / 前端 i18n 语言包
│   └── types/                  # TypeScript types / TypeScript 类型
├── core_engine/                # Python core engine / Python 核心引擎
│   ├── server.py               # FastAPI entry / FastAPI 入口
│   ├── api/                    # REST routes / REST 路由
│   ├── services/               # Business services / 业务服务
│   │   ├── llm/                # LLM engine / LLM 引擎
│   │   ├── agent.py            # Agent orchestration / Agent 编排
│   │   ├── godot_runner.py     # Godot local runner / Godot 本地执行
│   │   ├── video_recorder.py   # Video recorder / 视频录制
│   │   ├── game_exporter.py    # Game exporter / 游戏导出
│   │   ├── postprocess.py      # Post-production / 后期合成
│   │   ├── asset_manager.py    # Asset manager / 资产管理
│   │   ├── visual_qa.py        # Visual QA / 视觉质检
│   │   └── repair_loop.py      # Auto-repair loop / 自动修复闭环
│   ├── models/                 # SQLAlchemy models / SQLAlchemy 模型
│   ├── schemas/                # Pydantic schemas / Pydantic 模型
│   ├── prompts/                # LLM prompts / LLM 提示词
│   ├── skills/                 # Skill definitions / Skill 定义
│   ├── core/                   # Config & utils / 配置/工具
│   │   ├── config.py
│   │   ├── paths.py
│   │   └── i18n.py             # Python gettext utility / i18n 工具
│   ├── locales/                # Python i18n translations / Python i18n 翻译
│   └── db.py                   # SQLite
├── game2video/                 # CLI/SDK package / CLI/SDK 包
│   ├── cli/                    # Typer commands / Typer 命令
│   ├── sdk/                    # Client implementations / Client 实现
│   ├── models.py               # SDK data models / SDK 数据模型
│   ├── client.py               # Client abstract / Client 抽象
│   ├── sync.py                 # Sync wrapper / 同步包装
│   └── exceptions.py           # Exception hierarchy / 异常层次
├── godot-templates/            # Godot scene templates / Godot 场景模板
│   ├── education/
│   ├── dataviz/
│   ├── marketing/
│   ├── story/
│   ├── nature/
│   ├── city/
│   ├── festival/
│   └── process/
├── assets/                     # CC0 asset library / CC0 资产库
├── outputs/                    # Default output dir / 默认输出目录
├── build/                      # Build configs / 打包配置
│   ├── electron-builder.yml
│   └── pyinstaller.spec
├── scripts/                    # Helper scripts / 辅助脚本
├── tests/                      # Tests / 测试
├── config.json                 # Root default config / 项目根默认配置
├── pyproject.toml              # Python package config / Python 包配置
├── package.json                # Node package config / Node 包配置
└── README.md
```

### 3.2 Module Responsibilities

| Module | Path | Responsibility |
|---|---|---|
| Electron Main | `electron/` | Window mgmt, Python sidecar lifecycle, native system capabilities |
| React Renderer | `src/` | UI, SSE progress display, video/game preview |
| Python Core Engine | `core_engine/` | REST/SSE API, LLM calls, Godot execution, dual-output, post-production |
| CLI/SDK Package | `game2video/` | `g2v` CLI tool, Python SDK (embedded/remote dual-mode) |
| Scene Templates | `godot-templates/` | 8 preset Godot template projects; AI fills in details |
| Asset Library | `assets/` | CC0 models, textures, audio; `manifest.json` index |
| Build Config | `build/` | PyInstaller spec, electron-builder config |

### 3.3 Key Files

| File | Description |
|---|---|
| `config.json` | Root default config; runtime config lives in user data dir (see 4.1) |
| `pyproject.toml` | Python package metadata, deps, `g2v` CLI entry point, build config |
| `package.json` | Node deps and scripts (`dev`/`build:win`/`python:dev` etc.) |
| `core_engine/server.py` | FastAPI entry, listens on `localhost:7878` |
| `core_engine/core/config.py` | Cross-platform config load/save, user data dir location |
| `core_engine/core/paths.py` | Data/output/asset/template path management (incl. PyInstaller frozen handling) |
| `core_engine/services/llm/provider.py` | LLM Provider abstract base class |
| `core_engine/services/llm/glm_provider.py` | GLM-5.2 (OpenAI-compatible) Provider implementation |
| `core_engine/services/agent.py` | Agent orchestration: LLM generates GDScript code package |
| `core_engine/services/video_recorder.py` | Godot Movie Maker video recording |
| `core_engine/services/game_exporter.py` | Godot Web game export |
| `core_engine/services/repair_loop.py` | Error-to-LLM auto-repair (up to 3 rounds) |
| `game2video/cli/main.py` | Typer CLI main entry |
| `game2video/sdk/embedded.py` | EmbeddedClient (in-process direct call to core engine) |
| `game2video/sdk/remote.py` | RemoteClient (HTTP to remote service) |

### 3.4 Runtime Data Directory

App runtime data is stored in a cross-platform unified location:

| Platform | Path |
|---|---|
| macOS | `~/Library/Application Support/game2video/` |
| Windows | `%APPDATA%\game2video\` |
| Linux | `~/.config/game2video/` |

Directory contents:
```
{userData}/
├── config.json          # App config (LLM/paths/etc.)
├── game2video.db        # SQLite database
├── projects/{id}/       # Godot project files (code package)
├── outputs/{id}/        # Render outputs (video/game)
│   ├── video.mp4
│   ├── raw.avi
│   ├── game/
│   │   ├── index.html
│   │   ├── index.wasm
│   │   └── index.pck
│   └── narration.mp3
└── logs/
```

---

## 4. Configuration Guide

### 4.1 config.json Structure

CLI/SDK and the Electron app **share the same** `config.json`, located as in 3.4. Full structure:

```json
{
  "_comment": "game2video default configuration - user modifiable",
  "llm": {
    "provider": "glm",
    "providers": {
      "glm":      { "type": "openai_compatible", "base_url": "https://open.bigmodel.cn/api/paas/v4/", "api_key": "", "model": "glm-5.2",           "name": "GLM-5.2" },
      "deepseek": { "type": "openai_compatible", "base_url": "https://api.deepseek.com/v1/",          "api_key": "", "model": "deepseek-chat",       "name": "DeepSeek Chat" },
      "claude":   { "type": "anthropic",         "base_url": "",                                       "api_key": "", "model": "claude-sonnet-4-5",   "name": "Claude Sonnet 4.5" },
      "ollama":   { "type": "openai_compatible", "base_url": "http://localhost:11434/v1/",             "api_key": "ollama", "model": "qwen2.5:32b",    "name": "Ollama Qwen2.5" }
    }
  },
  "paths": {
    "godot_bin": "",
    "ffmpeg_bin": "",
    "projects_dir": "",
    "outputs_dir": ""
  },
  "render": {
    "default_resolution": "1080p",
    "default_fps": 30,
    "timeout_seconds": 600
  },
  "tts": {
    "voice_zh": "zh-CN-XiaoxiaoNeural",
    "voice_en": "en-US-JennyNeural"
  },
  "i18n": {
    "language": "",
    "_comment_lang": "Empty means follow system locale"
  }
}
```

**Field Reference**:

| Field | Type | Description |
|---|---|---|
| `llm.provider` | string | Active Provider key (`glm`/`deepseek`/`claude`/`ollama`) |
| `llm.providers.{key}.type` | string | Provider type: `openai_compatible` or `anthropic` |
| `llm.providers.{key}.base_url` | string | API base URL (empty for Anthropic default) |
| `llm.providers.{key}.api_key` | string | API Key (**keep safe; do not commit to VCS**) |
| `llm.providers.{key}.model` | string | Model name |
| `paths.godot_bin` | string | Godot executable absolute path; empty = search PATH |
| `paths.ffmpeg_bin` | string | FFmpeg executable path; empty = search PATH |
| `paths.projects_dir` | string | Project file storage dir; empty = userData/projects |
| `paths.outputs_dir` | string | Output dir; empty = userData/outputs |
| `render.default_resolution` | string | Default resolution: `720p`/`1080p`/`4k` |
| `render.default_fps` | int | Default FPS |
| `render.timeout_seconds` | int | Per-render timeout (seconds), default 600 |
| `tts.voice_zh` | string | Chinese TTS voice (edge-tts) |
| `tts.voice_en` | string | English TTS voice |
| `i18n.language` | string | UI language; empty string follows system locale |

### 4.2 LLM Provider Configuration

#### 4.2.1 GLM-5.2 (Default Recommended)

Directly accessible in mainland China, strong Chinese, cost-effective.

```bash
# Set via CLI / 通过 CLI 设置
g2v config set llm.providers.glm.api_key "your-zhipu-api-key"
g2v config set llm.provider glm

# Test connection / 测试连接
g2v llm test glm
```

Get API Key: register at Zhipu Open Platform https://open.bigmodel.cn/ and create an API Key in the console.

#### 4.2.2 DeepSeek

```bash
# Configure DeepSeek / 设置 DeepSeek
g2v config set llm.providers.deepseek.api_key "your-deepseek-api-key"
g2v config set llm.provider deepseek
g2v llm test deepseek
```

Get API Key: https://platform.deepseek.com/

#### 4.2.3 Claude (Anthropic)

```bash
# Configure Claude / 设置 Claude
g2v config set llm.providers.claude.api_key "your-anthropic-api-key"
g2v config set llm.provider claude
g2v llm test claude
```

Get API Key: https://console.anthropic.com/ . Requires a proxy for access from mainland China.

#### 4.2.4 Ollama (Local Model)

For fully offline scenarios; install Ollama and pull a model first:

```bash
# 1. Install Ollama / 安装 Ollama (https://ollama.com)
# macOS: brew install ollama
# Linux: curl -fsSL https://ollama.com/install.sh | sh

# 2. Pull model / 拉取模型
ollama pull qwen2.5:32b

# 3. Start Ollama service / 启动 Ollama 服务
ollama serve    # Listens on localhost:11434 by default

# 4. Configure game2video / 配置 game2video
g2v config set llm.provider ollama
g2v llm test ollama
```

#### 4.2.5 Switch & Inspect

```bash
# List all providers status / 列出所有 Provider 状态
g2v llm list
# ┌──────────┬────────────────────┬───────────────┬────────┐
# │ Provider │ Model              │ Status        │ Active │
# ├──────────┼────────────────────┼───────────────┼────────┤
# │ glm      │ glm-5.2            │ ✅ connected  │ ★      │
# │ deepseek │ deepseek-chat      │ ⚠ no key      │        │
# │ claude   │ claude-sonnet-4-5  │ ⚠ no key      │        │
# │ ollama   │ qwen2.5:32b        │ ❌ offline    │        │
# └──────────┴────────────────────┴───────────────┴────────┘

# Test all / 测试全部
g2v llm test --all

# Switch default / 切换默认
g2v llm use deepseek
```

### 4.3 Path Configuration

On first launch, the app guides Godot path configuration. You can also set it manually:

```bash
# macOS
g2v config set paths.godot_bin "/Applications/Godot.app/Contents/MacOS/Godot"

# Windows
g2v config set paths.godot_bin "C:\\Tools\\godot\\godot.exe"

# Linux
g2v config set paths.godot_bin "/usr/local/bin/godot"

# FFmpeg (if not in PATH) / FFmpeg 如未在 PATH 中
g2v config set paths.ffmpeg_bin "/usr/local/bin/ffmpeg"

# Custom output directory / 自定义输出目录
g2v config set paths.outputs_dir "/Users/me/g2v-outputs"
```

> **Tip**: Empty means auto-search from system `PATH`; if `godot` runs directly in your terminal, no configuration needed.

### 4.4 Language Configuration

The system fully supports bilingual Chinese/English across four layers:

| Layer | Solution | Switch Method |
|---|---|---|
| Frontend UI | react-i18next | Settings page language dropdown, persisted to `localStorage` |
| CLI Output | Python gettext | `--lang zh\|en` global flag / `G2V_LANG` env var |
| API Error Messages | Accept-Language middleware | HTTP `Accept-Language: zh-CN` or `en-US` |
| Code Comments | Bilingual comment spec | Mandatory convention (dev agreement) |

**Language Priority** (high → low):

```
Explicit (--lang / Settings page selection)
        ↓
Env var (G2V_LANG)
        ↓
Config file (i18n.language)
        ↓
System locale
        ↓
Default Chinese
```

```bash
# Set CLI output language / 设置 CLI 输出语言
g2v --lang en generate "solar system"     # English output
g2v --lang zh generate "太阳系"            # Chinese output

# Env var (suitable for CI) / 环境变量（适合 CI）
export G2V_LANG=en
g2v generate "solar system"

# Persist to config / 持久化到配置
g2v config set i18n.language "en-US"
```

### 4.5 Configuration Priority

Overall config priority (high → low):

1. **CLI options**: `--config`, `--remote`, `--api-key`, etc.
2. **Env vars**: `G2V_CONFIG`, `G2V_REMOTE`, `G2V_LLM_API_KEY`, `G2V_GODOT_BIN`, `G2V_LANG`, etc.
3. **Config file**: `config.json`
4. **Code defaults**

Common env vars quick reference:

```bash
G2V_CONFIG=/path/to/config.json          # Specify config file
G2V_REMOTE=http://server:7878            # Remote mode
G2V_API_KEY=xxx                          # Remote auth
G2V_FORMAT=json                          # Output format
G2V_NO_COLOR=1                           # Disable color
G2V_LLM_API_KEY=xxx                      # Quick-set GLM key
G2V_GODOT_BIN=/path/to/godot             # Quick-set Godot path
G2V_LANG=en                              # Output language
G2V_PROFILE=work                         # Config profile
```

### 4.6 Multiple Profiles (Advanced)

Supports multiple config sets (e.g. personal/work/different LLMs):

```bash
# Create work profile / 创建 work profile
g2v config init --profile work

# Use work profile / 使用 work profile
g2v generate "xxx" --profile work

# Via env var / 通过环境变量
export G2V_PROFILE=work
```

Config directory becomes:
```
~/.config/game2video/
├── config.json          # Default profile
├── config.work.json     # Work profile
└── config.test.json
```

---

## 5. Startup Methods

### 5.1 Development Mode (Frontend HMR + Python Debug)

For developers modifying source code and viewing effects in real time.

```bash
# Terminal 1: Start Python core engine (dev mode, auto-reload)
# 终端 1：启动 Python 核心引擎（开发模式，自动重载）
cd core_engine && source venv/bin/activate
uvicorn server:app --reload --port 7878

# Terminal 2: Start Electron frontend (HMR)
# 终端 2：启动 Electron 前端（HMR 热更新）
npm run dev
```

Or combined into a single command (using `concurrently`):

```bash
# Start both frontend and Python / 同时启动前端与 Python
npm run dev:all
```

Key scripts in `package.json`:

```json
{
  "scripts": {
    "dev": "electron-vite dev",
    "build": "electron-vite build",
    "preview": "electron-vite preview",
    "build:win": "electron-vite build && electron-builder --win",
    "build:mac": "electron-vite build && electron-builder --mac",
    "build:linux": "electron-vite build && electron-builder --linux",
    "python:dev": "cd core_engine && uvicorn server:app --reload --port 7878",
    "python:build": "cd core_engine && pyinstaller server.spec"
  }
}
```

**Verification Checklist**:

- [ ] Electron window opens, showing React UI
- [ ] UI calls `GET http://localhost:7878/api/health` returns `{"status":"ok"}`
- [ ] Settings page can save GLM API Key to `config.json`
- [ ] Settings page can detect Godot path validity
- [ ] UI auto-refreshes after editing React code
- [ ] uvicorn auto-reloads after editing Python code

### 5.2 Production Mode (Packaged)

For end users; no Node.js/Python environment required.

#### 5.2.1 Build Desktop App

```bash
# 1. Package Python core engine as single executable
# 打包 Python 核心引擎为单可执行文件
cd core_engine
pyinstaller ../build/pyinstaller.spec --distpath ../build/python-dist
cd ..

# 2. Package Electron desktop app
# 打包 Electron 桌面应用
npm run build:mac     # macOS dmg
npm run build:win     # Windows nsis
npm run build:linux   # Linux AppImage + deb
```

Output location `dist/`:
- macOS: `game2video-0.1.0-mac.dmg`
- Windows: `game2video-0.1.0-win.exe` (NSIS installer)
- Linux: `game2video-0.1.0-linux.AppImage`, `.deb`

#### 5.2.2 Install & Launch

- **macOS**: Double-click `.dmg`, drag game2video to `Applications`, then double-click to launch
- **Windows**: Double-click `.exe` to install, launch from Start Menu
- **Linux**: `chmod +x game2video-0.1.0-linux.AppImage && ./game2video-0.1.0-linux.AppImage`

First-launch wizard:
1. Select/detect Godot path (if not bundled)
2. Fill in GLM API Key
3. Choose UI language (zh/en)
4. Enter the creation home page

### 5.3 CLI Startup

CLI mode requires no Electron; pure command-line operation, suitable for scripting, CI/CD, server scenarios.

#### 5.3.1 Install via pip

```bash
# Install game2video package (provides g2v command)
# 安装 game2video 包（含 g2v 命令）
pip install game2video

# Verify / 验证
g2v version
# game2video 0.1.0
# Engine: Godot 4.4.1
# Python: 3.12.x
# Path: /usr/local/lib/python3.12/site-packages/game2video
```

#### 5.3.2 Install from Source (Dev Version)

```bash
cd game2video
pip install -e .            # Editable install / 可编辑安装
# Or build wheel / 或构建 wheel
pip install build
python -m build
pip install dist/game2video-0.1.0-py3-none-any.whl
```

#### 5.3.3 Standalone Executable Without Python

```bash
# Bundle g2v as single binary via PyInstaller
# 用 PyInstaller 打包 g2v 为单文件
pyinstaller --onefile --name g2v game2video/cli/main.py
./dist/g2v generate "solar system"
```

#### 5.3.4 Start HTTP Service Mode

```bash
# Start HTTP service for remote calls
# 启动 HTTP 服务（供远程调用）
g2v serve --port 7878 --host 127.0.0.1

# Daemon mode / 后台守护进程
g2v serve --port 7878 --daemon

# With auth / 带认证
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# Other machines can call via remote mode
# 此时其他机器可通过 remote 模式调用
g2v generate "solar system" --remote http://server:7878 --api-key secret123
```

---

## 6. Usage

### 6.0 Usage Modes Overview

The system provides **three ways to use it**, all sharing the same local rendering stack (Godot Movie Maker + FFmpeg + TTS) and asset library:

| Mode | Entry | Code Source | Best For |
|---|---|---|---|
| **Electron desktop UI** | Desktop app (see 6.1) | LLM-generated | End users, content creators |
| **g2v CLI** | `g2v` command (see 6.2 and Chapter 10) | LLM-generated | Scripting / CI/CD, integration developers |
| **Ex_IDE mode** | `g2v ex-ide` command (see Chapter 11) | Written & debugged in external AI IDEs (Codex / Trae / WorkBuddy, etc.) | Developers chasing zero LLM cost in rendering and fine-grained code control |

This chapter is organized around three calling forms — GUI / CLI / SDK (the SDK is the programmatic interface of the CLI); Ex_IDE mode is a standalone handwritten-code pipeline, covered in Chapter 11.

### 6.1 GUI Usage (Electron Desktop App)

#### 6.1.1 Creation Home Flow

```
Open game2video app
    ↓
[1] Creation Home
    ├─ Prompt input box: describe what you want in natural language
    ├─ Template picker: choose from 8 categories (or let AI auto-select)
    ├─ Output modes: ☑ Video  ☑ Game
    ├─ Resolution: 720p / 1080p / 4k
    └─ [Generate] button
    ↓
[2] Generation Progress (SSE real-time push)
    Shows stages: agent → test → render → postprocess → done
    Shows progress %, current message, auto-repair attempts
    ↓
[3] Preview Page (on completion)
    ├─ Video preview (HTML5 video player)
    ├─ Game trial play (iframe loading local Web game)
    ├─ Cost stats: ¥X.XX (LLM token fee)
    └─ Download button: export MP4 / game package
    ↓
[4] Project Management
    History project list; view/delete/regenerate
```

#### 6.1.2 Example: Generate Solar System Educational Video

1. Open the game2video desktop app
2. In the prompt box, enter: `Generate a solar system planet motion educational video with click-to-explore each planet`
3. Select template `education/solar_system`
4. Tick both "Video" and "Game" output modes
5. Select resolution `1080p`
6. Click the "Generate" button
7. Wait 5-8 minutes; real-time progress is shown
8. On completion, preview the video; click "Trial Play" to experience the interactive version in an iframe
9. Click "Download" to save MP4 and game package locally

#### 6.1.3 Settings Page

The Settings page provides:

- **LLM Config**: Switch Provider, fill API Key, test connection
- **Path Config**: Godot/FFmpeg path detection and setup
- **Template Management**: View/enable/disable templates
- **Language Switch**: Chinese/English toggle, takes effect immediately
- **Render Params**: Default resolution, FPS, timeout
- **TTS Voice**: Choose Chinese/English narration voice

### 6.2 CLI Usage

#### 6.2.1 Basic Generation

```bash
# Basic generation (default: video + game)
# 基本生成（默认输出视频+游戏）
g2v generate "Generate a solar system planet motion educational video"

# Specify template and output dir / 指定模板与输出目录
g2v generate "Introduce our smartwatch" -t marketing/product_showcase -o ./marketing/

# Video only, JSON output for scripting / 仅视频，JSON 输出便于程序解析
g2v generate "Q3 sales data bar chart" -t dataviz/bar_chart_3d --video-only --format json | jq .video_path

# Read from stdin (pipe) / 从 stdin 读取（管道）
echo "Birthday wish for Xiao Ming" | g2v generate --stdin -t festival/birthday_card

# Async mode, returns job_id immediately / 异步模式，立即返回 job_id
g2v generate "Complex story" --async --format json
# Output / 输出: {"job_id":"abc123","status":"queued"}

# Stream progress / 流式进度
g2v generate "Solar system" --stream
# stderr: [agent] 30% Generating code...
# stderr: [render] 70% Recording video...
# stdout: {"video_path":"...","game_path":"...","cost_cny":1.15}

# Remote service / 远程服务
g2v generate "xxx" --remote http://server:7878 --api-key xxx

# Dry-run preview (no render) / 预览代码不渲染
g2v generate "Solar system" --dry-run -o ./preview/
```

#### 6.2.2 Batch Generation

Input file formats: plain text or JSONL:

```bash
# Batch generate marketing videos / 批量生成营销视频
g2v batch -i marketing_prompts.txt -t marketing/product_showcase -o ./marketing/ --concurrency 2

# JSONL with per-task template / JSONL 带模板配置
g2v batch -i tasks.jsonl -o ./outputs/ --report report.json --continue-on-error

# Resume from checkpoint / 断点续跑
g2v batch -i tasks.jsonl --resume report.json -o ./outputs/

# Pipeline / 管道
cat prompts.txt | g2v batch --stdin -o ./outputs/
```

`tasks.jsonl` example:
```json
{"prompt": "Solar system education", "template": "education/solar_system", "name": "solar"}
{"prompt": "Sales data", "template": "dataviz/bar_chart_3d", "name": "q3-sales"}
{"prompt": "Birthday wish", "template": "festival/birthday_card", "name": "ming-birthday"}
```

#### 6.2.3 Configuration Management

```bash
# Interactive init / 交互式初始化
g2v config init

# Set single value / 设置单项
g2v config set llm.providers.glm.api_key "your-key"
g2v config set llm.provider glm
g2v config set paths.godot_bin /usr/local/bin/godot
g2v config set render.default_resolution 1080p

# Get single value / 读取单项
g2v config get llm.provider
# Output / 输出: glm

# List all (API key masked) / 列出全部（API Key 脱敏）
g2v config list

# Show config file path / 显示配置文件路径
g2v config path
# Output / 输出: /Users/xxx/Library/Application Support/game2video/config.json
```

#### 6.2.4 Project & Job Management

```bash
# Project list / 项目列表
g2v project list --limit 20

# Project detail / 项目详情
g2v project show <project_id>

# Delete project / 删除项目
g2v project delete <project_id> --yes

# Export project code package / 导出项目代码包
g2v project export <project_id> -o ./project.zip

# Render job status / 渲染任务状态
g2v render status <render_id>

# List renders / 列出任务
g2v render list --status done --limit 20

# Cancel render / 取消任务
g2v render cancel <render_id>

# Download result / 下载结果
g2v render download <render_id> --type video -o ./video.mp4
g2v render download <render_id> --type game -o ./game/
```

#### 6.2.5 Asset & Template Queries

```bash
# Search assets / 搜索资产
g2v asset search "planet" --type character

# List assets / 列出资产
g2v asset list --type environment --limit 50

# Asset detail / 资产详情
g2v asset info <asset_id>

# List templates / 列出模板
g2v template list --category education

# Template detail / 模板详情
g2v template show education/solar_system

# Validate custom template / 验证自定义模板
g2v template validate ./my_template/
```

#### 6.2.6 Environment Diagnosis

```bash
# Full environment check / 完整环境诊断
g2v doctor
# ✓ Python 3.12.1
# ✓ game2video 0.1.0
# ✓ Godot 4.4.1 (/usr/local/bin/godot)
# ✓ FFmpeg 6.1
# ✓ GLM-5.2 connected (latency: 230ms)
# ✓ Export templates installed (Web)
# ✓ Assets library: 247 items
# ✓ Templates: 8 available
# ✓ SQLite: /Users/xxx/.../game2video.db
# ✗ Ollama: not running (optional)
# All checks passed (1 warning)
```

### 6.3 SDK Usage (Python `import game2video`)

The SDK offers **embedded** and **remote** modes.

#### 6.3.1 Install

```bash
pip install game2video
```

#### 6.3.2 Example 1: Basic Generation (Async)

```python
# Async basic generation / 异步基本生成
import game2video
import asyncio

async def main():
    # embedded mode: in-process direct call to core engine
    # embedded 模式：同进程直调核心引擎
    client = game2video.Client.embedded()
    result = await client.generate(game2video.GenerateRequest(
        prompt="Solar system planet motion education",
        template_id="education/solar_system",
        output_modes=["video", "game"],
        output_dir="./outputs"
    ))
    print(result.video_path)   # ./outputs/xxx/video.mp4
    print(result.game_path)    # ./outputs/xxx/game/index.html
    print(f"Cost: ¥{result.cost_cny}")

asyncio.run(main())
```

#### 6.3.3 Example 2: Sync Convenience Call

```python
# Sync wrapper (for scripting) / 同步包装（适合脚本场景）
from game2video import ClientSync, GenerateRequest

client = ClientSync()
result = client.generate(GenerateRequest(prompt="Solar system", output_dir="./out"))
print(result.video_path)
```

#### 6.3.4 Example 3: Stream Progress

```python
# Stream progress events / 流式进度
import game2video
import asyncio

async def main():
    client = game2video.Client.embedded()
    async for event in client.generate_stream(
        game2video.GenerateRequest(prompt="Solar system")
    ):
        # Print progress in real time / 实时打印进度
        print(f"\r{event.stage} {event.progress*100:.0f}% {event.message}", end="")
    # Final result is in the last done event
    # 最终结果在最后一个 done 事件

asyncio.run(main())
```

#### 6.3.5 Example 4: Batch Processing

```python
# Concurrent batch / 并发批处理
import game2video
import asyncio

async def batch():
    client = game2video.Client.embedded()
    prompts = ["Solar system", "Cell structure", "Water cycle"]
    tasks = [client.generate_async(game2video.GenerateRequest(prompt=p)) for p in prompts]
    job_ids = await asyncio.gather(*tasks)
    # Poll status / 轮询状态
    for jid in job_ids:
        while True:
            s = await client.render_status(jid)
            if s.status in ("done", "failed"):
                break
            await asyncio.sleep(5)

asyncio.run(batch())
```

#### 6.3.6 Example 5: Remote Mode

```python
# Remote mode: connect to g2v serve-launched service
# 远程模式：连接 g2v serve 启动的服务
import game2video

client = game2video.Client.remote("https://g2v.example.com", api_key="xxx")
result = await client.generate(game2video.GenerateRequest(prompt="xxx"))
```

#### 6.3.7 Example 6: dry-run Code Preview

```python
# dry-run: generate code without rendering
# dry-run：只生成代码不渲染
result = await client.generate(game2video.GenerateRequest(
    prompt="Solar system",
    dry_run=True
))
# result.content_graph can be inspected; no video_path
```

#### 6.3.8 Context Manager

```python
# Recommended: with statement for resource cleanup
# 推荐用法：with 语句确保资源清理

# Async / 异步
async with game2video.Client.embedded() as client:
    result = await client.generate(...)

# Sync / 同步
with ClientSync() as client:
    result = client.generate(...)
```

#### 6.3.9 Integration Scenario Example

```python
# E-commerce: auto-generate product demo videos
# 电商系统自动生成产品演示视频
from game2video import Client, GenerateRequest

async def generate_product_video(product):
    client = Client.embedded()
    result = await client.generate(GenerateRequest(
        prompt=f"Generate a demo video for {product.name}, selling points: {product.features}",
        template_id="marketing/product_showcase",
        output_modes=["video"],
        output_dir=f"./videos/{product.id}/"
    ))
    return result.video_path
```

---

## 7. System Features

### 7.1 Dual-Output Technology (Video + Game)

#### 7.1.1 Implementation Principle

The same AI-generated Godot project code branches via `Engine.is_in_movie_maker_mode()`: rendering enters the cinematic path, while export enters the interactive path:

```gdscript
# Mandatory skeleton in main.gd / main.gd 强制骨架
extends Node3D

func _ready():
    if Engine.is_in_movie_maker_mode():
        # Video mode: AI-orchestrated camera & actions
        # 视频模式：AI 编排的摄像机与动作
        _run_cinematic()
    else:
        # Game mode: user interaction / 游戏模式：用户交互
        _enable_gameplay()

func _run_cinematic():
    # AI fills here / AI 填充
    pass

func _enable_gameplay():
    # AI fills here / AI 填充
    pass
```

#### 7.1.2 Video Path

```bash
# Godot Movie Maker non-real-time recording (headless)
# Godot Movie Maker 非实时录制（headless）
godot --headless --path {project} \
      --write-movie output.avi \
      --resolution 1920x1080 \
      --fixed-fps 30
# Then FFmpeg converts to MP4 (H.264) + TTS narration + subtitles
```

#### 7.1.3 Game Path

```bash
# Godot export Web game (WebAssembly)
# Godot 导出 Web 游戏包（WebAssembly）
godot --headless --path {project} \
      --export-release "Web" index.html
# Outputs 5 files: index.html / index.wasm / index.js / index.pck / index.audio.worklet.js
```

#### 7.1.4 Key Metrics

| Metric | Target |
|---|---|
| Dual-output success rate | > 80% |
| Incremental cost | < 10% (vs video-only) |
| Video recording 60s@1080p | < 5 minutes |
| Web game export | < 1 minute |

### 7.2 Template-First Strategy

**Problem**: JAMER data shows LLM from-scratch generation of large Godot projects has only a 5.7% pass rate.

**Solution**: AI fills details on preset scene templates instead of generating from scratch. The system bundles 8 MVP template categories:

| Template ID | Name | Category | Video Duration | Interaction Type |
|---|---|---|---|---|
| `education/solar_system` | Solar System | Education | 60-90s | Click to explore |
| `dataviz/bar_chart_3d` | 3D Bar Chart | Data Viz | 30-60s | Hover to view |
| `marketing/product_showcase` | Product Showcase | Marketing | 30-60s | Rotate to view |
| `story/character_drama` | Character Drama | Story | 90-120s | Dialogue choice |
| `nature/ecosystem` | Ecosystem | Nature | 60s | Click creature |
| `city/aerial_tour` | Aerial Tour | City | 60s | Free viewpoint |
| `festival/birthday_card` | Birthday Card | Festival | 15-30s | Click surprise |
| `process/workflow_flow` | Workflow Flow | Process | 30-60s | Click node |

Template structure spec:
```
godot-templates/{category}/{name}/
├── project.godot              # Project config / 项目配置
├── export_presets.cfg         # Web export preset / Web 导出 preset
├── scenes/main.tscn           # Main scene (preset nodes) / 主场景（含预置节点）
├── scripts/
│   ├── main.gd                # Root (dual-output skeleton) / 根脚本（双输出骨架）
│   ├── cinematic.gd           # Cinematic template / 视频编排模板
│   └── gameplay.gd            # Gameplay template / 交互逻辑模板
├── assets/                    # Template-specific assets / 模板专用资产
├── tests/test_main.gd         # GdUnit4 tests / GdUnit4 测试
├── template.json              # Metadata / 模板元数据
└── README.md                  # Fill guide for AI / 给 AI 的填充指南
```

`template.json` example:
```json
{
  "id": "education/solar_system",
  "name": "Solar System",
  "category": "education",
  "description": "Display the eight planets in motion; supports click-to-explore planet details",
  "default_duration": 60,
  "fill_points": [
    {"name": "planets", "type": "list", "description": "Planet list with name/color/size/orbit radius"},
    {"name": "narration", "type": "text", "description": "Narration text, segmented by scene"},
    {"name": "camera_path", "type": "list", "description": "Camera tour path"},
    {"name": "interaction_info", "type": "list", "description": "Info shown when clicking a planet"}
  ],
  "constraints": {"max_planets": 10, "resolution": "1080p"}
}
```

### 7.3 Auto-Repair Loop

LLM-generated GDScript may fail to compile/run in Godot. The system provides an auto-repair loop:

```
AI generates code → Godot headless test → failure
        ↑                          ↓
        └── error info back to LLM ←──┘
            (up to 3 retries)
```

- **Test framework**: GdUnit4
- **Returned content**: error type, error stack, relevant code snippets
- **Limit**: up to 3 rounds to avoid infinite loops and token waste
- **Fallback**: if still failing after 3 rounds, mark task as `failed` and prompt user to adjust manually

### 7.4 i18n Chinese/English Support

See section 4.4 for details. Coverage:

- Frontend UI (react-i18next): `src/locales/zh-CN/` and `src/locales/en-US/`
- CLI output (Python gettext): `core_engine/locales/zh_CN/LC_MESSAGES/` and `core_engine/locales/en_US/LC_MESSAGES/`
- API error messages (Accept-Language middleware): returns zh/en based on request header
- Code comments: mandatory bilingual comment convention

CLI error message examples:

```bash
# Chinese (default) / 中文（默认）
$ g2v generate "太阳系"
✗ Godot execution failed
  Detail: SCRIPT ERROR: ...
  Exit: 4

# English / 英文
$ g2v generate "solar system" --lang en
✗ Godot execution failed
  Detail: SCRIPT ERROR: ...
  Exit: 4

# JSON mode (language-agnostic) / JSON 模式（语言无关）
$ g2v generate "solar system" --lang en --format json
{"error": {"code": "GodotError", "message": "Godot execution failed", "detail": "...", "exit_code": 4}}
```

### 7.5 Cost Tracking

Every LLM call and render task cost is recorded in SQLite for audit and optimization:

```sql
-- Cost log table / 成本日志表
CREATE TABLE cost_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    render_id TEXT REFERENCES renders(id),
    component VARCHAR(50),                 -- llm/render/tts
    cost_cny REAL,
    detail TEXT,                           -- JSON
    created_at TEXT DEFAULT (datetime('now'))
);

-- LLM call log table / LLM 调用日志表
CREATE TABLE llm_calls (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    render_id TEXT,
    provider VARCHAR(50),                  -- glm/deepseek/claude/ollama
    model VARCHAR(50),
    input_tokens INTEGER,
    output_tokens INTEGER,
    cost_cny REAL,
    duration_ms INTEGER,
    success INTEGER,                       -- 0/1
    created_at TEXT DEFAULT (datetime('now'))
);
```

Cost optimization tips:
- Enable GLM context caching (system prompt cache)
- Simplify prompts and reduce RAG injection volume
- Limit auto-repair to 1 round (reduce token usage)
- Use Ollama local model for simple scenarios (zero cost)

### 7.6 REST API Overview

The Python core engine exposes REST endpoints on `localhost:7878`:

| Method | Path | Description |
|---|---|---|
| GET | `/api/health` | Health check |
| GET / PUT | `/api/settings` | Get/update config |
| POST | `/api/settings/llm/test` | Test LLM connection |
| GET / POST | `/api/projects` | Project list/create |
| GET / DELETE | `/api/projects/{id}` | Project detail/delete |
| POST | `/api/renders` | Submit generation job |
| GET | `/api/renders/{id}` | Query status |
| GET | `/api/renders/{id}/events` | SSE progress stream |
| GET | `/api/renders/{id}/video` | Video file |
| GET | `/play/{id}/index.html` | Game trial play page |
| GET | `/api/assets` | Asset search |
| GET | `/api/templates` | Template list |

`POST /api/renders` body:
```json
{
  "prompt": "Generate a solar system planet motion educational video",
  "template_id": "education/solar_system",
  "output_modes": ["video", "game"],
  "resolution": "1080p",
  "fps": 30
}
```

Response 202:
```json
{
  "render_id": "uuid",
  "project_id": "uuid",
  "status": "queued",
  "estimated_cost_cny": 1.2
}
```

SSE push format:
```
data: {"stage":"agent","progress":0.3,"message":"AI generating code..."}
data: {"stage":"test","progress":0.5,"message":"Running tests...","attempts":1}
data: {"stage":"render","progress":0.7,"message":"Recording video...","sub_mode":"video"}
data: {"stage":"done","progress":1.0,"video_url":"...","game_url":"...","cost_cny":1.15}
```

---

## 8. Key Points and Cautions

### 8.1 Godot Path Configuration

- **Must use 4.4.1+ stable** to avoid 4.5+ new API mismatching LLM training data
- Headless rendering must use `gl_compatibility` renderer (`renderer/rendering_method=gl_compatibility` in `project.godot`)
- Wrap paths containing spaces/non-ASCII in quotes, or avoid them
- Web export requires export templates installed: `godot --headless --export-templates-install`
- macOS path example: `/Applications/Godot.app/Contents/MacOS/Godot`

### 8.2 LLM API Key Safety

- **API Key is stored in plaintext in `config.json`** (acceptable for standalone MVP; encryption may come later)
- Never commit `config.json` with keys to Git; `.gitignore` excludes it by default
- In CI/CD, inject via env var `G2V_LLM_API_KEY` to avoid writing to file
- On shared machines, use separate OS accounts or `--profile` to isolate configs
- If a key leaks, immediately revoke it on the LLM platform console and regenerate

### 8.3 Timeout Settings

- Default per-render timeout is `600 seconds` (`render.timeout_seconds`)
- Complex scenes (4K, multiple scenes, high polygon) may time out; recommended:
  - Lower resolution to 1080p
  - Simplify requirements; reduce scene complexity (polygons < 50k)
  - Increase timeout appropriately (not recommended > 1200s)
- On sandbox timeout, the task is auto-marked `failed` and can be retried

### 8.4 Asset Copyright

- The built-in asset library is all **CC0** (Kenney, Poly Haven, Quaternius, freesound CC0)
- User-supplied assets must be copyright-cleared by the user; ensure proper licensing before commercial use
- AI-generated content copyright follows local laws (China from Jan 2026 requires AI-generated content to carry disclosure watermarks; this system may be exempt or easier to comply with since it's not frame-by-frame generative AI)

### 8.5 Web Export Limitations

- **SharedArrayBuffer limit**: Web games require COOP/COEP response headers; the system auto-configures them via `CoopCoepMiddleware`
- **iOS Safari weak compatibility**: MVP labels "recommend desktop Chrome / Android Chrome"
- **Web-unsupported Godot features**: Compute Shader, some file IO, etc.; templates disable them
- **WebGL2 vs WebGPU**: MVP uses WebGL2 (Compatibility renderer); WebGPU will follow later
- **Game resources must be same-origin**: under COEP `require-corp`, all resources must have CORP headers or be same-origin

### 8.6 Cross-Platform Paths

- Always use `pathlib.Path`; do not concatenate strings
- Windows backslashes are auto-handled, but in config files prefer forward slash `/` or double backslash `\\`
- After PyInstaller packaging, locate bundled assets via `sys._MEIPASS` (`paths.py` already handles frozen cases)

### 8.7 Performance Baselines

| Scenario | Target |
|---|---|
| Single-scene AI generation success rate | > 60% |
| 60s video generation cost (LLM tokens) | < ¥1.5 |
| 60s 1080p video local render | < 5 minutes |
| Dual-output success rate | > 80% |
| App installer size (excluding Godot runtime) | < 200 MB |

### 8.8 Data Backup

- **SQLite single file**: `{userData}/game2video.db` — just copy to back up
- **Config file**: `{userData}/config.json` contains API Key; mind security when backing up
- **Project files**: `{userData}/projects/{id}/` are Godot project code packages
- **Output files**: `{userData}/outputs/{id}/` contain video and game packages

---

## 9. Troubleshooting

### 9.1 Python Engine Fails to Start

**Symptom**: After launching Electron, the UI shows "Python engine not ready", or `curl http://localhost:7878/api/health` gets no response.

**Troubleshooting Steps**:

```bash
# 1. Check if port 7878 is occupied / 检查端口 7878 是否被占用
lsof -i:7878                      # macOS/Linux
netstat -ano | findstr :7878      # Windows

# 2. Start Python manually to see stderr / 手动启动 Python 引擎查看 stderr
cd core_engine && source venv/bin/activate
python server.py --port 7878

# 3. Check data dir permissions / 检查数据目录权限
ls -la ~/Library/Application\ Support/game2video/    # macOS
ls -la ~/.config/game2video/                         # Linux
dir %APPDATA%\game2video\                            # Windows

# 4. Check logs / 查看日志
tail -f ~/Library/Application\ Support/game2video/logs/engine.log
```

**Common causes**:
- Port 7878 occupied → free the port or use another
- No write permission on data dir → fix dir permissions
- Missing Python deps → re-run `pip install -r requirements.txt`
- PyInstaller path errors after packaging → check `sys._MEIPASS` handling

### 9.2 Godot Recording Fails

**Symptom**: `g2v generate` raises `GodotError`; stderr contains `SCRIPT ERROR` or `cannot create window`.

**Solutions**:

| Error | Cause | Solution |
|---|---|---|
| `cannot create window` | No display environment | Add `--headless`; on Linux servers use `xvfb-run -a godot ...` |
| `SCRIPT ERROR` | LLM-generated GDScript references non-existent API | Auto-repair loop (up to 3 rounds); lock Godot 4.4.1 to avoid new APIs |
| `renderer not supported` | Wrong renderer setting | Set `renderer/rendering_method=gl_compatibility` in `project.godot` |
| `export templates not found` | Export templates not installed | `godot --headless --export-templates-install` |
| No audio in recording | Normal behavior | Audio is in final AVI/MP4; TTS is mixed in post-production |
| Render timeout > 10 min | Scene too complex | Limit polygons < 50k; lower resolution; raise timeout |

### 9.3 LLM API Errors

| Code | Cause | Solution |
|---|---|---|
| 401 Unauthorized | Invalid API Key | Test connection in Settings; check key format |
| 429 Too Many Requests | Rate limited | Exponential backoff retry (built-in); lower concurrency; switch Provider |
| 402 Payment Required | Quota exhausted | Top up at Zhipu/DeepSeek console |
| 504 Timeout | Network timeout | Check proxy; GLM direct in China, no VPN; Claude needs proxy |
| tool calling unsupported | Provider limit | Fall back to plain text generation + regex parsing |

```bash
# Test LLM connection / 测试 LLM 连接
g2v llm test              # Test current Provider / 测试当前 Provider
g2v llm test glm          # Test specific / 测试指定
g2v llm test --all        # Test all / 测试全部

# Switch provider / 切换 Provider
g2v llm use deepseek
```

### 9.4 Web Game White Screen

**Cause**: Missing COOP/COEP response headers, so SharedArrayBuffer is unavailable.

**Solution**:
1. FastAPI has `CoopCoepMiddleware` added; ensure the middleware is active
2. Ensure game resources are same-origin (wasm package resources are same-origin, no CORS issues)
3. Check browser console for specific errors; common:
   - `SharedArrayBuffer is not defined` → COOP/COEP not effective
   - `Cross-Origin Resource Policy` error → resources missing CORP header
4. Recommend desktop Chrome / Android Chrome for trial play; iOS Safari is weakly compatible

### 9.5 Game Export Fails But Video Succeeds

**Cause**: Gameplay-layer code bug, or Web-unsupported API.

**Solution**:
1. Independently test the gameplay layer (GdUnit4)
2. Use Compatibility renderer for Web export; disable Forward+/Mobile
3. Templates disable Web-unsupported features (Compute Shader, etc.)
4. Check Godot export stderr log to locate the specific API

### 9.6 Python Cannot Find Assets After Packaging

**Cause**: PyInstaller's `sys._MEIPASS` path not handled correctly.

**Solution**: `core_engine/core/paths.py` handles frozen cases:

```python
def get_assets_dir() -> Path:
    import sys
    if getattr(sys, 'frozen', False):
        return Path(sys._MEIPASS) / "assets"   # PyInstaller extraction dir
    return Path(__file__).parent.parent.parent / "assets"  # Dev env
```

If still missing, check `pyinstaller.spec` `datas` config includes `assets/`, `godot-templates/`, `prompts/`, `skills/`.

### 9.7 Cost Over Expectations

**Investigation**:

```bash
# View cost logs / 查看成本日志
sqlite3 ~/.config/game2video/game2video.db \
  "SELECT render_id, component, cost_cny FROM cost_logs ORDER BY created_at DESC LIMIT 20;"

# View LLM call logs / 查看 LLM 调用日志
sqlite3 ~/.config/game2video/game2video.db \
  "SELECT provider, model, input_tokens, output_tokens, cost_cny, success FROM llm_calls ORDER BY created_at DESC LIMIT 20;"
```

**Optimization**:
- Enable GLM context caching (system prompt cache)
- Simplify prompts and reduce RAG injection volume
- Limit auto-repair to 1 round (reduce tokens)
- Use Ollama local model for simple scenarios (zero cost)

### 9.8 CLI Cannot Find g2v Command

**Cause**: game2video package not properly installed, or PATH not configured.

**Solution**:

```bash
# Reinstall / 重新安装
pip install game2video

# Check install location / 检查安装位置
pip show game2video

# Call module directly / 直接调用模块
python -m game2video.cli.main generate "solar system"

# Editable install from source / 从源码可编辑安装
cd game2video && pip install -e .
```

### 9.9 Exit Code Reference

CLI exit code spec (for scripting):

| Exit Code | Meaning | Example |
|---|---|---|
| 0 | Success | Normal completion |
| 1 | Generic error | Unknown exception |
| 2 | Config error | API Key not configured, Godot path invalid |
| 3 | LLM error | API call failed, rate limited, quota exhausted |
| 4 | Godot error | Project compile failed, scene load failed |
| 5 | Timeout | Render timeout |
| 6 | Asset error | Referenced non-existent asset |
| 7 | Template error | Template missing or invalid |
| 8 | Network error | Remote mode connection failed |
| 9 | User cancelled | Ctrl+C |
| 10 | Quota insufficient | (Remote mode) |

---

## 10. CLI Command Reference

### 10.1 Command Tree Overview

```
g2v
├── config          Configuration management
│   ├── init        Interactive init
│   ├── set         Set single value
│   ├── get         Get single value
│   ├── list        List all
│   └── path        Show config file path
├── generate        ★ Generate video/game (core command)
├── batch           ★ Batch generate
├── ex-ide          ★ Ex_IDE handwritten mode (zero LLM in rendering)
│   ├── init        Init directories & config
│   ├── list        Story & video status
│   └── run         Render story
├── project         Project management
│   ├── list
│   ├── show
│   ├── delete
│   └── export
├── render          Render job management
│   ├── status
│   ├── list
│   ├── cancel
│   └── download
├── asset           Asset library
│   ├── search
│   ├── list
│   └── info
├── template        Scene templates
│   ├── list
│   ├── show
│   └── validate
├── llm             LLM provider management
│   ├── list
│   ├── test
│   └── use
├── serve           Start HTTP service mode
├── doctor          Environment diagnosis
└── version         Version info
```

### 10.2 Global Options

Global options supported by all commands:

```bash
g2v [COMMAND] [OPTIONS]

# Global options / 全局选项
    --config PATH             Specify config file (overrides default)
    --remote URL              Remote mode (overrides embedded)
    --api-key KEY             Remote auth
-v, --verbose                 Verbose log (-vv more verbose)
-q, --quiet                   Quiet mode (only output results)
    --no-color                Disable color output
    --format text|json        Global output format
-L, --lang zh|en              Output language (default follows system locale)
    --profile NAME            Use specified profile
    --help                    Help
    --version                 Version
```

### 10.3 g2v generate (Core Command)

```bash
g2v generate [PROMPT] [OPTIONS]

# Arguments / 参数
PROMPT                       Prompt (positional, or use -p / --stdin)

# Options / 选项
-p, --prompt TEXT            Prompt (mutually exclusive with positional)
    --stdin                  Read from stdin (supports pipes)
-t, --template ID            Scene template ID
-o, --output DIR             Output dir (default ./outputs/)
    --modes VIDEO,GAME       Output modes, comma-separated (default video,game)
    --video-only             Video only
    --game-only              Game only
-r, --resolution 720p|1080p|4k   Resolution (default 1080p)
    --fps INT                FPS (default 30)
    --duration INT           Target duration seconds (optional)
    --name NAME              Project name
    --async                  Async mode, return job_id immediately
    --no-wait                Same as --async
    --stream                 Stream progress to stderr in real time
    --format text|json       Output format
    --remote URL             Connect to remote service
    --api-key KEY            Remote auth
    --config PATH            Specify config file
    --dry-run                Generate code only, no render
    --yes                    Skip confirmation prompts
```

**Examples**:

```bash
# Basic usage / 基本用法
g2v generate "Generate a solar system planet motion educational video"

# Specify template and output / 指定模板与输出
g2v generate "Introduce our smartwatch" -t marketing/product_showcase -o ./marketing/

# Video only, JSON output / 仅视频，JSON 输出
g2v generate "Q3 sales bar chart" -t dataviz/bar_chart_3d --video-only --format json | jq .video_path

# Read from stdin / 从 stdin 读取
echo "Birthday wish for Xiao Ming" | g2v generate --stdin -t festival/birthday_card

# Async mode / 异步模式
g2v generate "Complex story" --async --format json

# Stream progress / 流式进度
g2v generate "Solar system" --stream

# Remote service / 远程服务
g2v generate "xxx" --remote http://server:7878 --api-key xxx

# Dry-run preview / 预览代码不渲染
g2v generate "Solar system" --dry-run -o ./preview/

# Chinese output / 中文输出
g2v generate "太阳系" --lang zh
```

### 10.4 g2v batch (Batch Generation)

```bash
g2v batch [OPTIONS]

# Input / 输入
-i, --input FILE             Input file (one prompt per line, or JSONL)
    --prompts-file FILE      Same as -i
    --stdin                  Read from stdin

# Output / 输出
-o, --output-dir DIR         Output dir (default ./batch_outputs/)

# Template / 模板
-t, --template ID            Same template for all tasks
    --template-file FILE     JSONL, each line {prompt, template, name}

# Concurrency & control / 并发与控制
-c, --concurrency INT        Concurrency (default 1, recommended 1-2 on single machine)
    --continue-on-error      Don't abort batch on single failure
    --max-retries INT        Max retries per task (default 2)
    --delay SECONDS          Delay between tasks (avoid rate limit)

# Report / 输出报告
    --format text|json|csv    Summary output format
    --report FILE            Generate batch report
    --resume FILE            Resume from checkpoint

# Common / 通用
    --remote URL             Remote mode
    --config PATH            Specify config file
```

**Examples**:

```bash
# Batch generate marketing videos / 批量生成营销视频
g2v batch -i marketing_prompts.txt -t marketing/product_showcase -o ./marketing/ -c 2

# JSONL with per-task template / JSONL 带模板配置
g2v batch -i tasks.jsonl -o ./outputs/ --report report.json --continue-on-error

# Resume / 断点续跑
g2v batch -i tasks.jsonl --resume report.json -o ./outputs/

# Pipeline / 管道
cat prompts.txt | g2v batch --stdin -o ./outputs/
```

### 10.5 g2v config (Configuration Management)

```bash
# Interactive init / 交互式初始化
g2v config init [--profile NAME]

# Set single value / 设置单项
g2v config set <key> <value>
# Examples / 示例:
g2v config set llm.providers.glm.api_key "your-key"
g2v config set llm.provider glm
g2v config set paths.godot_bin /usr/local/bin/godot
g2v config set render.default_resolution 1080p
g2v config set i18n.language en-US

# Get single value / 读取单项
g2v config get <key>
# Example / 示例:
g2v config get llm.provider    # Output: glm

# List all (API key masked) / 列出全部（脱敏）
g2v config list

# Show config file path / 显示配置文件路径
g2v config path
```

### 10.6 g2v project (Project Management)

```bash
# List projects / 列出项目
g2v project list [--limit 20] [--format text|json]

# Show detail / 查看详情
g2v project show <project_id>

# Delete project / 删除项目
g2v project delete <project_id> [--yes]

# Export project code package / 导出项目代码包
g2v project export <project_id> -o ./project.zip
```

### 10.7 g2v render (Render Jobs)

```bash
# Query job status / 查询任务状态
g2v render status <render_id>

# List renders / 列出任务
g2v render list [--status done|failed|running] [--limit 20]

# Cancel render / 取消任务
g2v render cancel <render_id>

# Download result / 下载结果
g2v render download <render_id> --type video -o ./video.mp4
g2v render download <render_id> --type game -o ./game/
```

### 10.8 g2v asset (Asset Library)

```bash
# Search assets / 搜索资产
g2v asset search "planet" [--type character|environment|prop|audio]

# List assets / 列出资产
g2v asset list --type character [--limit 50]

# Asset detail / 资产详情
g2v asset info <asset_id>
```

### 10.9 g2v template (Templates)

```bash
# List all templates / 列出所有模板
g2v template list [--category education|dataviz|marketing|story|nature|city|festival|process]

# Template detail / 模板详情
g2v template show education/solar_system

# Validate custom template / 验证自定义模板
g2v template validate ./my_template/

# Register custom template / 注册自定义模板
g2v template register ./my_template/ --id custom/my_template
```

### 10.10 g2v llm (LLM Management)

```bash
# List configured providers / 列出已配置的 Provider
g2v llm list

# Test connection / 测试连接
g2v llm test              # Test current Provider
g2v llm test glm          # Test specific
g2v llm test --all        # Test all

# Switch default provider / 切换默认 Provider
g2v llm use deepseek
```

### 10.11 g2v serve (HTTP Service)

```bash
# Start HTTP service / 启动 HTTP 服务
g2v serve [--port 7878] [--host 127.0.0.1] [--auth-key KEY]

# Daemon mode / 后台运行
g2v serve --port 7878 --daemon

# With auth / 带认证
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# Other machines can call via remote mode
# 其他机器可通过 remote 模式调用
g2v generate "xxx" --remote http://server:7878 --api-key secret123
```

### 10.12 g2v doctor (Environment Diagnosis)

```bash
g2v doctor
# Example output / 输出示例:
# ✓ Python 3.12.1
# ✓ game2video 0.1.0
# ✓ Godot 4.4.1 (/usr/local/bin/godot)
# ✓ FFmpeg 6.1
# ✓ GLM-5.2 connected (latency: 230ms)
# ✓ Export templates installed (Web)
# ✓ Assets library: 247 items
# ✓ Templates: 8 available
# ✓ SQLite: /Users/xxx/.../game2video.db
# ✗ Ollama: not running (optional)
#
# All checks passed (1 warning)
```

### 10.13 g2v version

```bash
g2v version
# game2video 0.1.0
# Engine: Godot 4.4.1
# Python: 3.12.1
# Path: /usr/local/lib/python3.12/site-packages/game2video
```

### 10.14 Real-World Combination Examples

#### 10.14.1 CI/CD Auto-Generate Demo Video

```yaml
# .github/workflows/generate-demo.yml
name: Generate Demo Video
on: [push]
jobs:
  generate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: '3.12' }
      - run: pip install game2video
      - run: |
          # Install Godot / 安装 Godot
          wget https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64
          chmod +x Godot_* && sudo mv Godot_* /usr/local/bin/godot
          godot --headless --export-templates-install
      - run: |
          # Configure / 配置
          g2v config set llm.providers.glm.api_key ${{ secrets.GLM_KEY }}
          g2v config set paths.godot_bin /usr/local/bin/godot
      - run: |
          # Generate / 生成
          g2v generate "Generate a demo video for this PR: $PR_TITLE" \
            -t process/workflow_flow \
            --video-only \
            -o ./demo/
      - uses: actions/upload-artifact@v4
        with: { name: demo-video, path: ./demo/ }
```

#### 10.14.2 Pipeline Composition

```bash
# DB → generate → upload CDN / 数据库取需求 → 生成 → 上传 CDN
psql -c "SELECT prompt FROM video_tasks" -t | \
  g2v batch --stdin -o ./outputs/ --format json | \
  jq '.[].video_path' | \
  xargs -I{} aws s3 cp {} s3://my-bucket/videos/

# AI generate + compress / AI 生成 + 视频压缩
g2v generate "Solar system" --format json | jq -r .video_path | \
  xargs -I{} ffmpeg -i {} -c:v libx264 -crf 28 compressed.mp4
```

#### 10.14.3 Remote Service Mode

```bash
# Server A: start service / 服务器 A：启动服务
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# Developer machine: remote call / 开发者本机：远程调用
g2v generate "Solar system" --remote http://server-a:7878 --api-key secret123 -o ./

# Python SDK remote / Python SDK 远程
python -c "
import game2video, asyncio
async def main():
    client = game2video.Client.remote('http://server-a:7878', api_key='secret123')
    result = await client.generate(game2video.GenerateRequest(prompt='Solar system'))
    print(result.video_path)
asyncio.run(main())
"
```

#### 10.14.4 Custom Template Development

```bash
# 1. Create custom template (Godot project) / 创建自定义模板（Godot 项目）
mkdir my_template/
# ... build Godot project, write template.json ...

# 2. Validate template / 验证模板
g2v template validate ./my_template/

# 3. Register to local library / 注册到本地模板库
g2v template register ./my_template/ --id custom/my_template

# 4. Use / 使用
g2v generate "xxx" -t custom/my_template
```

---

## 11. Ex_IDE Mode

> This chapter is an overview and onboarding guide. The full workbook (skeleton templates, asset-calling APIs, camera parameters, scene transitions, field-tested tuning notes) is **[docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md)**; the catalog and usage of the 165+ code assets is **[docs/CODE_ASSETS.md](./docs/CODE_ASSETS.md)**.

### 11.1 Positioning and Target Users

Ex_IDE mode is a **pure-CLI pipeline**: **handwritten story → handwritten code → TTS → final video**.

- **Zero LLM cost in rendering**: the render pipeline makes no LLM calls and needs no API Key; the driver code is typically written and debugged in external AI IDEs (Codex / Trae / WorkBuddy, etc.) — coding cost depends on the model in use (AGENTS.md at the repo root is ready for those agents to read)
- **No GUI dependency**: no need to launch the Electron desktop app — a single terminal covers everything
- **Shared rendering stack**: reuses the same Godot Movie Maker rendering, FFmpeg post-production, TTS engine, and asset library as UI/CLI mode

**When to use it**: the GDScript that drives Godot (camera moves, transitions, character animation, scene details) often needs many revision rounds. Handwriting and iterating `main.gd` inside an **external AI coding IDE** (Codex, Trae, WorkBuddy, etc.) is usually more efficient and controllable than the "LLM generation + auto-repair loop". It suits developers willing to edit code directly and creators who want fine-grained visual control.

The repository already ships **4 finished example videos** under `Ex_IDE/videos/` (01_张飞美人图之谜, 02_三英战吕布之兵器大赏, 03_三国武将肾虚大乱斗, 04_三国西游联合大阅兵) for direct reference.

### 11.2 Directory Layout

```
Ex_IDE/
├── ex_ide_config.json     # Dedicated config (render/tts/i18n sections only, no LLM)
├── manifest.json          # Last-generation record per story
├── stories/               # Storylines (*.md, handwritten)
│   └── 01_xxx.md
├── handwritten/           # ★ Handwritten code (required): one directory per story
│   └── 01_xxx/
│       ├── main.gd        # Cinematic timeline (camera/transitions/character animation)
│       ├── storyboard.json# Content Graph (scenes + narration, feeds TTS & subtitles)
│       └── main.tscn      # Optional: handwritten main scene (auto-generated if missing)
├── projects/              # Godot code project per story (auto-generated, all code assets included)
├── tts/                   # TTS audio & subtitle intermediates
├── videos/                # Final .mp4 outputs
└── build/                 # Pipeline workspace
```

**Naming rule**: story name = the `stories/*.md` filename stem; the `handwritten/<story>/` directory name must match it exactly, or the story is skipped.

### 11.3 Quick Start

```bash
g2v ex-ide init                    # Initialize directories & dedicated config
# 1. Write the storyline into Ex_IDE/stories/<story>.md
# 2. Write main.gd + storyboard.json in Ex_IDE/handwritten/<story>/
g2v ex-ide run --story <story>     # Render a single story (omit --story to process all)
g2v ex-ide list                    # View story/handwritten-code/video status
```

Common run options:

| Option | Default | Description |
|---|---|---|
| `--story` | All | Story name (`stories/*.md` filename stem) |
| `--duration` | 150 | Target video duration (seconds) |
| `-r, --resolution` | 1080p | 720p / 1080p / 4k |
| `--fps` | 30 | Frame rate |
| `--voice` | zh-CN-YunxiNeural | Edge-TTS voice |
| `--bgm` / `--bgm-volume` | Auto / 0.18 | Background music toggle and volume |
| `--dry-run` | - | Generate the code project only, no rendering |
| `--force` | - | Regenerate even if the output already exists |

### 11.4 storyboard.json Format Essentials

storyboard.json is a Content Graph JSON and the **single source of narration text** (both TTS and subtitles read from it):

```json
{
  "title": "三英战吕布之赤兔马偷鸡案",
  "description": "One-line synopsis",
  "scenes": [
    {
      "id": "scene_1",
      "name": "桃园结义之烧鸡失踪",
      "duration": 18.0,
      "camera": {"mode": "orbit", "target": "trio"},
      "narration": "Narration text (TTS voice-over and subtitle content for this scene)…"
    }
  ]
}
```

- `duration`: seconds per scene; the sum should roughly match `--duration`
- `camera.mode`: advisory camera annotation (`cut/pan/orbit/follow/push`, etc.); actual camera work lives in main.gd
- `narration`: **required** — if missing, the scene gets no voice-over and no subtitles; keep narration within 58 characters per 13-second scene or TTS truncates it

See Section 3 of [docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md) for the full field reference.

### 11.5 Writing main.gd — Key Points

The full writing guide (skeleton template, asset-calling APIs, camera-move patterns, the four-step scene transition, field-tested tuning notes) is in **[docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md) Sections 4–7**; only the essentials are listed here:

- **Cinematic timeline skeleton**: `extends Node3D`, driven by a global clock `t` plus a scene index; the `SCENE_DUR` array must match the per-scene `duration` values in storyboard.json
- **Spawning assets**: the system ships **165+ built-in code assets** (characters/weapons/scenes/effects); the render pipeline **automatically exports all of them** into the project's `res://assets/<id>.gd`, so `preload(...).new()` just works; catalog and APIs are in [docs/CODE_ASSETS.md](./docs/CODE_ASSETS.md)
- **Camera moves**: push/pull/pan/truck/orbit/follow are all implemented via interpolation inside `_process`; telephoto compression suggests `cam.fov = 38`; for close-ups you must disable `mist_on` on `scene_sky_env`, or the mist sphere washes out the frame
- **GDScript 4.4**: `@onready/await/Signal` are 4.x APIs; the C ternary `?:` is forbidden; `clamp()/max()/abs()` return Variant — declare `var k: float = clamp(...)` explicitly
- **One-shot effects**: `fx_*` assets self-destruct after playback; do not hold long-lived references

### 11.6 Relationship with UI/CLI Modes

| Dimension | Electron desktop UI / g2v CLI | Ex_IDE mode |
|---|---|---|
| Code source | LLM generates GDScript from natural language | Handwritten (optionally assisted by external AI coding IDEs) |
| LLM cost | Yes (token billing, via the auto-repair loop) | Zero |
| Story & storyboard | LLM derives from the prompt | Handwritten `stories/*.md` + `storyboard.json` |
| Entry point | Desktop app / `g2v generate` and friends | `g2v ex-ide init / list / run` |
| Rendering stack | Godot Movie Maker + FFmpeg + TTS | Same (shared) |
| Output | Video + Web game dual forms | Video (`Ex_IDE/videos/*.mp4`) |

The three modes can be mixed per project: for example, prototype the narrative quickly with UI/CLI mode, then move into Ex_IDE mode to fine-tune camera work and visual details.

---

## Appendix: Quick Reference Card

### A.1 Common Commands Quick Reference

| Task | Command |
|---|---|
| Environment diagnosis | `g2v doctor` |
| Set API Key | `g2v config set llm.providers.glm.api_key "xxx"` |
| Test LLM | `g2v llm test` |
| Basic generation | `g2v generate "your prompt"` |
| Generate with template | `g2v generate "prompt" -t education/solar_system` |
| Video only | `g2v generate "prompt" --video-only` |
| Stream progress | `g2v generate "prompt" --stream` |
| Batch generate | `g2v batch -i prompts.txt -o ./outputs/` |
| Async generation | `g2v generate "prompt" --async --format json` |
| View job | `g2v render status <id>` |
| Project list | `g2v project list` |
| Template list | `g2v template list` |
| Start service | `g2v serve --port 7878` |
| Switch language | `g2v --lang zh generate "太阳系"` |
| Ex_IDE init | `g2v ex-ide init` |
| Ex_IDE render | `g2v ex-ide run --story <story>` |
| Ex_IDE status | `g2v ex-ide list` |

### A.2 Key Paths Quick Reference

| Platform | Data Directory |
|---|---|
| macOS | `~/Library/Application Support/game2video/` |
| Windows | `%APPDATA%\game2video\` |
| Linux | `~/.config/game2video/` |

### A.3 Official Resources

| Resource | URL |
|---|---|
| Project homepage | https://github.com/carpenterma7/game2video |
| Documentation | https://game2video.readthedocs.io |
| PyPI package | https://pypi.org/project/game2video |
| Zhipu Open Platform | https://open.bigmodel.cn/ |
| Godot official site | https://godotengine.org |
| FFmpeg official site | https://ffmpeg.org |

---

*This manual corresponds to [OPERATIONS_MANUAL_ZH.md](./OPERATIONS_MANUAL_ZH.md). For uncovered issues, first run `g2v doctor` to diagnose the environment, then consult [docs/CLI_REFERENCE.md](./docs/CLI_REFERENCE.md) (detailed CLI commands) and [docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md) (Ex_IDE workbook), or submit a GitHub Issue.*
