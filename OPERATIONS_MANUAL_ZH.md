# game2video 系统操作手册（中文版）

> **文档版本**：v1.0 ｜ **创建日期**：2026-07-07 ｜ **适用版本**：game2video 0.1.0（单机版 MVP）
> **目标读者**：终端用户、内容创作者、集成开发者、运维人员
> **配套文档**：[CLI 命令参考](./docs/CLI_REFERENCE.md)、[Ex_IDE 模式工作手册](./docs/EX_IDE_GUIDE.md)、[代码素材清单](./docs/CODE_ASSETS.md)
> **英文版**：[OPERATIONS_MANUAL_EN.md](./OPERATIONS_MANUAL_EN.md)

---

## 目录

1. [系统概述](#1-系统概述)
2. [环境搭建](#2-环境搭建)
3. [项目结构说明](#3-项目结构说明)
4. [配置指南](#4-配置指南)
5. [启动方式](#5-启动方式)
6. [使用方法](#6-使用方法)
7. [系统特性](#7-系统特性)
8. [关键点与注意事项](#8-关键点与注意事项)
9. [故障排除](#9-故障排除)
10. [CLI 命令参考](#10-cli-命令参考)
11. [Ex_IDE 模式](#11-ex_ide-模式)

---

## 1. 系统概述

### 1.1 项目定位

**game2video** 是一个 **AI 驱动游戏引擎的互动内容生成系统**。用户用自然语言描述需求，AI（LLM）生成 GDScript 代码驱动 Godot 引擎渲染，**同一项目同时输出视频与游戏双形态**，全部在本地完成（LLM 调用除外，无需联网账号）。

系统提供 **三种使用方式**：**Electron 桌面 UI**（图形界面，见 6.1 节）、**g2v CLI**（命令行，见 6.2 节与第 10 章）、**Ex_IDE 模式**（配合外部 AI IDE 编码的纯 CLI 流水线，渲染零 LLM 成本，见第 11 章）。

> game2video is an AI-driven interactive content generation system built on a game engine.

### 1.2 核心价值

| 价值点 | 说明 |
|---|---|
| **成本与速度优势** | 用"LLM 生成代码 + 游戏引擎本地渲染"替代"扩散模型逐帧生成"，60 秒视频成本 < ¥1.5（对比 Sora ¥6+），耗时 5-8 分钟 |
| **双输出代差壁垒** | 同一 Godot 项目既能输出可观看的视频，也能输出可交互的游戏，仅约 7% 增量成本实现价值翻倍 |
| **本地化与隐私** | 单机版 MVP，无账号、无云端上传，数据全部留在本机（LLM API 调用除外） |
| **可控可迭代** | 输出的是"可执行的内容程序"，可修改代码、可调整模板、可重复生成 |
| **中英文双语** | 前端、CLI、API 错误消息全面支持中英文 |

### 1.3 双输出特色

```
用户需求（自然语言）
        ↓
AI（LLM）生成 GDScript 代码
        ↓
Godot 引擎加载执行
        ↓
同一项目，多态输出：
  ├── 视频模式：--write-movie 录制 → MP4 视频（被动观看）
  └── 游戏模式：--export-release 导出 → Web 游戏（主动交互）
```

**核心论断**：系统输出的不是"视频"，而是"可执行的内容程序"。视频是该程序的一种渲染输出，游戏是它的另一种运行形态。这是扩散模型（生成像素而非代码）无法跨越的代差。

### 1.4 技术架构图

```
┌─────────────────────────────────────────────────────────────────┐
│  Electron 主进程 (Node.js)                                       │
│  ├─ 窗口管理 (BrowserWindow)                                     │
│  ├─ Python Sidecar 进程管理 (child_process.spawn)                │
│  ├─ 系统集成：文件对话框/通知/拖拽/原生菜单/托盘                  │
│  ├─ 应用生命周期（启动拉起 Python，退出清理 Python）              │
│  └─ 自动更新 (electron-updater，可选)                            │
├─────────────────────────────────────────────────────────────────┤
│  React + TypeScript 渲染进程 (Electron WebView)                  │
│  ├─ 创作主界面（需求输入 + 模板选择 + 输出模式）                  │
│  ├─ 项目管理（列表/详情/历史）                                    │
│  ├─ 生成进度（SSE 实时推送）                                      │
│  ├─ 视频预览（HTML5 video）                                      │
│  ├─ 游戏试玩（iframe 嵌入 WebAssembly 游戏）                      │
│  └─ 设置（LLM 配置 / 路径配置 / 模板管理 / 语言切换）             │
├─────────────────────────────────────────────────────────────────┤
│  通信层：IPC（Electron 主进程 ↔ 渲染进程）+ HTTP/SSE（↔ Python） │
├─────────────────────────────────────────────────────────────────┤
│  Python 核心引擎 (FastAPI，localhost:7878)                        │
│  ├─ /api/*        REST 接口（项目/渲染/资产/配置）                │
│  ├─ /sse/*        SSE 进度推送                                    │
│  ├─ LLM 引擎 (GLM-5.2 + 多 Provider 抽象)                        │
│  ├─ Godot 执行器 (本地子进程，超时 + 资源限制)                    │
│  ├─ 双输出引擎 (Movie Maker 录制 + Web 导出)                      │
│  ├─ 资产管理 (本地 CC0 资产库)                                    │
│  ├─ 后期合成 (FFmpeg + edge-tts)                                  │
│  ├─ 自动修复闭环 (错误回传 LLM，最多 3 轮)                        │
│  └─ 本地存储 (SQLite + 文件系统)                                  │
├─────────────────────────────────────────────────────────────────┤
│  本地运行时                                                       │
│  ├─ Godot 4.4.1+ (headless，随应用打包或独立安装)                 │
│  ├─ FFmpeg 6.x (随应用打包)                                       │
│  ├─ 资产目录 (CC0 模型/贴图/音效)                                 │
│  └─ 输出目录 (视频/游戏/项目文件)                                 │
└─────────────────────────────────────────────────────────────────┘
```

### 1.5 技术栈速览

| 组件 | 选型 | 版本 |
|---|---|---|
| 游戏引擎 | Godot Engine | 4.4.1+ |
| 主 LLM | GLM-5.2（智谱） | 最新 |
| LLM 抽象层 | 自研 Provider 接口（支持 GLM/DeepSeek/Claude/Ollama） | - |
| 桌面壳 | Electron | 30+ |
| 前端框架 | React + TypeScript | 18 / 5.x |
| UI 组件库 | Ant Design | 5.x |
| 状态管理 | Zustand | 4.x |
| 构建工具 | Vite + electron-vite | 5.x |
| 核心引擎 | Python + FastAPI | 3.12 / 0.110+ |
| 数据库 | SQLite | 3.45+ |
| 视频处理 | FFmpeg | 6.x |
| TTS | edge-tts（微软免费） | 6.1+ |
| CLI 框架 | Typer + Rich | 0.12+ / 13.7+ |
| 前端 i18n | react-i18next | 14.x |
| CLI/后端 i18n | Python gettext | 内置 |
| Python 打包 | PyInstaller | 6.x |
| 桌面打包 | electron-builder | 24+ |

---

## 2. 环境搭建

### 2.1 前置依赖

| 项 | 最低版本 | 推荐版本 | 用途 |
|---|---|---|---|
| 操作系统 | macOS 12 / Windows 10 / Ubuntu 22.04 | macOS 14 / Windows 11 / Ubuntu 24.04 | 运行桌面应用 |
| CPU | 8 核 | Apple M2 / 12 核+ | 本地渲染 |
| 内存 | 16 GB | 32 GB | 渲染高分辨率视频 |
| 存储 | 30 GB 可用 | 80 GB SSD | 资产库 + 输出 |
| GPU | 可选（CPU headless 可渲染） | NVIDIA RTX 3060 / Apple Silicon | 加速渲染 |
| Python | 3.11 | **3.12** | 核心引擎、CLI、SDK |
| Node.js | 20 LTS | 22 LTS | 前端开发与构建 |
| Godot | **4.4.1 stable** | 4.4.1+ | 游戏引擎渲染与导出 |
| FFmpeg | 6.0 | 6.x | 视频后期合成 |
| Git | 2.40+ | 最新 | 拉取源码 |

> 注：打包后的桌面应用已内置 Python 引擎、Godot 运行时、FFmpeg，**终端用户无需自行安装**。以下步骤面向**开发者**与**从源码构建者**。

### 2.2 macOS 安装步骤

```bash
# 1. 安装 Homebrew（如未安装）/ Install Homebrew if missing
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. 安装基础工具 / Install base tools
brew install node python@3.12 ffmpeg git

# 3. 下载 Godot 4.4.1 Stable / Download Godot 4.4.1 Stable
# 官方下载页：https://godotengine.org/download/macos/
# 或命令行下载 / Or download via command line:
curl -L -o Godot.zip https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_macos.universal.zip
unzip Godot.zip
# 将 Godot.app 拖入 /Applications / Drag Godot.app into /Applications
# 可执行文件路径 / Executable path:
#   /Applications/Godot.app/Contents/MacOS/Godot

# 4. 安装 Godot 导出模板（Web 导出必需）/ Install Godot export templates (required for Web export)
/Applications/Godot.app/Contents/MacOS/Godot --headless --export-templates-install

# 5. 验证 / Verify
node --version          # >= v20.x  / Node.js version
python3 --version       # >= 3.12   / Python version
ffmpeg -version         # >= 6.0    / FFmpeg version
"/Applications/Godot.app/Contents/MacOS/Godot" --version   # 4.4.1.stable
```

### 2.3 Windows 安装步骤

```powershell
# 1. 安装 winget（Windows 10 1809+ 自带）/ Install winget (built-in on Windows 10 1809+)
# 或使用 Chocolatey: https://chocolatey.org

# 2. 安装基础工具 / Install base tools
winget install OpenJS.NodeJS Python.Python.3.12 Gyan.FFmpeg Git.Git

# 3. 下载 Godot 4.4.1 Stable / Download Godot 4.4.1 Stable
# 下载地址 / Download URL:
#   https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_win64.exe
# 建议放到 C:\Tools\godot\godot.exe / Place at C:\Tools\godot\godot.exe

# 4. 安装导出模板 / Install export templates
C:\Tools\godot\godot.exe --headless --export-templates-install

# 5. 验证 / Verify
node --version          # >= v20.x
python --version        # >= 3.12
ffmpeg -version         # >= 6.0
C:\Tools\godot\godot.exe --version   # 4.4.1.stable
```

> Windows 注意：FFmpeg 安装后需将其 `bin` 目录加入系统 `PATH` 环境变量，否则需在 `config.json` 中显式指定 `paths.ffmpeg_bin` 绝对路径。

### 2.4 Linux 安装步骤（Ubuntu/Debian）

```bash
# 1. 更新包管理器 / Update package manager
sudo apt update

# 2. 安装基础工具 / Install base tools
sudo apt install -y nodejs python3.12 python3.12-venv python3-pip ffmpeg git

# 3. 下载 Godot 4.4.1 Stable / Download Godot 4.4.1 Stable
wget https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip
unzip Godot_v4.4.1-stable_linux.x86_64.zip
sudo mv Godot_v4.4.1-stable_linux.x86_64 /usr/local/bin/godot
sudo chmod +x /usr/local/bin/godot

# 4. 安装导出模板 / Install export templates
godot --headless --export-templates-install

# 5. 验证 / Verify
node --version          # >= v20.x
python3 --version       # >= 3.12
ffmpeg -version         # >= 6.0
godot --version         # 4.4.1.stable
```

> Linux 无显示环境（服务器）渲染时，须加 `--headless` 参数；纯命令行服务器建议用 `xvfb-run -a godot ...` 提供虚拟显示。

### 2.5 获取源码与安装依赖

```bash
# 1. 克隆仓库 / Clone repository
git clone https://github.com/carpenterma7/game2video.git
cd game2video

# 2. 前端依赖 / Frontend dependencies
npm install

# 核心运行时依赖 / Core runtime dependencies
npm install antd zustand axios @ant-design/icons react-i18next i18next
# 开发依赖 / Dev dependencies
npm install -D @types/node electron-builder

# 3. Python 核心引擎依赖 / Python core engine dependencies
cd core_engine
python3.12 -m venv venv
source venv/bin/activate     # Windows: venv\Scripts\activate
pip install -e "..[dev]"     # 安装 game2video 包 + 开发依赖 / Install package + dev deps
# 或仅安装运行时 / Or runtime-only:
# pip install -r requirements.txt
```

### 2.6 验证安装

```bash
# 1. 使用内置诊断命令 / Use built-in doctor command
g2v doctor
# 预期输出 / Expected output:
# ✓ Python 3.12.x
# ✓ game2video 0.1.0
# ✓ Godot 4.4.1 (/usr/local/bin/godot)
# ✓ FFmpeg 6.x
# ✓ GLM-5.2 connected (latency: 230ms)    ← 需先配置 API Key
# ✓ Export templates installed (Web)
# ✓ Assets library: N items
# ✓ Templates: 8 available
# ✓ SQLite: ~/.config/game2video/game2video.db
# All checks passed

# 2. 手动验证 Python 引擎 / Manually verify Python engine
cd core_engine && source venv/bin/activate
uvicorn server:app --port 7878
# 另开终端 / In another terminal:
curl http://localhost:7878/api/health
# 预期: {"status":"ok","godot":"4.4.1"}
```

---

## 3. 项目结构说明

### 3.1 顶层目录结构

```
game2video/
├── docs/                       # 文档目录 / Documentation
├── electron/                   # Electron 主进程 / Electron main process
│   ├── main.ts                 # 主进程入口 / Main entry
│   ├── preload.ts              # 预加载脚本（IPC 桥）/ Preload (IPC bridge)
│   ├── python-manager.ts       # Python sidecar 管理 / Python sidecar manager
│   ├── ipc-handlers.ts         # IPC 处理器 / IPC handlers
│   └── menu.ts                 # 原生菜单 / Native menu
├── src/                        # React 渲染进程 / React renderer
│   ├── main.tsx                # React 入口 / React entry
│   ├── App.tsx
│   ├── pages/                  # 页面 / Pages
│   │   ├── Home.tsx            # 创作主页 / Creation home
│   │   ├── Projects.tsx        # 项目管理 / Project management
│   │   ├── Preview.tsx         # 视频/游戏预览 / Preview
│   │   └── Settings.tsx        # 设置 / Settings
│   ├── components/             # 组件 / Components
│   ├── services/               # API 调用 / API calls
│   ├── stores/                 # Zustand 状态 / State stores
│   ├── locales/                # 前端 i18n 语言包 / i18n locales
│   └── types/                  # TypeScript 类型 / Types
├── core_engine/                # Python 核心引擎 / Python core engine
│   ├── server.py               # FastAPI 入口 / FastAPI entry
│   ├── api/                    # REST 路由 / REST routes
│   ├── services/               # 业务服务 / Business services
│   │   ├── llm/                # LLM 引擎 / LLM engine
│   │   ├── agent.py            # Agent 编排 / Agent orchestration
│   │   ├── godot_runner.py     # Godot 本地执行 / Godot runner
│   │   ├── video_recorder.py   # 视频录制 / Video recorder
│   │   ├── game_exporter.py    # 游戏导出 / Game exporter
│   │   ├── postprocess.py      # 后期合成 / Post-process
│   │   ├── asset_manager.py    # 资产管理 / Asset manager
│   │   ├── visual_qa.py        # 视觉质检 / Visual QA
│   │   └── repair_loop.py      # 自动修复闭环 / Auto-repair loop
│   ├── models/                 # SQLAlchemy 模型 / DB models
│   ├── schemas/                # Pydantic 模型 / Pydantic schemas
│   ├── prompts/                # LLM 提示词 / LLM prompts
│   ├── skills/                 # Skill 定义 / Skill definitions
│   ├── core/                   # 配置/工具 / Config & utils
│   │   ├── config.py
│   │   ├── paths.py
│   │   └── i18n.py             # Python gettext 工具 / i18n utility
│   ├── locales/                # Python i18n 翻译 / Python translations
│   └── db.py                   # SQLite / SQLite
├── game2video/                 # CLI/SDK 包 / CLI/SDK package
│   ├── cli/                    # Typer 命令 / Typer commands
│   ├── sdk/                    # Client 实现 / Client implementations
│   ├── models.py               # SDK 数据模型 / SDK models
│   ├── client.py               # Client 抽象 / Client abstract
│   ├── sync.py                 # 同步包装 / Sync wrapper
│   └── exceptions.py           # 异常层次 / Exception hierarchy
├── godot-templates/            # Godot 场景模板 / Godot scene templates
│   ├── education/
│   ├── dataviz/
│   ├── marketing/
│   ├── story/
│   ├── nature/
│   ├── city/
│   ├── festival/
│   └── process/
├── assets/                     # CC0 资产库 / CC0 asset library
├── outputs/                    # 默认输出目录 / Default output directory
├── build/                      # 打包配置 / Build configs
│   ├── electron-builder.yml
│   └── pyinstaller.spec
├── scripts/                    # 辅助脚本 / Helper scripts
├── tests/                      # 测试 / Tests
├── config.json                 # 项目根默认配置 / Root default config
├── pyproject.toml              # Python 包配置 / Python package config
├── package.json                # Node 包配置 / Node package config
└── README.md
```

### 3.2 各模块职责

| 模块 | 路径 | 职责 |
|---|---|---|
| Electron 主进程 | `electron/` | 窗口管理、Python sidecar 生命周期、原生系统能力 |
| React 渲染进程 | `src/` | 用户界面、SSE 进度展示、视频/游戏预览 |
| Python 核心引擎 | `core_engine/` | REST/SSE API、LLM 调用、Godot 执行、双输出、后期合成 |
| CLI/SDK 包 | `game2video/` | `g2v` 命令行工具、Python SDK（embedded/remote 双形态） |
| 场景模板 | `godot-templates/` | 8 类预置 Godot 模板项目，AI 在其上填充细节 |
| 资产库 | `assets/` | CC0 模型、贴图、音效，含 `manifest.json` 索引 |
| 打包配置 | `build/` | PyInstaller spec、electron-builder 配置 |

### 3.3 关键文件说明

| 文件 | 说明 |
|---|---|
| `config.json` | 项目根默认配置；运行时实际配置存于用户数据目录（见 4.1） |
| `pyproject.toml` | Python 包元数据、依赖、`g2v` CLI 入口点、构建配置 |
| `package.json` | Node 依赖与脚本（`dev`/`build:win`/`python:dev` 等） |
| `core_engine/server.py` | FastAPI 入口，监听 `localhost:7878` |
| `core_engine/core/config.py` | 跨平台配置加载/保存、用户数据目录定位 |
| `core_engine/core/paths.py` | 数据/输出/资产/模板目录路径管理（含 PyInstaller frozen 处理） |
| `core_engine/services/llm/provider.py` | LLM Provider 抽象基类 |
| `core_engine/services/llm/glm_provider.py` | GLM-5.2（OpenAI 兼容）Provider 实现 |
| `core_engine/services/agent.py` | Agent 编排：LLM 生成 GDScript 代码包 |
| `core_engine/services/video_recorder.py` | Godot Movie Maker 视频录制 |
| `core_engine/services/game_exporter.py` | Godot Web 游戏导出 |
| `core_engine/services/repair_loop.py` | 错误回传 LLM 自动修复（最多 3 轮） |
| `game2video/cli/main.py` | Typer CLI 主入口 |
| `game2video/sdk/embedded.py` | EmbeddedClient（同进程直调核心引擎） |
| `game2video/sdk/remote.py` | RemoteClient（HTTP 调远程服务） |

### 3.4 运行时数据目录

应用运行时数据跨平台统一存放：

| 平台 | 路径 |
|---|---|
| macOS | `~/Library/Application Support/game2video/` |
| Windows | `%APPDATA%\game2video\` |
| Linux | `~/.config/game2video/` |

目录内容：
```
{userData}/
├── config.json          # 应用配置（LLM/路径等）
├── game2video.db        # SQLite 数据库
├── projects/{id}/       # Godot 项目文件（代码包）
├── outputs/{id}/        # 渲染输出（视频/游戏）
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

## 4. 配置指南

### 4.1 config.json 结构详解

CLI/SDK 与 Electron 应用**共享同一份** `config.json`，位置见 3.4。完整结构：

```json
{
  "_comment": "game2video 默认配置 / Default configuration - 用户可修改",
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
    "_comment_lang": "空字符串表示跟随系统 locale / Empty means follow system locale"
  }
}
```

**字段说明**：

| 字段 | 类型 | 说明 |
|---|---|---|
| `llm.provider` | string | 当前使用的 Provider key（`glm`/`deepseek`/`claude`/`ollama`） |
| `llm.providers.{key}.type` | string | Provider 类型：`openai_compatible` 或 `anthropic` |
| `llm.providers.{key}.base_url` | string | API 基地址（Anthropic 类型留空用默认） |
| `llm.providers.{key}.api_key` | string | API Key（**请妥善保管，勿提交到版本库**） |
| `llm.providers.{key}.model` | string | 模型名 |
| `paths.godot_bin` | string | Godot 可执行文件绝对路径；空则从 PATH 查找 |
| `paths.ffmpeg_bin` | string | FFmpeg 可执行文件路径；空则从 PATH 查找 |
| `paths.projects_dir` | string | 项目文件存储目录；空则用 userData/projects |
| `paths.outputs_dir` | string | 输出目录；空则用 userData/outputs |
| `render.default_resolution` | string | 默认分辨率：`720p`/`1080p`/`4k` |
| `render.default_fps` | int | 默认帧率 |
| `render.timeout_seconds` | int | 单次渲染超时（秒），默认 600 |
| `tts.voice_zh` | string | 中文 TTS 语音（edge-tts） |
| `tts.voice_en` | string | 英文 TTS 语音 |
| `i18n.language` | string | 界面语言；空字符串跟随系统 locale |

### 4.2 LLM Provider 配置

#### 4.2.1 GLM-5.2（默认推荐）

国内可直连、中文强、性价比高。

```bash
# 通过 CLI 设置 / Set via CLI
g2v config set llm.providers.glm.api_key "你的智谱API Key"
g2v config set llm.provider glm

# 测试连接 / Test connection
g2v llm test glm
```

获取 API Key：注册智谱开放平台 https://open.bigmodel.cn/ ，在控制台创建 API Key。

#### 4.2.2 DeepSeek

```bash
# 设置 DeepSeek / Configure DeepSeek
g2v config set llm.providers.deepseek.api_key "你的DeepSeek API Key"
g2v config set llm.provider deepseek
g2v llm test deepseek
```

获取 API Key：https://platform.deepseek.com/

#### 4.2.3 Claude（Anthropic）

```bash
# 设置 Claude / Configure Claude
g2v config set llm.providers.claude.api_key "你的Anthropic API Key"
g2v config set llm.provider claude
g2v llm test claude
```

获取 API Key：https://console.anthropic.com/ 。国内访问需自备代理。

#### 4.2.4 Ollama（本地模型）

适合完全离线场景，需先安装 Ollama 并拉取模型：

```bash
# 1. 安装 Ollama / Install Ollama (https://ollama.com)
# macOS: brew install ollama
# Linux: curl -fsSL https://ollama.com/install.sh | sh

# 2. 拉取模型 / Pull model
ollama pull qwen2.5:32b

# 3. 启动 Ollama 服务 / Start Ollama service
ollama serve    # 默认监听 localhost:11434

# 4. 配置 game2video / Configure game2video
g2v config set llm.provider ollama
g2v llm test ollama
```

#### 4.2.5 切换与查看

```bash
# 列出所有 Provider 状态 / List all providers
g2v llm list
# ┌──────────┬────────────────────┬───────────────┬────────┐
# │ Provider │ Model              │ Status        │ Active │
# ├──────────┼────────────────────┼───────────────┼────────┤
# │ glm      │ glm-5.2            │ ✅ connected  │ ★      │
# │ deepseek │ deepseek-chat      │ ⚠ no key      │        │
# │ claude   │ claude-sonnet-4-5  │ ⚠ no key      │        │
# │ ollama   │ qwen2.5:32b        │ ❌ offline    │        │
# └──────────┴────────────────────┴───────────────┴────────┘

# 测试全部 / Test all
g2v llm test --all

# 切换默认 / Switch default
g2v llm use deepseek
```

### 4.3 路径配置

首次启动时，应用会引导配置 Godot 路径。也可手动设置：

```bash
# macOS
g2v config set paths.godot_bin "/Applications/Godot.app/Contents/MacOS/Godot"

# Windows
g2v config set paths.godot_bin "C:\\Tools\\godot\\godot.exe"

# Linux
g2v config set paths.godot_bin "/usr/local/bin/godot"

# FFmpeg（如未在 PATH 中）/ FFmpeg if not in PATH
g2v config set paths.ffmpeg_bin "/usr/local/bin/ffmpeg"

# 自定义输出目录 / Custom output directory
g2v config set paths.outputs_dir "/Users/me/g2v-outputs"
```

> **提示**：留空表示从系统 `PATH` 自动查找；若 Godot 命令在终端可直接执行，则无需配置。

### 4.4 语言配置

系统全面支持中英文双语，覆盖四个层面：

| 层面 | 方案 | 切换方式 |
|---|---|---|
| 前端 UI | react-i18next | 设置页语言下拉框，持久化到 `localStorage` |
| CLI 输出 | Python gettext | `--lang zh\|en` 全局参数 / `G2V_LANG` 环境变量 |
| API 错误消息 | Accept-Language 中间件 | HTTP `Accept-Language: zh-CN` 或 `en-US` |
| 代码注释 | 双语注释规范 | 强制规范（开发约定） |

**语言优先级**（高 → 低）：

```
显式指定（--lang / 设置页选择）
        ↓
环境变量（G2V_LANG）
        ↓
配置文件（i18n.language）
        ↓
系统 locale
        ↓
默认中文
```

```bash
# 设置 CLI 输出语言 / Set CLI output language
g2v --lang en generate "solar system"     # 英文输出 / English output
g2v --lang zh generate "太阳系"            # 中文输出 / Chinese output

# 环境变量（适合 CI）/ Environment variable
export G2V_LANG=en
g2v generate "solar system"

# 持久化到配置 / Persist in config
g2v config set i18n.language "en-US"
```

### 4.5 配置优先级

整体配置优先级（高 → 低）：

1. **命令行选项**：`--config`、`--remote`、`--api-key` 等
2. **环境变量**：`G2V_CONFIG`、`G2V_REMOTE`、`G2V_LLM_API_KEY`、`G2V_GODOT_BIN`、`G2V_LANG` 等
3. **配置文件**：`config.json`
4. **代码默认值**

常用环境变量速查：

```bash
G2V_CONFIG=/path/to/config.json          # 指定配置文件 / Specify config file
G2V_REMOTE=http://server:7878            # 远程模式 / Remote mode
G2V_API_KEY=xxx                          # 远程认证 / Remote auth
G2V_FORMAT=json                          # 输出格式 / Output format
G2V_NO_COLOR=1                           # 禁用彩色 / Disable color
G2V_LLM_API_KEY=xxx                      # 快速设置 GLM Key / Quick set GLM key
G2V_GODOT_BIN=/path/to/godot             # 快速设置 Godot 路径 / Quick set Godot path
G2V_LANG=en                              # 输出语言 / Output language
G2V_PROFILE=work                         # 配置 Profile / Config profile
```

### 4.6 多 Profile（进阶）

支持多套配置（如个人/工作/不同 LLM）：

```bash
# 创建 work profile / Create work profile
g2v config init --profile work

# 使用 work profile / Use work profile
g2v generate "xxx" --profile work

# 通过环境变量 / Via env var
export G2V_PROFILE=work
```

配置文件目录变为：
```
~/.config/game2video/
├── config.json          # 默认 profile
├── config.work.json     # work profile
└── config.test.json
```

---

## 5. 启动方式

### 5.1 开发模式启动（前端热更新 + Python 调试）

适用于开发者修改源码并实时查看效果。

```bash
# 终端 1：启动 Python 核心引擎（开发模式，自动重载）
# Terminal 1: Start Python core engine (dev mode with auto-reload)
cd core_engine && source venv/bin/activate
uvicorn server:app --reload --port 7878

# 终端 2：启动 Electron 前端（HMR 热更新）
# Terminal 2: Start Electron frontend (HMR)
npm run dev
```

或合并为一条命令（使用 `concurrently`）：

```bash
# 同时启动前端与 Python / Start both concurrently
npm run dev:all
```

`package.json` 中的关键脚本：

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

**验证清单**：

- [ ] Electron 窗口打开，显示 React UI
- [ ] UI 调用 `GET http://localhost:7878/api/health` 返回 `{"status":"ok"}`
- [ ] 设置页可保存 GLM API Key 到 `config.json`
- [ ] 设置页可检测 Godot 路径有效性
- [ ] 修改 React 代码后界面自动刷新
- [ ] 修改 Python 代码后 uvicorn 自动重载

### 5.2 生产模式启动（打包后）

适用于终端用户，无需安装 Node.js/Python 环境。

#### 5.2.1 打包桌面应用

```bash
# 1. 打包 Python 核心引擎为单可执行文件
# Package Python core engine as single executable
cd core_engine
pyinstaller ../build/pyinstaller.spec --distpath ../build/python-dist
cd ..

# 2. 打包 Electron 桌面应用
# Package Electron desktop app
npm run build:mac     # macOS dmg
npm run build:win     # Windows nsis
npm run build:linux   # Linux AppImage + deb
```

产出位置 `dist/`：
- macOS: `game2video-0.1.0-mac.dmg`
- Windows: `game2video-0.1.0-win.exe`（NSIS 安装包）
- Linux: `game2video-0.1.0-linux.AppImage`、`.deb`

#### 5.2.2 安装与启动

- **macOS**：双击 `.dmg`，将 game2video 拖入 `Applications`，再双击启动
- **Windows**：双击 `.exe` 安装后从开始菜单启动
- **Linux**：`chmod +x game2video-0.1.0-linux.AppImage && ./game2video-0.1.0-linux.AppImage`

首次启动引导：
1. 选择/检测 Godot 路径（如未随应用打包）
2. 填写 GLM API Key
3. 选择界面语言（中/英）
4. 完成后进入创作主界面

### 5.3 CLI 启动

CLI 模式无需 Electron，纯命令行操作，适合脚本化、CI/CD、服务器场景。

#### 5.3.1 通过 pip 安装

```bash
# 安装 game2video 包（含 g2v 命令）
# Install game2video package (provides g2v command)
pip install game2video

# 验证 / Verify
g2v version
# game2video 0.1.0
# Engine: Godot 4.4.1
# Python: 3.12.x
# Path: /usr/local/lib/python3.12/site-packages/game2video
```

#### 5.3.2 从源码安装（开发版）

```bash
cd game2video
pip install -e .            # 可编辑安装 / Editable install
# 或构建 wheel / Or build wheel
pip install build
python -m build
pip install dist/game2video-0.1.0-py3-none-any.whl
```

#### 5.3.3 免 Python 环境的独立可执行文件

```bash
# 用 PyInstaller 打包 g2v 为单文件 / Bundle g2v as single binary
pyinstaller --onefile --name g2v game2video/cli/main.py
./dist/g2v generate "solar system"
```

#### 5.3.4 启动 HTTP 服务模式

```bash
# 启动 HTTP 服务（供远程调用）/ Start HTTP service for remote calls
g2v serve --port 7878 --host 127.0.0.1

# 后台守护进程 / Daemon mode
g2v serve --port 7878 --daemon

# 带认证 / With auth
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# 此时其他机器可通过 remote 模式调用
# Other machines can call via remote mode:
g2v generate "solar system" --remote http://server:7878 --api-key secret123
```

---

## 6. 使用方法

### 6.0 使用方式总览

系统共提供 **三种使用方式**，三者共享同一套本地渲染底座（Godot Movie Maker + FFmpeg + TTS）与素材库：

| 使用方式 | 入口 | 代码来源 | 适用人群 |
|---|---|---|---|
| **Electron 桌面 UI** | 桌面应用（见 6.1） | LLM 生成 | 终端用户、内容创作者 |
| **g2v CLI** | `g2v` 命令（见 6.2 与第 10 章） | LLM 生成 | 脚本化 / CI/CD 场景、集成开发者 |
| **Ex_IDE 模式** | `g2v ex-ide` 命令（见第 11 章） | 在外部 AI IDE（Codex/Trae/WorkBuddy 等）中编写调试 | 追求渲染零 LLM 成本、精细控制代码的开发者 |

本章按 GUI / CLI / SDK 三种调用形态展开（SDK 属于 CLI 的编程接口形态）；Ex_IDE 模式是一条独立的手写代码流水线，详见第 11 章。

### 6.1 GUI 使用（Electron 桌面应用）

#### 6.1.1 创作主界面流程

```
打开 game2video 应用
    ↓
[1] 创作主界面（Home）
    ├─ 需求输入框：用自然语言描述要生成的内容
    ├─ 模板选择器：从 8 类模板中选择（或让 AI 自动选）
    ├─ 输出模式：☑ 视频  ☑ 游戏
    ├─ 分辨率：720p / 1080p / 4k
    └─ [生成] 按钮
    ↓
[2] 生成进度页（SSE 实时推送）
    显示阶段：agent → test → render → postprocess → done
    显示进度百分比、当前消息、自动修复尝试次数
    ↓
[3] 完成后预览页
    ├─ 视频预览（HTML5 video 播放器）
    ├─ 游戏试玩（iframe 加载本地 Web 游戏）
    ├─ 成本统计：¥X.XX（LLM token 费）
    └─ 下载按钮：导出 MP4 / 游戏包
    ↓
[4] 项目管理页
    历史项目列表，可查看/删除/重新生成
```

#### 6.1.2 示例：生成太阳系科普视频

1. 打开 game2video 桌面应用
2. 在需求输入框填写：`生成太阳系行星运行科普视频，要能点击探索每颗行星`
3. 模板选择 `education/solar_system`
4. 输出模式勾选"视频"和"游戏"
5. 分辨率选 `1080p`
6. 点击"生成"按钮
7. 等待 5-8 分钟，期间可看到实时进度
8. 完成后预览视频，点击"试玩游戏"在 iframe 中体验交互版本
9. 点击"下载"将 MP4 和游戏包保存到本地

#### 6.1.3 设置页

设置页提供以下功能：

- **LLM 配置**：切换 Provider、填写 API Key、测试连接
- **路径配置**：Godot/FFmpeg 路径检测与设置
- **模板管理**：查看/启用/禁用模板
- **语言切换**：中文/英文切换，立即生效
- **渲染参数**：默认分辨率、帧率、超时
- **TTS 语音**：选择中英文配音语音

### 6.2 CLI 使用

#### 6.2.1 基本生成

```bash
# 基本生成（默认输出视频+游戏）
# Basic generation (default: video + game)
g2v generate "生成太阳系行星运行科普视频"

# 指定模板与输出目录 / Specify template and output dir
g2v generate "介绍我们的智能手表" -t marketing/product_showcase -o ./marketing/

# 仅视频，JSON 输出便于程序解析 / Video only, JSON output for scripting
g2v generate "Q3销售数据柱状图" -t dataviz/bar_chart_3d --video-only --format json | jq .video_path

# 从 stdin 读取（管道）/ Read from stdin (pipe)
echo "生日祝福给小明" | g2v generate --stdin -t festival/birthday_card

# 异步模式，立即返回 job_id / Async mode, returns job_id immediately
g2v generate "复杂故事" --async --format json
# 输出 / Output: {"job_id":"abc123","status":"queued"}

# 流式进度 / Stream progress
g2v generate "太阳系" --stream
# stderr: [agent] 30% 生成代码中...
# stderr: [render] 70% 录制视频中...
# stdout: {"video_path":"...","game_path":"...","cost_cny":1.15}

# 远程服务 / Remote service
g2v generate "xxx" --remote http://server:7878 --api-key xxx

# 预览代码不渲染 / Dry-run preview
g2v generate "太阳系" --dry-run -o ./preview/
```

#### 6.2.2 批量生成

输入文件格式支持纯文本或 JSONL：

```bash
# 批量生成营销视频 / Batch generate marketing videos
g2v batch -i marketing_prompts.txt -t marketing/product_showcase -o ./marketing/ --concurrency 2

# JSONL 带模板配置 / JSONL with per-task template
g2v batch -i tasks.jsonl -o ./outputs/ --report report.json --continue-on-error

# 断点续跑 / Resume from checkpoint
g2v batch -i tasks.jsonl --resume report.json -o ./outputs/

# 管道 / Pipeline
cat prompts.txt | g2v batch --stdin -o ./outputs/
```

`tasks.jsonl` 示例：
```json
{"prompt": "太阳系科普", "template": "education/solar_system", "name": "solar"}
{"prompt": "销售数据", "template": "dataviz/bar_chart_3d", "name": "q3-sales"}
{"prompt": "生日祝福", "template": "festival/birthday_card", "name": "ming-birthday"}
```

#### 6.2.3 配置管理

```bash
# 交互式初始化 / Interactive init
g2v config init

# 设置单项 / Set single value
g2v config set llm.providers.glm.api_key "your-key"
g2v config set llm.provider glm
g2v config set paths.godot_bin /usr/local/bin/godot
g2v config set render.default_resolution 1080p

# 读取单项 / Get single value
g2v config get llm.provider
# 输出 / Output: glm

# 列出全部（API Key 脱敏）/ List all (API key masked)
g2v config list

# 显示配置文件路径 / Show config file path
g2v config path
# 输出 / Output: /Users/xxx/Library/Application Support/game2video/config.json
```

#### 6.2.4 项目与任务管理

```bash
# 项目列表 / Project list
g2v project list --limit 20

# 项目详情 / Project detail
g2v project show <project_id>

# 删除项目 / Delete project
g2v project delete <project_id> --yes

# 导出项目代码包 / Export project code
g2v project export <project_id> -o ./project.zip

# 渲染任务状态 / Render job status
g2v render status <render_id>

# 列出任务 / List renders
g2v render list --status done --limit 20

# 取消任务 / Cancel render
g2v render cancel <render_id>

# 下载结果 / Download result
g2v render download <render_id> --type video -o ./video.mp4
g2v render download <render_id> --type game -o ./game/
```

#### 6.2.5 资产与模板查询

```bash
# 搜索资产 / Search assets
g2v asset search "planet" --type character

# 列出资产 / List assets
g2v asset list --type environment --limit 50

# 资产详情 / Asset detail
g2v asset info <asset_id>

# 列出模板 / List templates
g2v template list --category education

# 模板详情 / Template detail
g2v template show education/solar_system

# 验证自定义模板 / Validate custom template
g2v template validate ./my_template/
```

#### 6.2.6 环境诊断

```bash
# 完整环境诊断 / Full environment check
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

### 6.3 SDK 使用（Python import game2video）

SDK 提供 **embedded**（嵌入式）与 **remote**（远程）两种形态。

#### 6.3.1 安装

```bash
pip install game2video
```

#### 6.3.2 示例 1：基本生成（异步）

```python
# 异步基本生成 / Async basic generation
import game2video
import asyncio

async def main():
    # embedded 模式：同进程直调核心引擎 / Embedded: in-process direct call
    client = game2video.Client.embedded()
    result = await client.generate(game2video.GenerateRequest(
        prompt="太阳系行星运行科普",
        template_id="education/solar_system",
        output_modes=["video", "game"],
        output_dir="./outputs"
    ))
    print(result.video_path)   # ./outputs/xxx/video.mp4
    print(result.game_path)    # ./outputs/xxx/game/index.html
    print(f"成本: ¥{result.cost_cny}")

asyncio.run(main())
```

#### 6.3.3 示例 2：同步便捷调用

```python
# 同步包装（适合脚本场景）/ Sync wrapper (for scripting)
from game2video import ClientSync, GenerateRequest

client = ClientSync()
result = client.generate(GenerateRequest(prompt="太阳系", output_dir="./out"))
print(result.video_path)
```

#### 6.3.4 示例 3：流式进度

```python
# 流式进度 / Stream progress events
import game2video
import asyncio

async def main():
    client = game2video.Client.embedded()
    async for event in client.generate_stream(
        game2video.GenerateRequest(prompt="太阳系")
    ):
        # 实时打印进度 / Print progress in real time
        print(f"\r{event.stage} {event.progress*100:.0f}% {event.message}", end="")
    # 最终结果在最后一个 done 事件 / Final result in last done event

asyncio.run(main())
```

#### 6.3.5 示例 4：批处理

```python
# 并发批处理 / Concurrent batch
import game2video
import asyncio

async def batch():
    client = game2video.Client.embedded()
    prompts = ["太阳系", "细胞结构", "水循环"]
    tasks = [client.generate_async(game2video.GenerateRequest(prompt=p)) for p in prompts]
    job_ids = await asyncio.gather(*tasks)
    # 轮询状态 / Poll status
    for jid in job_ids:
        while True:
            s = await client.render_status(jid)
            if s.status in ("done", "failed"):
                break
            await asyncio.sleep(5)

asyncio.run(batch())
```

#### 6.3.6 示例 5：远程模式

```python
# 远程模式：连接 g2v serve 启动的服务 / Remote: connect to g2v serve
import game2video

client = game2video.Client.remote("https://g2v.example.com", api_key="xxx")
result = await client.generate(game2video.GenerateRequest(prompt="xxx"))
```

#### 6.3.7 示例 6：dry-run 预览代码

```python
# dry-run：只生成代码不渲染 / Dry-run: generate code without rendering
result = await client.generate(game2video.GenerateRequest(
    prompt="太阳系",
    dry_run=True
))
# result.content_graph 可查看，无 video_path
```

#### 6.3.8 上下文管理器

```python
# 推荐用法：with 语句确保资源清理 / Recommended: with statement for cleanup

# 异步 / Async
async with game2video.Client.embedded() as client:
    result = await client.generate(...)

# 同步 / Sync
with ClientSync() as client:
    result = client.generate(...)
```

#### 6.3.9 集成场景示例

```python
# 电商系统自动生成产品演示视频 / E-commerce: auto-generate product demo videos
from game2video import Client, GenerateRequest

async def generate_product_video(product):
    client = Client.embedded()
    result = await client.generate(GenerateRequest(
        prompt=f"为{product.name}生成演示视频，卖点：{product.features}",
        template_id="marketing/product_showcase",
        output_modes=["video"],
        output_dir=f"./videos/{product.id}/"
    ))
    return result.video_path
```

---

## 7. 系统特性

### 7.1 双输出技术（视频 + 游戏）

#### 7.1.1 实现原理

同一份 AI 生成的 Godot 项目代码，通过 `Engine.is_in_movie_maker_mode()` 分支判断，渲染时进入视频编排路径，导出时进入交互逻辑路径：

```gdscript
# main.gd 强制骨架 / Mandatory skeleton in main.gd
extends Node3D

func _ready():
    if Engine.is_in_movie_maker_mode():
        # 视频模式：AI 编排的摄像机与动作 / Video mode: AI-orchestrated camera & actions
        _run_cinematic()
    else:
        # 游戏模式：用户交互 / Game mode: user interaction
        _enable_gameplay()

func _run_cinematic():
    # AI 填充 / AI fills here
    pass

func _enable_gameplay():
    # AI 填充 / AI fills here
    pass
```

#### 7.1.2 视频路径

```bash
# Godot Movie Maker 非实时录制（headless）
# Godot Movie Maker non-real-time recording (headless)
godot --headless --path {project} \
      --write-movie output.avi \
      --resolution 1920x1080 \
      --fixed-fps 30
# 再用 FFmpeg 转 MP4(H.264) + 合成 TTS 配音 + 字幕
```

#### 7.1.3 游戏路径

```bash
# Godot 导出 Web 游戏包（WebAssembly）
# Godot export Web game (WebAssembly)
godot --headless --path {project} \
      --export-release "Web" index.html
# 产出 5 个文件：index.html / index.wasm / index.js / index.pck / index.audio.worklet.js
```

#### 7.1.4 关键指标

| 指标 | 目标 |
|---|---|
| 双输出成功率 | > 80% |
| 增量成本 | < 10%（相比仅视频） |
| 视频录制 60s@1080p | < 5 分钟 |
| Web 游戏导出 | < 1 分钟 |

### 7.2 模板优先策略

**问题**：JAMER 数据显示，LLM 从零生成大型 Godot 项目通过率仅 5.7%。

**方案**：AI 在预置场景模板上填充细节，而非从零生成。系统内置 8 类 MVP 模板：

| 模板 ID | 名称 | 类别 | 视频时长 | 交互类型 |
|---|---|---|---|---|
| `education/solar_system` | 太阳系科普 | 教育 | 60-90s | 点击探索 |
| `dataviz/bar_chart_3d` | 3D 柱状图 | 数据可视化 | 30-60s | 悬停查看 |
| `marketing/product_showcase` | 产品展示 | 产品营销 | 30-60s | 旋转查看 |
| `story/character_drama` | 角色剧情 | 故事生成 | 90-120s | 对话选择 |
| `nature/ecosystem` | 生态系统 | 自然科普 | 60s | 点击生物 |
| `city/aerial_tour` | 城市航拍 | 城市漫游 | 60s | 自由视角 |
| `festival/birthday_card` | 生日贺卡 | 节日祝福 | 15-30s | 点击惊喜 |
| `process/workflow_flow` | 流程图动效 | 流程演示 | 30-60s | 点击节点 |

模板结构规范：
```
godot-templates/{category}/{name}/
├── project.godot              # 项目配置 / Project config
├── export_presets.cfg         # Web 导出 preset / Web export preset
├── scenes/main.tscn           # 主场景（含预置节点）/ Main scene
├── scripts/
│   ├── main.gd                # 根脚本（双输出骨架）/ Root (dual-output skeleton)
│   ├── cinematic.gd           # 视频编排模板 / Cinematic template
│   └── gameplay.gd            # 交互逻辑模板 / Gameplay template
├── assets/                    # 模板专用资产 / Template assets
├── tests/test_main.gd         # GdUnit4 测试 / Tests
├── template.json              # 模板元数据 / Metadata
└── README.md                  # 给 AI 的填充指南 / Fill guide for AI
```

`template.json` 示例：
```json
{
  "id": "education/solar_system",
  "name": "太阳系科普",
  "category": "education",
  "description": "展示八大行星运行，支持点击探索行星详情",
  "default_duration": 60,
  "fill_points": [
    {"name": "planets", "type": "list", "description": "行星列表，含名称/颜色/大小/轨道半径"},
    {"name": "narration", "type": "text", "description": "旁白文本，按场景分段"},
    {"name": "camera_path", "type": "list", "description": "摄像机巡游路径"},
    {"name": "interaction_info", "type": "list", "description": "点击行星显示的信息"}
  ],
  "constraints": {"max_planets": 10, "resolution": "1080p"}
}
```

### 7.3 自动修复闭环

LLM 生成的 GDScript 代码可能在 Godot 中编译/运行失败。系统提供自动修复闭环：

```
AI 生成代码 → Godot headless 测试 → 失败
        ↑                          ↓
        └── 错误信息回传 LLM ←──┘
            （最多 3 轮重试）
```

- **测试框架**：GdUnit4
- **回传内容**：错误类型、错误堆栈、相关代码片段
- **限制**：最多 3 轮，避免无限循环与 token 浪费
- **降级**：若 3 轮后仍失败，标记任务为 `failed`，提示用户手动调整

### 7.4 i18n 中英文支持

详见 4.4 节。覆盖：

- 前端 UI（react-i18next）：`src/locales/zh-CN/` 与 `src/locales/en-US/`
- CLI 输出（Python gettext）：`core_engine/locales/zh_CN/LC_MESSAGES/` 与 `core_engine/locales/en_US/LC_MESSAGES/`
- API 错误消息（Accept-Language 中间件）：根据请求头返回中英文
- 代码注释：强制中英文双语注释规范

CLI 错误消息示例：

```bash
# 中文（默认）/ Chinese (default)
$ g2v generate "太阳系"
✗ Godot 执行失败
  详情: SCRIPT ERROR: ...
  退出码: 4

# 英文 / English
$ g2v generate "solar system" --lang en
✗ Godot execution failed
  Detail: SCRIPT ERROR: ...
  Exit: 4

# JSON 模式（语言无关）/ JSON mode
$ g2v generate "solar system" --lang en --format json
{"error": {"code": "GodotError", "message": "Godot execution failed", "detail": "...", "exit_code": 4}}
```

### 7.5 成本追踪

每次 LLM 调用与渲染任务的成本都被记录到 SQLite，便于审计与优化：

```sql
-- 成本日志表 / Cost log table
CREATE TABLE cost_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    render_id TEXT REFERENCES renders(id),
    component VARCHAR(50),                 -- llm/render/tts
    cost_cny REAL,
    detail TEXT,                           -- JSON
    created_at TEXT DEFAULT (datetime('now'))
);

-- LLM 调用日志表 / LLM call log table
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

成本优化建议：
- 启用 GLM 的 context caching（系统提示词缓存）
- 简化 prompt，减少 RAG 注入量
- 自动修复限制 1 轮（降低 token 消耗）
- 简单场景用 Ollama 本地模型（零成本）

### 7.6 REST API 速览

Python 核心引擎在 `localhost:7878` 暴露 REST 接口：

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/health` | 健康检查 |
| GET / PUT | `/api/settings` | 获取/更新配置 |
| POST | `/api/settings/llm/test` | 测试 LLM 连接 |
| GET / POST | `/api/projects` | 项目列表/创建 |
| GET / DELETE | `/api/projects/{id}` | 项目详情/删除 |
| POST | `/api/renders` | 提交生成任务 |
| GET | `/api/renders/{id}` | 查询状态 |
| GET | `/api/renders/{id}/events` | SSE 进度流 |
| GET | `/api/renders/{id}/video` | 视频文件 |
| GET | `/play/{id}/index.html` | 游戏试玩页 |
| GET | `/api/assets` | 资产检索 |
| GET | `/api/templates` | 模板列表 |

`POST /api/renders` 请求体：
```json
{
  "prompt": "生成太阳系行星运行科普视频",
  "template_id": "education/solar_system",
  "output_modes": ["video", "game"],
  "resolution": "1080p",
  "fps": 30
}
```

响应 202：
```json
{
  "render_id": "uuid",
  "project_id": "uuid",
  "status": "queued",
  "estimated_cost_cny": 1.2
}
```

SSE 推送格式：
```
data: {"stage":"agent","progress":0.3,"message":"AI 生成代码中..."}
data: {"stage":"test","progress":0.5,"message":"运行测试中...","attempts":1}
data: {"stage":"render","progress":0.7,"message":"录制视频中...","sub_mode":"video"}
data: {"stage":"done","progress":1.0,"video_url":"...","game_url":"...","cost_cny":1.15}
```

---

## 8. 关键点与注意事项

### 8.1 Godot 路径配置

- **必须使用 4.4.1+ stable 版本**，避免 4.5+ 新 API 与 LLM 训练语料不一致
- headless 渲染必须用 `gl_compatibility` 渲染器（`project.godot` 中 `renderer/rendering_method=gl_compatibility`）
- 路径含空格/中文时，需用引号包裹或避免
- Web 导出需先安装导出模板：`godot --headless --export-templates-install`
- macOS 路径示例：`/Applications/Godot.app/Contents/MacOS/Godot`

### 8.2 LLM API Key 安全

- **API Key 明文存于 `config.json`**（单机版 MVP 阶段可接受，后续可加密）
- 切勿将含 Key 的 `config.json` 提交到 Git；`.gitignore` 已默认忽略
- CI/CD 场景用环境变量 `G2V_LLM_API_KEY` 注入，避免写入文件
- 多人共享机器时，用独立 OS 账户或 `--profile` 隔离配置
- Key 泄露后立即到 LLM 平台控制台吊销并重新生成

### 8.3 超时设置

- 默认单次渲染超时 `600 秒`（`render.timeout_seconds`）
- 复杂场景（4K、多场景、高多边形）可能超时，建议：
  - 降低分辨率到 1080p
  - 简化需求，减少场景复杂度（多边形 < 50k）
  - 适当调高超时（不推荐 > 1200 秒）
- 沙箱超时后任务自动标记 `failed`，可重试

### 8.4 资产版权

- 系统内置资产库全部 **CC0**（Kenney、Poly Haven、Quaternius、freesound CC0）
- 用户自定义资产需自行确认版权，商用前确保有合法授权
- AI 生成内容的版权归属遵循当地法律（中国 2026 年 1 月起要求 AI 生成内容加水印披露，本方案因非逐帧生成式 AI，可豁免或更易合规）

### 8.5 Web 导出限制

- **SharedArrayBuffer 限制**：Web 游戏需 COOP/COEP 响应头，系统已通过 `CoopCoepMiddleware` 自动配置
- **iOS Safari 兼容性弱**：MVP 阶段标注"推荐桌面 Chrome / Android Chrome"
- **Web 不支持的 Godot 特性**：Compute Shader、部分文件 IO 等；模板中已禁用
- **WebGL2 vs WebGPU**：MVP 用 WebGL2（Compatibility 渲染器），未来跟进 WebGPU
- **游戏资源须同源**：COEP `require-corp` 模式下，所有资源需带 CORP 头或同源

### 8.6 跨平台路径

- 全部使用 `pathlib.Path`，不用字符串拼接
- Windows 路径反斜杠自动处理，但配置文件中建议用正斜杠 `/` 或双反斜杠 `\\`
- PyInstaller 打包后通过 `sys._MEIPASS` 定位内置资产（`paths.py` 已自动处理 frozen 情况）

### 8.7 性能基线

| 场景 | 目标 |
|---|---|
| 单场景 AI 生成成功率 | > 60% |
| 60 秒视频生成成本（LLM token） | < ¥1.5 |
| 60 秒 1080p 视频本地渲染 | < 5 分钟 |
| 双输出成功率 | > 80% |
| 应用安装包体积（不含 Godot 运行时） | < 200 MB |

### 8.8 数据备份

- **SQLite 单文件**：`{userData}/game2video.db` 可直接复制备份
- **配置文件**：`{userData}/config.json` 含 API Key，备份时注意安全
- **项目文件**：`{userData}/projects/{id}/` 是 Godot 项目代码包
- **输出文件**：`{userData}/outputs/{id}/` 含视频与游戏包

---

## 9. 故障排除

### 9.1 Python 引擎启动失败

**现象**：Electron 应用启动后 UI 显示"Python 引擎未就绪"，或 `curl http://localhost:7878/api/health` 无响应。

**排查步骤**：

```bash
# 1. 检查端口 7878 是否被占用 / Check if port 7878 is occupied
lsof -i:7878                      # macOS/Linux
netstat -ano | findstr :7878      # Windows

# 2. 手动启动 Python 引擎查看 stderr / Start Python manually to see stderr
cd core_engine && source venv/bin/activate
python server.py --port 7878

# 3. 检查数据目录权限 / Check data dir permissions
ls -la ~/Library/Application\ Support/game2video/    # macOS
ls -la ~/.config/game2video/                         # Linux
dir %APPDATA%\game2video\                            # Windows

# 4. 查看日志 / Check logs
tail -f ~/Library/Application\ Support/game2video/logs/engine.log
```

**常见原因**：
- 端口 7878 被占用 → 释放端口或改用其他端口
- 数据目录无写权限 → 修改目录权限
- Python 依赖缺失 → 重新 `pip install -r requirements.txt`
- PyInstaller 打包后路径错误 → 检查 `sys._MEIPASS` 处理

### 9.2 Godot 录制失败

**现象**：`g2v generate` 报 `GodotError`，stderr 含 `SCRIPT ERROR` 或 `无法创建窗口`。

**解决方案**：

| 错误 | 原因 | 解决 |
|---|---|---|
| `无法创建窗口` | 无显示环境 | 加 `--headless`；Linux 服务器用 `xvfb-run -a godot ...` |
| `SCRIPT ERROR` | LLM 生成的 GDScript 引用不存在的 API | 自动修复闭环（最多 3 轮）；锁定 Godot 4.4.1 避免新 API |
| `renderer not supported` | 渲染器设置错误 | `project.godot` 中改为 `renderer/rendering_method=gl_compatibility` |
| `export templates not found` | 未安装导出模板 | `godot --headless --export-templates-install` |
| 录制无音频 | 正常行为 | 音频在最终 AVI/MP4 中；TTS 在后期合成时合成 |
| 渲染超时 > 10 分钟 | 场景过复杂 | 限制多边形 < 50k；降低分辨率；调高超时 |

### 9.3 LLM API 错误

| 错误码 | 原因 | 解决 |
|---|---|---|
| 401 Unauthorized | API Key 无效 | 设置页测试连接，检查 Key 格式 |
| 429 Too Many Requests | 限流 | 指数退避重试（系统已实现）；降低并发；切换 Provider |
| 402 Payment Required | 额度不足 | 智谱/DeepSeek 控制台充值 |
| 504 Timeout | 网络超时 | 检查代理；GLM 国内直连无需梯子；Claude 需自备代理 |
| tool calling 不支持 | Provider 限制 | 降级为纯文本生成 + 正则解析 |

```bash
# 测试 LLM 连接 / Test LLM connection
g2v llm test              # 测试当前 Provider / Test current
g2v llm test glm          # 测试指定 / Test specific
g2v llm test --all        # 测试全部 / Test all

# 切换 Provider / Switch provider
g2v llm use deepseek
```

### 9.4 Web 游戏白屏

**原因**：缺 COOP/COEP 响应头，导致 SharedArrayBuffer 不可用。

**解决**：
1. FastAPI 已加 `CoopCoepMiddleware`，确保中间件生效
2. 确保游戏资源同源（wasm 包内资源都是同源，无跨域问题）
3. 浏览器控制台查看具体错误，常见：
   - `SharedArrayBuffer is not defined` → COOP/COEP 未生效
   - `Cross-Origin Resource Policy` 错误 → 资源缺 CORP 头
4. 推荐桌面 Chrome / Android Chrome 试玩；iOS Safari 兼容性弱

### 9.5 双输出游戏导出失败但视频成功

**原因**：交互逻辑层代码 bug，或 Web 不支持的 API。

**解决**：
1. 交互逻辑层独立测试（GdUnit4）
2. Web 导出用 Compatibility 渲染器，禁用 Forward+/Mobile
3. 模板中禁用 Web 不支持特性（Compute Shader 等）
4. 查看 Godot 导出 stderr 日志定位具体 API

### 9.6 应用打包后 Python 找不到资产

**原因**：PyInstaller 的 `sys._MEIPASS` 路径未正确处理。

**解决**：`core_engine/core/paths.py` 已处理 frozen 情况：

```python
def get_assets_dir() -> Path:
    import sys
    if getattr(sys, 'frozen', False):
        return Path(sys._MEIPASS) / "assets"   # PyInstaller 解压目录
    return Path(__file__).parent.parent.parent / "assets"  # 开发环境
```

若仍找不到，检查 `pyinstaller.spec` 的 `datas` 配置是否包含 `assets/`、`godot-templates/`、`prompts/`、`skills/`。

### 9.7 成本超预期

**排查**：

```bash
# 查看成本日志 / View cost logs
sqlite3 ~/.config/game2video/game2video.db \
  "SELECT render_id, component, cost_cny FROM cost_logs ORDER BY created_at DESC LIMIT 20;"

# 查看 LLM 调用日志 / View LLM call logs
sqlite3 ~/.config/game2video/game2video.db \
  "SELECT provider, model, input_tokens, output_tokens, cost_cny, success FROM llm_calls ORDER BY created_at DESC LIMIT 20;"
```

**优化**：
- 启用 GLM 的 context caching（系统提示词缓存）
- 简化 prompt，减少 RAG 注入量
- 自动修复限制 1 轮（降低 token）
- 简单场景用 Ollama 本地模型（零成本）

### 9.8 CLI 找不到 g2v 命令

**原因**：未正确安装 game2video 包，或 PATH 未配置。

**解决**：

```bash
# 重新安装 / Reinstall
pip install game2video

# 检查安装位置 / Check install location
pip show game2video

# 直接调用模块 / Call module directly
python -m game2video.cli.main generate "solar system"

# 从源码可编辑安装 / Editable install from source
cd game2video && pip install -e .
```

### 9.9 退出码参考

CLI 退出码规范（便于脚本判断）：

| 退出码 | 含义 | 示例 |
|---|---|---|
| 0 | 成功 | 正常完成 |
| 1 | 通用错误 | 未知异常 |
| 2 | 配置错误 | API Key 未配置、Godot 路径无效 |
| 3 | LLM 错误 | API 调用失败、限流、额度不足 |
| 4 | Godot 错误 | 项目编译失败、场景加载失败 |
| 5 | 超时 | 渲染超时 |
| 6 | 资产错误 | 引用不存在的资产 |
| 7 | 模板错误 | 模板不存在或无效 |
| 8 | 网络错误 | 远程模式连接失败 |
| 9 | 用户取消 | Ctrl+C |
| 10 | 配额不足 | （远程模式） |

---

## 10. CLI 命令参考

### 10.1 命令树总览

```
g2v
├── config          配置管理 / Configuration management
│   ├── init        交互式初始化 / Interactive init
│   ├── set         设置单项 / Set single value
│   ├── get         读取单项 / Get single value
│   ├── list        列出全部 / List all
│   └── path        显示配置文件路径 / Show config file path
├── generate        ★ 生成视频/游戏（核心命令）/ Generate (core)
├── batch           ★ 批量生成 / Batch generate
├── ex-ide          ★ Ex_IDE 手写模式（渲染零 LLM 成本）/ Ex_IDE handwritten mode (zero LLM in rendering)
│   ├── init        初始化目录与配置 / Init directories & config
│   ├── list        故事/视频状态 / Story & video status
│   └── run         渲染故事 / Render story
├── project         项目管理 / Project management
│   ├── list
│   ├── show
│   ├── delete
│   └── export
├── render          渲染任务管理 / Render job management
│   ├── status
│   ├── list
│   ├── cancel
│   └── download
├── asset           资产库 / Asset library
│   ├── search
│   ├── list
│   └── info
├── template        场景模板 / Scene templates
│   ├── list
│   ├── show
│   └── validate
├── llm             LLM Provider 管理 / LLM provider management
│   ├── list
│   ├── test
│   └── use
├── serve           启动 HTTP 服务模式 / Start HTTP service
├── doctor          环境诊断 / Environment diagnosis
└── version         版本信息 / Version info
```

### 10.2 全局选项

所有命令支持的全局选项：

```bash
g2v [COMMAND] [OPTIONS]

# 全局选项 / Global options
    --config PATH             指定配置文件（覆盖默认）/ Specify config file
    --remote URL              远程模式（覆盖 embedded）/ Remote mode
    --api-key KEY             远程认证 / Remote auth
-v, --verbose                 详细日志（-vv 更详细）/ Verbose
-q, --quiet                   静默模式（仅输出结果）/ Quiet
    --no-color                禁用彩色输出 / Disable color
    --format text|json        全局输出格式 / Output format
-L, --lang zh|en              输出语言（默认跟随系统 locale）/ Output language
    --profile NAME            使用指定 profile / Use profile
    --help                    帮助 / Help
    --version                 版本 / Version
```

### 10.3 g2v generate（核心命令）

```bash
g2v generate [PROMPT] [OPTIONS]

# 参数 / Arguments
PROMPT                       需求描述（位置参数，或用 -p / --stdin）
                              Prompt (positional, or -p / --stdin)

# 选项 / Options
-p, --prompt TEXT            需求描述（与位置参数二选一）/ Prompt
    --stdin                  从标准输入读取（支持管道）/ Read from stdin
-t, --template ID            场景模板 ID / Template ID
-o, --output DIR             输出目录（默认 ./outputs/）/ Output dir
    --modes VIDEO,GAME       输出模式，逗号分隔（默认 video,game）/ Output modes
    --video-only             仅输出视频 / Video only
    --game-only              仅输出游戏 / Game only
-r, --resolution 720p|1080p|4k   分辨率（默认 1080p）/ Resolution
    --fps INT                帧率（默认 30）/ FPS
    --duration INT           目标时长秒（可选）/ Target duration (optional)
    --name NAME              项目名称 / Project name
    --async                  异步模式，立即返回 job_id / Async mode
    --no-wait                同 --async / Same as --async
    --stream                 实时输出进度到 stderr / Stream progress
    --format text|json       输出格式 / Output format
    --remote URL             连接远程服务 / Remote service
    --api-key KEY            远程认证 / Remote auth
    --config PATH            指定配置文件 / Specify config
    --dry-run                只生成代码不渲染 / Dry-run
    --yes                    跳过确认提示 / Skip confirmation
```

**示例**：

```bash
# 基本用法 / Basic usage
g2v generate "生成太阳系行星运行科普视频"

# 指定模板与输出 / Specify template and output
g2v generate "介绍我们的智能手表" -t marketing/product_showcase -o ./marketing/

# 仅视频，JSON 输出 / Video only, JSON output
g2v generate "Q3销售数据柱状图" -t dataviz/bar_chart_3d --video-only --format json | jq .video_path

# 从 stdin 读取 / Read from stdin
echo "生日祝福给小明" | g2v generate --stdin -t festival/birthday_card

# 异步模式 / Async mode
g2v generate "复杂故事" --async --format json

# 流式进度 / Stream progress
g2v generate "太阳系" --stream

# 远程服务 / Remote service
g2v generate "xxx" --remote http://server:7878 --api-key xxx

# 预览代码不渲染 / Dry-run preview
g2v generate "太阳系" --dry-run -o ./preview/

# 英文输出 / English output
g2v generate "solar system" --lang en
```

### 10.4 g2v batch（批量生成）

```bash
g2v batch [OPTIONS]

# 输入 / Input
-i, --input FILE             输入文件（每行一个 prompt，或 JSONL）/ Input file
    --prompts-file FILE      同 -i / Same as -i
    --stdin                  从 stdin 读取 / Read from stdin

# 输出 / Output
-o, --output-dir DIR         输出目录（默认 ./batch_outputs/）/ Output dir

# 模板 / Template
-t, --template ID            所有任务用同一模板 / Same template for all
    --template-file FILE     JSONL，每行 {prompt, template, name}/ Per-task template

# 并发与控制 / Concurrency
-c, --concurrency INT        并发数（默认 1，单机建议 1-2）/ Concurrency
    --continue-on-error      单个失败不中断整批 / Continue on error
    --max-retries INT        单任务最大重试（默认 2）/ Max retries
    --delay SECONDS          任务间隔秒（避免限流）/ Delay between tasks

# 输出报告 / Report
    --format text|json|csv    汇总输出格式 / Summary format
    --report FILE            生成批处理报告 / Generate report
    --resume FILE            从断点续跑 / Resume from checkpoint

# 通用 / Common
    --remote URL             远程模式 / Remote mode
    --config PATH            指定配置文件 / Specify config
```

**示例**：

```bash
# 批量生成营销视频 / Batch marketing videos
g2v batch -i marketing_prompts.txt -t marketing/product_showcase -o ./marketing/ -c 2

# JSONL 带模板配置 / JSONL with per-task template
g2v batch -i tasks.jsonl -o ./outputs/ --report report.json --continue-on-error

# 断点续跑 / Resume
g2v batch -i tasks.jsonl --resume report.json -o ./outputs/

# 管道 / Pipeline
cat prompts.txt | g2v batch --stdin -o ./outputs/
```

### 10.5 g2v config（配置管理）

```bash
# 交互式初始化 / Interactive init
g2v config init [--profile NAME]

# 设置单项 / Set single value
g2v config set <key> <value>
# 示例 / Examples:
g2v config set llm.providers.glm.api_key "your-key"
g2v config set llm.provider glm
g2v config set paths.godot_bin /usr/local/bin/godot
g2v config set render.default_resolution 1080p
g2v config set i18n.language en-US

# 读取单项 / Get single value
g2v config get <key>
# 示例 / Example:
g2v config get llm.provider    # 输出: glm

# 列出全部（API Key 脱敏）/ List all (masked)
g2v config list

# 显示配置文件路径 / Show config file path
g2v config path
```

### 10.6 g2v project（项目管理）

```bash
# 列出项目 / List projects
g2v project list [--limit 20] [--format text|json]

# 查看详情 / Show detail
g2v project show <project_id>

# 删除项目 / Delete project
g2v project delete <project_id> [--yes]

# 导出项目代码包 / Export project code
g2v project export <project_id> -o ./project.zip
```

### 10.7 g2v render（渲染任务）

```bash
# 查询任务状态 / Query status
g2v render status <render_id>

# 列出任务 / List renders
g2v render list [--status done|failed|running] [--limit 20]

# 取消任务 / Cancel render
g2v render cancel <render_id>

# 下载结果 / Download result
g2v render download <render_id> --type video -o ./video.mp4
g2v render download <render_id> --type game -o ./game/
```

### 10.8 g2v asset（资产库）

```bash
# 搜索资产 / Search assets
g2v asset search "planet" [--type character|environment|prop|audio]

# 列出资产 / List assets
g2v asset list --type character [--limit 50]

# 资产详情 / Asset detail
g2v asset info <asset_id>
```

### 10.9 g2v template（模板）

```bash
# 列出所有模板 / List all templates
g2v template list [--category education|dataviz|marketing|story|nature|city|festival|process]

# 模板详情 / Template detail
g2v template show education/solar_system

# 验证自定义模板 / Validate custom template
g2v template validate ./my_template/

# 注册自定义模板 / Register custom template
g2v template register ./my_template/ --id custom/my_template
```

### 10.10 g2v llm（LLM 管理）

```bash
# 列出已配置的 Provider / List configured providers
g2v llm list

# 测试连接 / Test connection
g2v llm test              # 测试当前 Provider / Test current
g2v llm test glm          # 测试指定 / Test specific
g2v llm test --all        # 测试全部 / Test all

# 切换默认 Provider / Switch default
g2v llm use deepseek
```

### 10.11 g2v serve（HTTP 服务）

```bash
# 启动 HTTP 服务 / Start HTTP service
g2v serve [--port 7878] [--host 127.0.0.1] [--auth-key KEY]

# 后台运行 / Daemon mode
g2v serve --port 7878 --daemon

# 带认证 / With auth
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# 其他机器可通过 remote 模式调用 / Other machines can call via remote mode
g2v generate "xxx" --remote http://server:7878 --api-key secret123
```

### 10.12 g2v doctor（环境诊断）

```bash
g2v doctor
# 输出示例 / Example output:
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

### 10.14 实战组合示例

#### 10.14.1 CI/CD 自动生成演示视频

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
          # 安装 Godot / Install Godot
          wget https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64
          chmod +x Godot_* && sudo mv Godot_* /usr/local/bin/godot
          godot --headless --export-templates-install
      - run: |
          # 配置 / Configure
          g2v config set llm.providers.glm.api_key ${{ secrets.GLM_KEY }}
          g2v config set paths.godot_bin /usr/local/bin/godot
      - run: |
          # 生成 / Generate
          g2v generate "为本次 PR 生成演示视频：$PR_TITLE" \
            -t process/workflow_flow \
            --video-only \
            -o ./demo/
      - uses: actions/upload-artifact@v4
        with: { name: demo-video, path: ./demo/ }
```

#### 10.14.2 管道式组合

```bash
# 数据库取需求 → 生成 → 上传 CDN / DB → generate → upload CDN
psql -c "SELECT prompt FROM video_tasks" -t | \
  g2v batch --stdin -o ./outputs/ --format json | \
  jq '.[].video_path' | \
  xargs -I{} aws s3 cp {} s3://my-bucket/videos/

# AI 生成 + 视频压缩 / AI generate + compress
g2v generate "太阳系" --format json | jq -r .video_path | \
  xargs -I{} ffmpeg -i {} -c:v libx264 -crf 28 compressed.mp4
```

#### 10.14.3 远程服务模式

```bash
# 服务器 A：启动服务 / Server A: start service
g2v serve --port 7878 --host 0.0.0.0 --auth-key secret123 --daemon

# 开发者本机：远程调用 / Developer machine: remote call
g2v generate "太阳系" --remote http://server-a:7878 --api-key secret123 -o ./

# Python SDK 远程 / Python SDK remote
python -c "
import game2video, asyncio
async def main():
    client = game2video.Client.remote('http://server-a:7878', api_key='secret123')
    result = await client.generate(game2video.GenerateRequest(prompt='太阳系'))
    print(result.video_path)
asyncio.run(main())
"
```

#### 10.14.4 自定义模板开发

```bash
# 1. 创建自定义模板（Godot 项目）/ Create custom template
mkdir my_template/
# ... 制作 Godot 项目，写 template.json ...

# 2. 验证模板 / Validate template
g2v template validate ./my_template/

# 3. 注册到本地模板库 / Register to local library
g2v template register ./my_template/ --id custom/my_template

# 4. 使用 / Use
g2v generate "xxx" -t custom/my_template
```

---

## 11. Ex_IDE 模式

> 本章为概览与上手指引。完整工作手册（骨架模板、素材调用 API、运镜参数、场景切换、实拍调优经验）见 **[docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md)**；165+ 代码素材的清单与用法见 **[docs/CODE_ASSETS.md](./docs/CODE_ASSETS.md)**。

### 11.1 模式定位与适用人群

Ex_IDE 模式是一条**纯 CLI 流水线**：**手写故事 → 手写代码 → TTS → 成片**。

- **渲染零 LLM 成本**：渲染全流程不调用任何 LLM，无需配置 API Key；驱动代码通常在外部 AI IDE（Codex / Trae / WorkBuddy 等）中编写调试，编码费用取决于所用模型（仓库根目录的 AGENTS.md 可供外部 IDE 的 Agent 直接读取）
- **不依赖 GUI**：无需启动 Electron 桌面应用，一个终端即可完成全部操作
- **复用渲染底座**：与 UI/CLI 模式共享 Godot Movie Maker 渲染、FFmpeg 后期、TTS 引擎与素材库

**适用场景**：驱动 Godot 的代码（运镜、转场、角色动画、场景细节）常需反复修改。此时在**外部 AI 编程 IDE**（Codex、Trae、WorkBuddy 等）中手写并迭代 `main.gd`，往往比"LLM 生成 + 自动修复闭环"更高效、更可控。适合愿意直接编辑代码的开发者与追求精细画面控制的内容创作者。

仓库 `Ex_IDE/videos/` 下已有 **4 个成片示例**（01_张飞美人图之谜、02_三英战吕布之兵器大赏、03_三国武将肾虚大乱斗、04_三国西游联合大阅兵），可直接观摩效果。

### 11.2 目录结构

```
Ex_IDE/
├── ex_ide_config.json     # 专属配置（仅 render/tts/i18n 段，无 LLM）
├── manifest.json          # 每个故事最近一次生成记录
├── stories/               # 故事线（*.md，手写投放）
│   └── 01_xxx.md
├── handwritten/           # ★ 手写代码（必填）：每个故事一个目录
│   └── 01_xxx/
│       ├── main.gd        # 电影时间线（运镜/转场/角色动画）
│       ├── storyboard.json# Content Graph（场景+旁白，供 TTS 与字幕）
│       └── main.tscn      # 可选：手写主场景（缺省自动生成）
├── projects/              # 每个故事的 Godot 代码项目（自动生成，含全部代码素材）
├── tts/                   # TTS 音频与字幕中间产物
├── videos/                # 最终成品 .mp4
└── build/                 # 管线工作区
```

**命名规则**：故事名 = `stories/*.md` 文件名去扩展名；`handwritten/<故事名>/` 目录名必须与之完全一致，否则该故事会被跳过。

### 11.3 快速开始

```bash
g2v ex-ide init                    # 初始化目录与专属配置
# 1. 把故事线写进 Ex_IDE/stories/<故事名>.md
# 2. 在 Ex_IDE/handwritten/<故事名>/ 写 main.gd + storyboard.json
g2v ex-ide run --story <故事名>    # 渲染单个故事（不加 --story 处理全部）
g2v ex-ide list                    # 查看故事/手写代码/视频状态
```

常用 run 参数：

| 参数 | 默认 | 说明 |
|---|---|---|
| `--story` | 全部 | 指定故事名（`stories/*.md` 文件名去扩展名） |
| `--duration` | 150 | 目标视频时长（秒） |
| `-r, --resolution` | 1080p | 720p / 1080p / 4k |
| `--fps` | 30 | 帧率 |
| `--voice` | zh-CN-YunxiNeural | Edge-TTS 配音语音 |
| `--bgm` / `--bgm-volume` | 自动 / 0.18 | 背景音乐开关与音量 |
| `--dry-run` | - | 只生成代码项目不渲染 |
| `--force` | - | 已有成品也强制重新生成 |

### 11.4 storyboard.json 格式要点

storyboard.json 是 Content Graph JSON，也是**旁白文本的唯一来源**（TTS 朗读与字幕都从这里取）：

```json
{
  "title": "三英战吕布之赤兔马偷鸡案",
  "description": "一句话中英简介",
  "scenes": [
    {
      "id": "scene_1",
      "name": "桃园结义之烧鸡失踪",
      "duration": 18.0,
      "camera": {"mode": "orbit", "target": "trio"},
      "narration": "旁白正文（该场 TTS 朗读与字幕内容）…"
    }
  ]
}
```

- `duration`：每场秒数，各场之和应与 `--duration` 大致对齐
- `camera.mode`：提示性运镜标注（`cut/pan/orbit/follow/push` 等），实际运镜以 main.gd 为准
- `narration`：**必须有**——缺失则该场无配音无字幕；每 13 秒场景旁白控制在 58 字以内，否则 TTS 会截断

完整字段说明见 [docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md) 第 3 节。

### 11.5 main.gd 编写要点

完整编写指南（骨架模板、素材调用 API、运镜范式、场景切换四步法、实拍调优经验）见 **[docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md) 第 4~7 节**，此处仅列核心要点：

- **电影时间线骨架**：`extends Node3D`，用全局时钟 `t` 与场景序号驱动各场景依次上演；`SCENE_DUR` 数组须与 storyboard.json 各场 `duration` 一致
- **素材调用**：系统内置 **165+ 代码素材**（角色/兵器/场景/特效），渲染管线会**自动全部导出**到项目 `res://assets/<id>.gd`，直接 `preload(...).new()` 实例化即可；素材清单与 API 见 [docs/CODE_ASSETS.md](./docs/CODE_ASSETS.md)
- **运镜**：推/拉/摇/移/环绕/跟拍均在 `_process` 内插值实现；长焦压缩建议 `cam.fov = 38`；近景/特写必须关闭 `scene_sky_env` 的 `mist_on`，否则雾球会糊掉画面
- **GDScript 4.4**：`@onready/await/Signal` 是 4.x API；禁用 C 三目 `?:`；`clamp()/max()/abs()` 返回 Variant，须显式声明 `var k: float = clamp(...)`
- **一次性特效**：`fx_*` 素材播完自毁，不要长期持有其引用

### 11.6 与 UI/CLI 模式的关系

| 维度 | Electron 桌面 UI / g2v CLI | Ex_IDE 模式 |
|---|---|---|
| 代码来源 | LLM 从自然语言生成 GDScript | 手写（可用外部 AI 编程 IDE 辅助） |
| LLM 成本 | 有（token 计费，走自动修复闭环） | 零 |
| 故事与分镜 | LLM 从提示词推导 | 手写 `stories/*.md` + `storyboard.json` |
| 交互入口 | 桌面应用 / `g2v generate` 等命令 | `g2v ex-ide init / list / run` |
| 渲染底座 | Godot Movie Maker + FFmpeg + TTS | 同左（共享） |
| 输出 | 视频 + Web 游戏双形态 | 视频（`Ex_IDE/videos/*.mp4`） |

三种模式可按项目需要混用：例如先用 UI/CLI 模式快速出原型验证叙事，再转入 Ex_IDE 模式精修运镜与画面细节。

---

## 附录：快速参考卡

### A.1 常用命令速查

| 任务 | 命令 |
|---|---|
| 环境诊断 | `g2v doctor` |
| 配置 API Key | `g2v config set llm.providers.glm.api_key "xxx"` |
| 测试 LLM | `g2v llm test` |
| 基本生成 | `g2v generate "需求描述"` |
| 指定模板生成 | `g2v generate "需求" -t education/solar_system` |
| 仅视频 | `g2v generate "需求" --video-only` |
| 流式进度 | `g2v generate "需求" --stream` |
| 批量生成 | `g2v batch -i prompts.txt -o ./outputs/` |
| 异步生成 | `g2v generate "需求" --async --format json` |
| 查看任务 | `g2v render status <id>` |
| 项目列表 | `g2v project list` |
| 模板列表 | `g2v template list` |
| 启动服务 | `g2v serve --port 7878` |
| 切换语言 | `g2v --lang en generate "solar system"` |
| Ex_IDE 初始化 | `g2v ex-ide init` |
| Ex_IDE 渲染 | `g2v ex-ide run --story <故事名>` |
| Ex_IDE 状态 | `g2v ex-ide list` |

### A.2 关键路径速查

| 平台 | 数据目录 |
|---|---|
| macOS | `~/Library/Application Support/game2video/` |
| Windows | `%APPDATA%\game2video\` |
| Linux | `~/.config/game2video/` |

### A.3 官方资源

| 资源 | 地址 |
|---|---|
| 项目主页 | https://github.com/carpenterma7/game2video |
| 文档 | https://game2video.readthedocs.io |
| PyPI 包 | https://pypi.org/project/game2video |
| 智谱开放平台 | https://open.bigmodel.cn/ |
| Godot 官网 | https://godotengine.org |
| FFmpeg 官网 | https://ffmpeg.org |

---

*本手册与 [OPERATIONS_MANUAL_EN.md](./OPERATIONS_MANUAL_EN.md) 内容对应。如遇未覆盖问题，请先运行 `g2v doctor` 诊断环境，再查阅 [docs/CLI_REFERENCE.md](./docs/CLI_REFERENCE.md)（CLI 命令详解）与 [docs/EX_IDE_GUIDE.md](./docs/EX_IDE_GUIDE.md)（Ex_IDE 工作手册），或提交 GitHub Issue。*
