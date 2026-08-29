<div align="center">

# game2video

### 🎮 用 LLM 生成 Godot 代码驱动游戏引擎，同一份代码零边际成本输出视频 + 游戏 + 互动叙事
### 🎮 LLM-generated Godot code drives the engine — one codebase, zero marginal cost, outputs video + game + interactive narrative

[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![Godot](https://img.shields.io/badge/Godot-4.4.1-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![License: PolyForm NC](https://img.shields.io/badge/License-PolyForm--NC%201.0.0-00ADD8?=&logo=opensourceinitiative&logoColor=white)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-ff69b4?logo=github&logoColor=white)](https://github.com/carpenterma7/game2video/pulls)

**中文** · 一个自然语言提示词 → LLM 生成 GDScript → 本地 Godot 4.4 渲染 → FFmpeg 后处理 → 同时得到 `.mp4` 视频、可运行游戏与互动叙事。
**English** · One natural-language prompt → LLM generates GDScript → rendered by local Godot 4.4 → FFmpeg post-processing → get an `.mp4` video, a runnable game and interactive narrative, all at once.

> ℹ️ **关于预览效果的说明 / A note on preview quality**
> **中文**：目前的样例视频效果较为粗糙，**仅仅因为内置代码素材还不够精细**，并不代表系统能力上限。用户完全可以指挥 LLM 制作更精细的素材、动作与特效——**视频质量完全取决于代码质量**，代码越精细，画面越精致。
> **English**: The sample videos below look rough **only because the built-in code assets are not yet refined** — it is not the ceiling of the system. You can direct the LLM to craft finer assets, actions and special effects: **video quality is entirely determined by code quality** — the finer the code, the better the picture.

</div>

---

## 目录 / Table of Contents

- [📖 项目背景 / Background](#-项目背景--background)
- [✨ 核心优势 / Why game2video](#-核心优势--why-game2video)
- [🏗️ 系统架构 / Architecture](#️-系统架构--architecture)
- [🎛️ 三种使用方式 / Three Ways to Use](#️-三种使用方式--three-ways-to-use)
- [💰 易用性与成本 / Ease of Use & Cost](#-易用性与成本--ease-of-use--cost)
- [🖼️ 系统截图 / Screenshots](#️-系统截图--screenshots)
- [🎬 样例视频 / Sample Videos](#-样例视频--sample-videos)
- [🚀 安装与快速开始 / Installation & Quick Start](#-安装与快速开始--installation--quick-start)
- [🎨 场景模板 / Templates](#-场景模板--templates)
- [📚 文档 / Documentation](#-文档--documentation)
- [🗺️ 路线图 / Roadmap](#️-路线图--roadmap)
- [🤝 贡献 / Contributing](#-贡献--contributing)
- [📮 联系作者 / Contact](#-联系作者--contact)
- [📄 许可证 / License](#-许可证--license)

---

## 📖 项目背景 / Background

> **中文**
> 大模型直接生成视频（Sora / Runway / 可灵等扩散模型路线）存在三大硬伤：**逐帧生成的算力成本极高**、**物理规律容易违反**、**只能输出视频一种形态**。
>
> game2video 换了一条路：**让 LLM 生成代码，而不是生成像素**。LLM 只需输出一份 GDScript（纯文本 token，成本极低），由本地 Godot 游戏引擎负责渲染——物理、光影、动画全部由引擎保证。更妙的是：**同一份代码既能录成视频，也能导出为可交互游戏**，这是扩散模型（生成像素而非代码）在原理上无法跨越的代差。
>
> **English**
> Direct video generation (the diffusion route taken by Sora / Runway / Kling) has three hard flaws: **prohibitively expensive frame-by-frame compute**, **frequent physics violations**, and **video as the only output form**.
>
> game2video takes a different road: **the LLM generates code, not pixels**. The LLM only writes a GDScript file (plain-text tokens, extremely cheap), and the local Godot engine does the rendering — physics, lighting and animation are all guaranteed by the engine. Better still: **the very same codebase yields both a recorded video and an exportable interactive game** — a gap that pixel-generating diffusion models cannot bridge in principle.

**流水线 / Pipeline:**

```
自然语言提示词 / Natural-language prompt
        │
        ▼
LLM 生成 GDScript（纯文本，成本极低）/ LLM generates GDScript (text only, tiny cost)
        │
        ▼
本地 Godot 4.4.1 渲染（Movie Maker 离屏录制）/ Local Godot 4.4.1 renders (Movie Maker offscreen)
        │
        ▼
FFmpeg 后处理（编码 / 配音 / 字幕 / BGM）/ FFmpeg post-process (encode / TTS / subtitles / BGM)
        │
        ├──▶ 🎬 视频 .mp4（可直接发布抖音 / YouTube 等）/ Video, ready for Douyin / YouTube
        ├──▶ 🎮 可运行 Godot 游戏 / Playable Godot game
        └──▶ 🕹️ 互动叙事 / Interactive narrative
```

---

## ✨ 核心优势 / Why game2video

### 与主流方案对比 / Comparison with Mainstream Solutions

| 维度 / Dimension | 🎬 **game2video** | 🔴 Sora | 🟠 Runway Gen-3 | 🟡 可灵 / Kling |
|---|:---:|:---:|:---:|:---:|
| **生成范式 / Paradigm** | LLM 生成 Godot 代码 / LLM writes Godot code | 扩散模型逐帧 / diffusion, frame by frame | 扩散模型逐帧 / diffusion, frame by frame | 扩散模型逐帧 / diffusion, frame by frame |
| **输出 / Output** | ✅ 视频 + 🎮 可玩游戏 + 互动叙事 / video + playable game + interactive narrative | 仅视频 / video only | 仅视频 / video only | 仅视频 / video only |
| **60s 成本 / Cost** | **¥0.1 ~ ¥2**（视模型而定 / model-dependent） | \$6.00 | \$10+ | ¥3.5/段 |
| **物理一致性 / Physics** | ✅ 引擎保证 / engine-guaranteed | ❌ 易违反 / often violated | ❌ 易违反 / often violated | ⚠️ 一般 / mediocre |
| **可二次编辑 / Editable** | ✅ GDScript 源码 / source code | ❌ 黑盒 / black box | ❌ 黑盒 / black box | ❌ 黑盒 / black box |
| **开源 / Open Source** | ✅ 源码开放（非商业免费 / non-commercial free） | ❌ 闭源 / closed | ❌ 闭源 / closed | ❌ 闭源 / closed |

### 好处与作用 / Benefits & Use Cases

| # | 中文 | English |
|---|------|---------|
| 1️⃣ | **成本降低 95%+**：用 flash 级模型，一条 2 分钟视频只需几毛钱人民币（约合几美分） | **95%+ cost cut**: with flash-tier models, a 2-minute video costs only a few Mao ≈ a few US cents |
| 2️⃣ | **本地小模型 = 0 成本**：接 Ollama 等本地模型，生成费用为零 | **Local models = zero cost**: hook up Ollama or any local LLM and pay nothing |
| 3️⃣ | **视频 + 游戏双输出**：一次创作，两种产品形态 | **Dual output**: one creation, two product forms |
| 4️⃣ | **物理/动画由引擎保证**：不会出现六根手指、穿模、反重力 | **Engine-guaranteed physics**: no six fingers, no clipping, no anti-gravity |
| 5️⃣ | **源码级可编辑**：生成的 GDScript 可读、可改、可复用 | **Source-level editable**: generated GDScript is readable, hackable, reusable |
| 6️⃣ | **批量内容工厂**：营销视频、儿童故事、科普动画、短视频账号矩阵 | **Content factory at scale**: marketing clips, kids' stories, science animations, short-video account matrices |
| 7️⃣ | **全流程本地化**：渲染、TTS、剪辑均在本地完成，内容不出机器 | **Fully local pipeline**: rendering, TTS and editing all on your machine |

---

## 🏗️ 系统架构 / Architecture

```
┌───────────────────────────────────────────────────────────────────────┐
│                        🎛️ 三种使用入口 / Three Entrances                │
│                                                                       │
│  🖥️ 桌面 UI (Electron)     ⌨️ CLI (g2v)     📝 Ex_IDE 手写流水线      │
│  React 18 + TS + AntD 5   Typer 命令行      故事.md + main.gd 手写     │
│  Desktop UI               CLI            Hand-written pipeline       │
│                                       (可配合 / pairs with Codex/Trae/WorkBuddy)│
└──────────────────────────────┬────────────────────────────────────────┘
                               │ REST / SSE / 直接调用 / direct calls
                               ▼
┌───────────────────────────────────────────────────────────────────────┐
│                     ⚙️ 核心引擎 / Core Engine                          │
│                    Python 3.11+ / FastAPI / SQLite                    │
│                                                                       │
│  ┌───────────┐ ┌───────────┐ ┌───────────┐ ┌───────────┐ ┌────────┐ │
│  │ LLM 路由  │ │ 模板系统  │ │ 自动修复  │ │ TTS 引擎  │ │ 成本   │ │
│  │ 16+ Prov  │ │ 8 模板    │ │ ≤3 轮闭环 │ │ 7 引擎    │ │ 追踪   │ │
│  │ LLM Router│ │ Templates │ │ Auto-Fix  │ │ TTS (7)   │ │ Cost   │ │
│  └─────┬─────┘ └─────┬─────┘ └─────┬─────┘ └─────┬─────┘ └───┬────┘ │
│        └─────────────┴──────┬──────┴─────────────┴────────────┘      │
│                              ▼                                        │
│          🧠 Content Graph (JSON 中间表示 / intermediate repr)          │
│                     │ GDScript 代码生成 / code generation             │
│   🧩 165+ 代码素材库（角色/兵器/场景/特效，纯 GDScript）                │
│      165+ code assets (characters / weapons / scenes / FX)            │
└──────────────────────────────┬────────────────────────────────────────┘
                               ▼
┌───────────────────────────────────────────────────────────────────────┐
│                        🎮 运行时 / Runtime                             │
│   ┌────────────────────┐          ┌──────────────────────────┐        │
│   │    Godot 4.4.1     │          │         FFmpeg           │        │
│   │  Movie Maker 离屏   │ ───────▶ │   音视频编码 / mux /     │        │
│   │  渲染 + 互动执行    │          │   配音 / 字幕 / BGM      │        │
│   │  offscreen render  │          │ encode / TTS / subs /    │        │
│   │  + interactive run │          │ BGM                      │        │
│   └────────────────────┘          └──────────────────────────┘        │
└──────────────────────────────┬────────────────────────────────────────┘
                               │
                ┌──────────────┼──────────────┐
                ▼              ▼              ▼
          🎬 视频文件     🎮 可玩游戏      🕹️ 互动叙事
          🎬 Video       🎮 Game (.pck)  🕹️ Interactive
```

### 核心数据流 / Core Data Flow

```
用户提示词 ──▶ LLM 生成 GDScript ──▶ Godot 执行渲染 ──▶ 视频 / 游戏 / 成本统计
User prompt ──▶ LLM writes GDScript ─▶ Godot renders ──▶ video / game / cost
                 ▲                                        │
                 └──── 🔧 自动修复闭环（≤3 轮）◀── 执行失败回传 ──┘
                 └──── 🔧 auto-repair loop (≤3 rounds) ◀── execution error ─┘
```

### 关键目录 / Key Directories

```
core_engine/            # FastAPI 后端 + 业务核心（LLM/TTS/渲染/修复闭环）
                        # FastAPI backend + core (LLM / TTS / render / repair)
game2video/             # Python SDK + CLI（g2v 命令）/ Python SDK + CLI (g2v)
frontend/               # Electron + React 桌面应用 / Electron + React desktop app
assets/code_assets/     # ★ 165+ 代码素材库（纯 GDScript，零二进制依赖）
                        # ★ 165+ code assets (pure GDScript, zero binaries)
godot-templates/        # 场景模板 / scene templates
Ex_IDE/                 # ★ Ex_IDE 手写模式（stories / handwritten / videos）
                        # ★ Ex_IDE mode (stories / handwritten / videos)
scripts/                # 运行时下载 / 素材构建 / 打包脚本
                        # runtime download / asset build / packaging scripts
docs/                   # CLI 参考 / 素材库 / Ex_IDE 指南 / 开源指南等
                        # CLI ref / asset library / Ex_IDE guide / release guide
```

---

## 🎛️ 三种使用方式 / Three Ways to Use

> **中文**：系统提供三种互补的使用方式，覆盖从"零代码小白"到"专业开发者"的全谱系需求。
> **English**: Three complementary ways to use the system, covering everyone from zero-code beginners to professional developers.

### 方式 1：🖥️ 桌面 UI（推荐新手）/ Desktop UI (Recommended for Beginners)

图形界面一站式创作：新建项目（分辨率 / 帧率 / 输出模式）→ 配置 LLM 角色映射 → 编写故事线 → 管理素材 → 生成驱动代码 → 渲染出片。支持 TTS 配音、字幕、BGM、实时进度推送与游戏试玩。

A one-stop GUI workflow: create a project (resolution / FPS / output modes) → configure LLM role mapping → write the storyline → manage assets → generate driver code → render. Includes TTS dubbing, subtitles, BGM, live progress streaming and an in-app game player.

```bash
g2v serve          # 启动 Web UI / Launch Web UI（或直接运行 Electron 桌面应用）
```

### 方式 2：⌨️ CLI 命令行（适合自动化）/ CLI (For Automation)

完整的 `g2v` 命令行：单条生成、批量生产、配置管理、成本查询、健康检查，可嵌入 CI/CD 与脚本流水线。

The full `g2v` CLI: single-shot generation, batch production, config management, cost queries and health checks — embeddable in CI/CD and shell pipelines.

```bash
g2v generate "太阳系行星运行科普视频" -t education/solar_system   # 生成视频+游戏 / video + game
g2v batch -i prompts.txt -o ./outputs/ -c 2                       # 批量生成 / batch generate
g2v config init && g2v doctor                                     # 初始化与体检 / init & health check
```

详见 / See [docs/CLI_REFERENCE.md](docs/CLI_REFERENCE.md)。

### 方式 3：📝 Ex_IDE 手写模式（配合外部 AI IDE）/ Ex_IDE Hand-written Mode (With External AI IDEs)

**中文**：驱动 Godot 的代码经常需要反复修改调试，直接在外部 AI IDE 里编码、调试会方便得多。Ex_IDE 模式就是为此设计的纯 CLI 流水线：

1. 编写故事线：`Ex_IDE/stories/<故事名>.md`
2. 编写驱动代码：`Ex_IDE/handwritten/<故事名>/main.gd`（运镜/转场/角色动画）+ `storyboard.json`（分镜与旁白）——**代码通常交给 Codex、Trae、WorkBuddy 等外部 AI IDE 的编程助手来写**，在 IDE 里可以边改边调、快速迭代
3. 一条命令完成 TTS 配音 + 字幕 + BGM + 渲染成片

渲染流水线本身不调用 LLM；编码由外部 AI IDE 完成，**费用取决于所用 IDE/模型**（用 flash 级模型同样只要几毛钱人民币，约合几美分；用本地模型则为 0）。仓库根目录已内置 [AGENTS.md](AGENTS.md)——一份面向外部 IDE AI Agent 的项目指南（目录结构、代码规范、常见陷阱），Codex / Trae / WorkBuddy 等 Agent 可直接读取调用，无需人工解释项目。内置 165+ 代码素材（三国/西游人物、兵器、场景、特效）开箱即用。

**English**: The Godot driver code often needs frequent iteration — writing and debugging it inside an external AI IDE is far more convenient. Ex_IDE is a pure-CLI pipeline built for exactly that:

1. Write the story: `Ex_IDE/stories/<name>.md`
2. Write the driver: `Ex_IDE/handwritten/<name>/main.gd` (camera / transitions / animations) + `storyboard.json` (scenes & narration) — **typically authored by coding assistants in Codex, Trae, WorkBuddy or other external AI IDEs**, where you can edit and debug iteratively
3. One command produces the final video with TTS dubbing, subtitles and BGM

The render pipeline itself makes no LLM calls; coding is done in your external AI IDE, so **the cost depends on the IDE/model you use** (flash-tier models cost only a few cents; local models are free). The repo ships [AGENTS.md](AGENTS.md) at its root — a project guide for external IDE agents (directory layout, code style, common pitfalls) that Codex / Trae / WorkBuddy agents can read directly. 165+ built-in code assets (Three-Kingdoms / Journey-West characters, weapons, scenes and FX) work out of the box.

```bash
g2v ex-ide init                    # 初始化 / initialize
g2v ex-ide run --story 01_张飞美人图之谜    # 渲染成片 / render a story
g2v ex-ide list                    # 查看状态 / status overview
```

详见 / See [docs/EX_IDE_GUIDE.md](docs/EX_IDE_GUIDE.md)（含运镜参数、灯光避坑、成片 QA 等实战经验 / incl. camera parameters, lighting pitfalls, finished-video QA and other hands-on tips）。

---

## 💰 易用性与成本 / Ease of Use & Cost

> **中文**：设计目标——让"做出一条能发布的视频"这件事，便宜到可以随便试错，简单到不需要编程背景。
> **English**: Design goal — make "producing a publishable video" cheap enough to experiment freely and simple enough to need no programming background.

| 特性 / Feature | 说明 / Description |
|---|---|
| 🔧 **一键搭建环境 / One-click setup** | 克隆仓库后运行 `./dev.sh`，交互式菜单覆盖依赖安装、运行时下载（Godot + FFmpeg）、开发/生产启停、打包、测试、诊断等 29 项常用操作 / after cloning, `./dev.sh` opens an interactive menu covering dependency install, runtime download (Godot + FFmpeg), dev/prod start-stop, packaging, tests and diagnostics — 29 common actions in one place |
| 🪙 **flash 模型极低成本 / Flash-model cheapness** | 使用 GLM-4-Flash 等 flash 级模型，**一条 2 分钟视频只需几毛钱人民币（约几美分 / a few US cents）** / with flash-tier models like GLM-4-Flash, **a 2-minute video costs only a few Mao (≈ a few US cents)** |
| 🧠 **本地模型零费用 / Local models = free** | 接入 Ollama 等本地小模型，LLM 费用为 **0**（Ex_IDE 模式的编码成本也取决于所选模型）/ hook up Ollama or other local models and the LLM cost is **zero** (Ex_IDE coding costs also depend on your chosen model) |
| ✍️ **写代码要求不高 / Low coding bar** | 只需用自然语言描述需求；Ex_IDE 模式的 `main.gd` 也可交由 Codex / Trae / WorkBuddy 等 AI 编程助手代写 / just describe what you want in natural language; in Ex_IDE mode the `main.gd` can be written by AI coding assistants like Codex / Trae / WorkBuddy |
| 🧩 **零素材架构 / Zero-material assets** | 165+ 视觉素材全部是**纯 GDScript 代码**（角色/兵器/场景/特效），随仓库分发、无需下载模型文件 / all 165+ visual assets (characters / weapons / scenes / FX) are **pure GDScript code** shipped with the repo — no model downloads |
| 🌐 **中英双语 / Bilingual** | CLI / UI / 文档 / 代码注释全面中英双语 / bilingual CLI, UI, docs and code comments |

```bash
git clone https://github.com/carpenterma7/game2video.git
cd game2video
./dev.sh        # 一键进入交互式管理菜单 / one-click interactive management menu
```

---

## 🖼️ 系统截图 / Screenshots

> **中文**：桌面 Studio 从故事到成片的完整创作流程，以及模型 / 语音 / 引擎 / 素材等配置页面。
> **English**: The desktop Studio's end-to-end creation flow, plus model / voice / engine / asset configuration pages.

| 创作流程 / Creation Flow | 说明 / Caption |
|:---:|---|
| ![Agent Config](ReadMe-preview/1.png) | **创作流程 · Agent 配置** — 为故事/引擎代码/资产等环节映射 LLM 角色 / **Workflow · Agent Config** — map LLM roles to story, engine code and asset stages |
| ![Skills](ReadMe-preview/3.png) | **创作流程 · 故事线编辑** — 自定义剧情、LLM 生成、文件导入 / **Workflow · Story** — custom storyline, LLM-generated or imported |
| ![Assets](ReadMe-preview/4.png) | **创作流程 · 项目资产** — 内置素材统计与 LLM 资产生成 / **Workflow · Assets** — builtin asset stats and LLM asset generation |
| ![Generate](ReadMe-preview/5.png) | **创作流程 · 代码生成** — 驱动代码一键生成与预览 / **Workflow · Generate Code** — one-click driver code generation |
| ![New Creation](ReadMe-preview/6.png) | **新建创作** — 分辨率 / 帧率 / 输出模式（视频+游戏）/ 渲染选项 / **New Creation** — resolution, FPS, output modes (video + game), render options |

| 系统配置 / Configuration | 说明 / Caption |
|:---:|---|
| ![AI Model](ReadMe-preview/7.png) | **AI 模型管理** — 50+ LiteLLM Provider（云端/本地/自定义）/ **AI Model** — 50+ LiteLLM providers (cloud / local / custom) |
| ![Voice](ReadMe-preview/8.png) | **语音配音（TTS）** — 多引擎、音色、语速音量试听 / **Voice (TTS)** — engines, voices, rate & volume preview |
| ![Engine](ReadMe-preview/9.png) | **引擎与模块** — Godot / FFmpeg / 依赖安装状态一览 / **Engine & Modules** — Godot / FFmpeg / dependency status |
| ![Materials](ReadMe-preview/10.png) | **代码素材库** — 165+ 角色 / 兵器 / 场景 / 特效 / **Materials** — 165+ character / weapon / scene / FX code assets |
| ![BGM](ReadMe-preview/11.png) | **BGM 音乐库** — CC0 背景音乐管理 / **BGM Library** — CC0 background music |
| ![dev.sh](ReadMe-preview/12.png) | **`./dev.sh` 交互式管理菜单** — 29 项开发运维操作一键直达 / **`./dev.sh` menu** — 29 one-click dev & ops actions |

---

## 🎬 样例视频 / Sample Videos

> **中文**：以下成片全部由本系统 Ex_IDE 模式生成（外部 AI IDE 编写故事与 GDScript + 自动 TTS 配音/字幕/BGM），可直接发布短视频平台。每个视频截取了中间 10 秒做成 GIF 动画在下方直接播放（无声）；点击标题旁的 🔗 查看完整成片（含配音）。
> **English**: All samples below were produced by the Ex_IDE mode (stories & GDScript written in external AI IDEs + automated TTS / subtitles / BGM) — ready to publish. Each entry shows a 10-second animated GIF excerpt (silent) that plays inline; click the 🔗 next to the title for the full video with voice-over.

**1. 张飞美人图之谜 / The Mystery of Zhang Fei's Beauty Portrait** — 三国搞笑悬疑 / Three-Kingdoms comedy mystery（~2 min）· [🔗 完整视频 / Full video](Ex_IDE/videos/01_张飞美人图之谜.mp4)

![张飞美人图之谜 GIF](ReadMe-preview/gifs/01_张飞美人图之谜.gif)

**2. 三英战吕布之兵器大赏 / Three Heroes vs Lü Bu: Weapon Expo** — 三国打斗 + 兵器特写 / Three-Kingdoms duel + weapon close-ups（~2.3 min）· [🔗 完整视频 / Full video](Ex_IDE/videos/02_三英战吕布之兵器大赏.mp4)

![三英战吕布之兵器大赏 GIF](ReadMe-preview/gifs/02_三英战吕布之兵器大赏.gif)

**3. 三国武将肾虚大乱斗 / The Kidney-Deficiency Brawl** — 三国恶搞群战 / Three-Kingdoms parody brawl（~2.4 min）· [🔗 完整视频 / Full video](Ex_IDE/videos/03_三国武将肾虚大乱斗.mp4)

![三国武将肾虚大乱斗 GIF](ReadMe-preview/gifs/03_三国武将肾虚大乱斗.gif)

**4. 三国西游联合大阅兵 / Three-Kingdoms × Journey-West Joint Parade** — 跨作品大阅兵 / Cross-over grand parade（~2.4 min）· [🔗 完整视频 / Full video](Ex_IDE/videos/04_三国西游联合大阅兵.mp4)

![三国西游联合大阅兵 GIF](ReadMe-preview/gifs/04_三国西游联合大阅兵.gif)

> 💡 **中文**：对应的故事与手写代码在 [Ex_IDE/stories/](Ex_IDE/stories) 与 [Ex_IDE/handwritten/](Ex_IDE/handwritten)，可直接作为创作模板。
> 💡 **English**: The stories and hand-written code live in [Ex_IDE/stories/](Ex_IDE/stories) and [Ex_IDE/handwritten/](Ex_IDE/handwritten) — use them directly as templates.

---

## 🚀 安装与快速开始 / Installation & Quick Start

> ⚠️ **运行时需另行下载 / Runtimes must be downloaded separately**
> **中文**：Godot 引擎与 FFmpeg 体积过大（约 440MB），**不随 GitHub 仓库分发**。克隆仓库后请先运行 `python scripts/download_runtimes.py` 下载到本地 `runtimes/` 目录（被 .gitignore 排除），首次渲染前完成即可。
> **English**: The Godot engine and FFmpeg are too large (~440MB) to ship **in the GitHub repo**. After cloning, run `python scripts/download_runtimes.py` to fetch them into the local `runtimes/` directory (git-ignored) — do this once before your first render.

### 方式 1：源码运行（推荐）/ From Source (Recommended)

```bash
git clone https://github.com/carpenterma7/game2video.git
cd game2video

# 一键搭建 / One-click setup
./dev.sh                                    # 交互式菜单：选 27 安装全部依赖 / interactive menu: pick 27 to install all deps
python scripts/download_runtimes.py         # ★ 下载 Godot + FFmpeg（仓库不含，约 440MB）/ fetch Godot + FFmpeg (not in repo, ~440MB)
python scripts/download_bgm.py              # 下载 CC0 BGM（视觉素材已是纯代码，无需下载）/ fetch CC0 BGM (visual assets are pure code)

# 启动 / Launch
g2v serve                                   # Web UI（或 ./dev.sh 选 1 全栈开发模式）/ Web UI (or ./dev.sh option 1 for full-stack dev mode)
```

### 方式 2：PyPI 安装 / PyPI Install

```bash
pip install game2video
g2v config init                             # 交互式配置 LLM Key / interactive LLM key setup
g2v generate "太阳系行星运行科普视频" -t education/solar_system
```

### 方式 3：Ex_IDE 手写模式（配合外部 AI IDE）/ Ex_IDE Hand-written Mode (With External AI IDEs)

```bash
g2v ex-ide init                             # 初始化目录 / initialize directories
# 在外部 AI IDE 中编写 Ex_IDE/stories/05_我的故事.md 与 Ex_IDE/handwritten/05_我的故事/main.gd
# Author Ex_IDE/stories/05_my_story.md and Ex_IDE/handwritten/05_my_story/main.gd in your AI IDE
g2v ex-ide run --story 05_我的故事           # 渲染成片到 Ex_IDE/videos/ / render into Ex_IDE/videos/
```

### Python SDK

```python
import asyncio
from game2video import Client, models

async def main():
    # 嵌入式（同进程，最快）/ Embedded (in-process, fastest)
    async with Client.embedded() as client:
        result = await client.generate(
            models.GenerateRequest(prompt="太阳系", template_id="education/solar_system")
        )
        print(f"视频 / Video: {result.video_path}")
        print(f"游戏 / Game: {result.game_path}")
        print(f"成本 / Cost: ¥{result.cost_cny:.4f}")

asyncio.run(main())
```

---

## 🎨 场景模板 / Templates

| 分类 / Category | 模板 ID / Template ID | 适用场景 / Use Case |
|---|---|---|
| 📚 教育 / Education | `education/solar_system` | 科普视频、知识讲解、教学动画 / science popularization, explainer & teaching animations |
| 📊 数据可视化 / Data Viz | `data_viz/dashboard` | 财报、销售数据、KPI 展示 / financial reports, sales data, KPI dashboards |
| 🏯 古风仙侠 / Xianxia | `story/xianxia` | 仙侠叙事、古风宣传片 / xianxia narratives, traditional-style promos |
| 🌃 赛博朋克 / Cyberpunk | `scene/cyberpunk` | 科技产品发布、未来感短片 / tech launches, futuristic shorts |
| 📈 产品营销 / Marketing | `marketing/product` | 产品 3D 旋转、广告宣传片 / 3D product spins, ad clips |
| 🧒 儿童故事 / Kids Story | `story/kids` | 绘本动画、亲子教育 / picture-book animations, family education |
| 🎉 节日祝福 / Greeting | `festival/greeting` | 生日、新年、节日祝福 / birthday, new-year & festival greetings |
| 🏙️ 城市漫游 / City Tour | `scene/city_tour` | 城市 3D 导览、旅游宣传片 / 3D city tours, travel promos |

---

## ✨ 核心特性 / Key Features

| 特性 / Feature | 说明 / Description |
|---|---|
| 🎬 **双输出 / Dual Output** | 一份代码同时输出视频和可玩游戏 / One codebase → video + playable game |
| 📝 **Ex_IDE 手写模式 / Ex_IDE Mode** | 纯 CLI 流水线，配合 Codex/Trae/WorkBuddy 等外部 AI IDE 编码调试，仓库内置 AGENTS.md 供外部 Agent 读取 / Pure-CLI pipeline that pairs with external AI coding IDEs; AGENTS.md included for external agents |
| 🧩 **165+ 代码素材 / Code Assets** | 角色/兵器/场景/特效全部为纯 GDScript，零二进制依赖 / Characters, weapons, scenes and FX as pure GDScript — no binaries |
| 🧠 **多 LLM 支持 / Multi-LLM (16+)** | GLM / DeepSeek / Qwen / Claude / GPT / Ollama 等，统一 OpenAI 兼容接口，支持本地模型零成本 / GLM / DeepSeek / Qwen / Claude / GPT / Ollama… via a unified OpenAI-compatible interface; local models run at zero cost |
| 🎭 **8 场景模板 / 8 Templates** | 教育 / 数据可视化 / 营销 / 故事 / 仙侠 / 赛博 / 节日 / 城市 / education, data-viz, marketing, story, xianxia, cyberpunk, festival, city |
| 🔧 **自动修复闭环 / Auto-Repair** | LLM 代码执行失败自动回传错误并修复，**≤ 3 轮**收敛 / execution errors are fed back to the LLM and auto-fixed, converging in **≤ 3 rounds** |
| 💰 **成本追踪 / Cost Tracking** | 自动记录每次 LLM / TTS 调用的 token 消耗与成本（CNY / USD）/ token usage and cost of every LLM / TTS call tracked automatically (CNY / USD) |
| 🎙️ **TTS 多引擎 / Multi-TTS** | Edge TTS / CosyVoice / Sherpa-ONNX / ChatTTS / Fish Speech 等引擎，自动配音 + 字幕 / Edge TTS / CosyVoice / Sherpa-ONNX / ChatTTS / Fish Speech… with automatic dubbing + subtitles |
| 🎵 **BGM 库 / BGM Library** | SoundHelix / Kevin MacLeod 等 CC0 音乐素材 / CC0 tracks from SoundHelix, Kevin MacLeod and more |
| 🌐 **中英双语 / i18n** | CLI / 前端 UI / 代码注释全面双语支持 / bilingual CLI, frontend UI and code comments |
| 🖥️ **跨平台桌面应用 / Cross-Platform Desktop** | Electron 打包 Windows / macOS / Linux / Electron builds for Windows / macOS / Linux |

---

## 🧩 素材使用建议 / Asset Usage Advice

> **中文**：**强烈建议优先使用内置代码素材模式创作**。本项目的 165+ 视觉素材（角色/兵器/场景/特效）全部是纯 GDScript 代码，随仓库原创分发，**无任何第三方版权风险**。
> ⚠️ **请注意**：目前内置素材**仅用于演示**，主题集中在**三国与西游记**相关内容（人物、兵器、兵种、特效等）。制作其他题材（如科幻、现代、动漫等）时，需要**自行设计并编写新的代码素材**——可参考 [docs/CODE_ASSETS.md](docs/CODE_ASSETS.md) 的素材 API 与 `assets/code_assets/_src/char_base.gd` 的写法，也可以直接指挥 LLM / 外部 AI IDE 帮你编写。
> 网上的第三方 3D 模型、贴图、音乐大多有版权限制（禁止商用 / 要求署名 / 禁止再分发），直接用于发布视频存在下架与法律风险。如确需使用第三方素材，请务必阅读 [docs/THIRD_PARTY_ASSETS.md](docs/THIRD_PARTY_ASSETS.md)（第三方素材使用指南：许可证速查表、署名登记流程、发布前自检清单）。
>
> **English**: **The built-in code-asset mode is strongly recommended.** All 165+ visual assets (characters / weapons / scenes / FX) are pure GDScript code originally written for this repo — **zero third-party copyright risk**.
> ⚠️ **Please note**: the built-in assets are **demo-oriented** and themed around the **Three Kingdoms and Journey to the West** (characters, weapons, soldiers, FX, etc.). For other genres (sci-fi, modern, anime, …) you need to **design and code new assets yourself** — see the asset API in [docs/CODE_ASSETS.md](docs/CODE_ASSETS.md) and the patterns in `assets/code_assets/_src/char_base.gd`, or simply direct the LLM / an external AI IDE to write them for you.
> Most third-party 3D models, textures and music found online carry restrictions (no commercial use / attribution required / no redistribution), and using them in published videos risks takedowns and legal trouble. If you must use third-party assets, read [docs/THIRD_PARTY_ASSETS.md](docs/THIRD_PARTY_ASSETS.md) (license cheat sheet, attribution workflow, pre-publish checklist).

---

## 📚 文档 / Documentation

### 用户文档 / User Docs

| 文档 / Doc | 链接 / Link | 说明 / Description |
|---|---|---|
| 📖 系统操作手册（中）/ Operations Manual (ZH) | [OPERATIONS_MANUAL_ZH.md](OPERATIONS_MANUAL_ZH.md) | 完整操作指南：UI / CLI / Ex_IDE 三种方式 / Full operations manual: UI / CLI / Ex_IDE |
| 📖 系统操作手册（英）/ Operations Manual (EN) | [OPERATIONS_MANUAL_EN.md](OPERATIONS_MANUAL_EN.md) | Full operations manual (English) / 完整操作手册（英文版） |
| 📝 Ex_IDE 模式指南 / Ex_IDE Guide | [docs/EX_IDE_GUIDE.md](docs/EX_IDE_GUIDE.md) | 手写流水线：故事 → 代码 → 成片，含实拍调优经验 / hand-written pipeline: story → code → video, with real-world tuning tips |
| 🧩 代码素材库 / Code Assets | [docs/CODE_ASSETS.md](docs/CODE_ASSETS.md) | 165+ 角色/兵器/场景/特效素材 API / APIs of the 165+ character / weapon / scene / FX assets |
| ⚠️ 第三方素材使用指南 / Third-party Assets | [docs/THIRD_PARTY_ASSETS.md](docs/THIRD_PARTY_ASSETS.md) | 许可证速查、署名登记、发布前自检 / License compliance for third-party assets |
| ⌨️ CLI 参考 / CLI Reference | [docs/CLI_REFERENCE.md](docs/CLI_REFERENCE.md) | 全部 `g2v` 命令（含 `ex-ide` 命令组）详解 / every `g2v` command incl. the `ex-ide` group |
| 🛠️ 故障排查 / Troubleshooting | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | 常见问题与解决方案 / common problems and fixes |
| 🔄 更新日志 / Changelog | [CHANGELOG.md](CHANGELOG.md) | 版本历史 / release history |

### 开发者与社区文档 / Developer & Community Docs

| 文档 / Doc | 链接 / Link | 说明 / Description |
|---|---|---|
| 🤖 AI Agent 指南 / AI Agent Guide | [AGENTS.md](AGENTS.md) | 面向外部 AI IDE Agent（Codex/Trae/Cursor 等）的项目指南 / project guide for external AI-IDE agents (Codex / Trae / Cursor…) |
| 🤝 贡献指南 / Contributing | [CONTRIBUTING.md](CONTRIBUTING.md) | 如何参与开发 / how to contribute |
| 📜 行为准则 / Code of Conduct | [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) | 社区行为规范 / community code of conduct |
| 🔒 安全策略 / Security Policy | [SECURITY.md](SECURITY.md) | 安全报告与沙箱机制 / security reporting & sandboxing |
| ©️ 素材署名 / Attributions | [ATTRIBUTIONS.md](ATTRIBUTIONS.md) | 内置素材许可证与署名 / licenses & attributions for built-in assets |
| 🚢 开源发布指南 / Open-source Release Guide | [docs/OPEN_SOURCE_GUIDE.md](docs/OPEN_SOURCE_GUIDE.md) | 面向维护者的发布流程 / maintainer-facing release workflow |
| 📦 便携整合包 / Portable Bundle | [docs/PORTABLE_BUNDLE.md](docs/PORTABLE_BUNDLE.md) | 免安装便携包构建指南 / how to build the no-install portable bundle |
| ⚖️ 许可证 / License | [LICENSE](LICENSE) | PolyForm Noncommercial 1.0.0（双许可说明 + 全文）/ dual-licensing notice + full text |
| 📚 引用 / Citation | [CITATION.cff](CITATION.cff) | 学术引用元数据 / academic citation metadata |

---

## 🗺️ 路线图 / Roadmap

### 🔥 P0 — 核心能力 / Core Capabilities（当前 / Current）
- [x] LLM 生成 Godot 代码并执行 / LLM generates & runs Godot code
- [x] 视频双输出（MP4 / WebM）+ 可玩游戏导出（.pck）/ dual video output (MP4 / WebM) + playable game export (.pck)
- [x] 16+ LLM Provider 接入（含本地模型零成本）/ 16+ LLM providers (incl. zero-cost local models)
- [x] 8 场景模板 + 自动修复闭环（≤ 3 轮）+ 成本追踪 / 8 templates + auto-repair loop (≤ 3 rounds) + cost tracking
- [x] Ex_IDE 手写模式（CLI 流水线，配合外部 AI IDE）/ Ex_IDE hand-written mode (CLI pipeline, pairs with external AI IDEs)
- [x] 165+ 纯代码素材库（三国 / 西游主题）/ 165+ pure-code assets (Three-Kingdoms / Journey-West themes)

### ⚡ P1 — 体验增强 / Experience Enhancement
- [ ] Docker 容器化部署 / Docker containerized deployment
- [ ] 模板市场（社区贡献模板）/ template marketplace (community-contributed)
- [ ] 实时预览（边生成边看）/ live preview while generating
- [ ] 多语言 TTS 语音合成增强 / enhanced multi-language TTS
- [ ] 工作流编排（多场景串联）/ workflow orchestration (chaining scenes)

### 🌟 P2 — 生态扩展 / Ecosystem
- [ ] Web 云端版本（无需本地 Godot）/ web/cloud edition (no local Godot needed)
- [ ] 插件系统（支持第三方资产 / TTS / LLM）/ plugin system (third-party assets / TTS / LLM)
- [ ] 更多引擎支持（Bevy / Flax / Unreal）/ more engines (Bevy / Flax / Unreal)
- [ ] AI Agent 自主创作（端到端无人工）/ autonomous AI-agent creation (end-to-end, no human)

---

## 🤝 贡献 / Contributing

> 🎉 **欢迎贡献！** 请阅读 [CONTRIBUTING.md](CONTRIBUTING.md) 了解如何参与。给外部 AI Agent 的工作指南见 [AGENTS.md](AGENTS.md)。
>
> 🎉 **Contributions are welcome!** Please read [CONTRIBUTING.md](CONTRIBUTING.md) to get started. A guide for external AI agents lives in [AGENTS.md](AGENTS.md).

| 类型 / Type | 说明 / Description |
|---|---|
| 💻 **代码 / Code** | 修复 Bug、实现新特性、优化性能 / fix bugs, implement features, optimize performance |
| 🎨 **模板与素材 / Templates & Assets** | 贡献新的场景模板或代码素材（角色/兵器/场景/特效）/ contribute scene templates or code assets (characters / weapons / scenes / FX) |
| 🌐 **翻译 / Translation** | 完善多语言 i18n 支持 / improve multi-language i18n support |
| 📚 **文档 / Docs** | 改进文档、编写教程、录制视频 / improve docs, write tutorials, record videos |
| 🐛 **反馈 / Feedback** | 提交 [Issue](https://github.com/carpenterma7/game2video/issues) 报告 Bug 或建议新特性 / open an [Issue](https://github.com/carpenterma7/game2video/issues) to report bugs or suggest features |

---

## 📮 联系作者 / Contact

> **中文**：扫码加作者微信，或邮件联系，欢迎交流选题、反馈问题、洽谈合作。
> **English**: Scan the WeChat QR code to reach the author, or drop an email — feedback, ideas and collaborations are all welcome.

<div align="center">

| WeChat | Email |
|:---:|:---:|
| ![WeChat QR](wechat.png) | 📧 [carpenterma7@163.com](mailto:carpenterma7@163.com) |

</div>

---

## 📄 许可证 / License

> **中文**：本项目采用**双许可模式 / Dual Licensing**：
>
> - ✅ **非商业用途免费**：个人学习、研究、教学、爱好项目、非商业性二次开发与分发，遵循 [PolyForm Noncommercial 1.0.0](LICENSE)。
> - 💼 **商业用途需授权**：任何商业目的的使用（商业产品/服务集成、付费视频批量生产、企业商用部署、闭源商用改造、SaaS 化等）需获得作者的商业授权，联系 [carpenterma7@163.com](mailto:carpenterma7@163.com) 或扫码上方微信二维码。
> - 代码素材（`assets/code_assets/`，165+ 原创素材）随项目同许可；内置 BGM 为 **CC0 / CC-BY**，详见 [ATTRIBUTIONS.md](ATTRIBUTIONS.md)。
>
> **English**: This project uses **dual licensing**:
>
> - ✅ **Free for noncommercial use** — personal study, research, teaching, hobby projects, and noncommercial derivative development and distribution, under the [PolyForm Noncommercial 1.0.0](LICENSE).
> - 💼 **Commercial use requires a license** — any commercial purpose (integration into commercial products/services, paid video mass production, in-company commercial deployment, closed-source commercial modification, SaaS offerings, etc.) needs a separate commercial license from the author: [carpenterma7@163.com](mailto:carpenterma7@163.com) or the WeChat QR code above.
> - The code assets (`assets/code_assets/`, 165+ originals) follow the same license; built-in BGM is **CC0 / CC-BY** — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md).

```
game2video - LLM-powered Godot code generation for video + game dual output
Copyright (C) 2026 carpenterma7

Licensed under the PolyForm Noncommercial License, Version 1.0.0.
Noncommercial use is free; commercial use requires a separate
commercial license from the author (carpenterma7@163.com).
```

---

## ⭐ Star History

<div align="center">

[![Star History](https://api.star-history.com/svg?repos=carpenterma7/game2video&type=Date)](https://star-history.com/#carpenterma7/game2video&Date)

</div>

---

<div align="center">

**如果这个项目对你有帮助，请给个 ⭐ Star！**
**If this project helps you, please give it a ⭐!**

Made with ❤️ by the game2video community

</div>
