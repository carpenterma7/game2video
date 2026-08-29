# game2video CLI 参考 / CLI Reference

> 完整的命令行工具文档，覆盖全部 18 个命令组、53 个子命令（含 Ex_IDE 手写模式）。

## 目录 / Table of Contents

- [快速开始 / Quick Start](#快速开始--quick-start)
- [全局选项 / Global Options](#全局选项--global-options)
- [命令组索引 / Command Index](#命令组索引--command-index)
- [核心命令 / Core Commands](#核心命令--core-commands)
  - [g2v generate](#g2v-generate)
  - [g2v batch](#g2v-batch)
  - [g2v ex-ide](#g2v-ex-ide)
- [项目管理 / Project Management](#项目管理--project-management)
  - [g2v project](#g2v-project)
- [渲染任务 / Render Tasks](#渲染任务--render-tasks)
  - [g2v render](#g2v-render)
- [配置 / Configuration](#配置--configuration)
  - [g2v config](#g2v-config)
  - [g2v llm](#g2v-llm)
- [资源管理 / Resource Management](#资源管理--resource-management)
  - [g2v asset](#g2v-asset)
  - [g2v template](#g2v-template)
  - [g2v tts](#g2v-tts)
  - [g2v bgm](#g2v-bgm)
  - [g2v skill](#g2v-skill)
- [资源下载 / Resource Download](#资源下载--resource-download)
  - [g2v install](#g2v-install)
- [分发 / Distribution](#分发--distribution)
  - [g2v distribution](#g2v-distribution)
  - [g2v voice-clone](#g2v-voice-clone)
- [工具 / Utilities](#工具--utilities)
  - [g2v serve](#g2v-serve)
  - [g2v doctor](#g2v-doctor)
  - [g2v version](#g2v-version)
- [输出格式 / Output Format](#输出格式--output-format)
- [嵌入式 vs 远程模式 / Embedded vs Remote Mode](#嵌入式-vs-远程模式--embedded-vs-remote-mode)

---

## 快速开始 / Quick Start

```bash
# 安装 / Install
pip install game2video

# 初始化配置（首次使用）/ Initialize config (first run)
g2v config init

# 生成第一个视频 / Generate your first video
g2v generate "太阳系行星运行科普视频" -t education/solar_system

# 查看生成状态 / Check status
g2v render list

# 下载结果 / Download result
g2v render download <render_id> -o ./video.mp4
```

> 提示 / Tip: 渲染不想调用 LLM？可用 **Ex_IDE 手写模式**（`g2v ex-ide init` → 编写故事与代码 → `g2v ex-ide run`），渲染流水线零 LLM 成本；代码通常在 Codex / Trae / WorkBuddy 等外部 AI IDE 中编写调试（编码费用取决于所用模型，仓库根目录的 AGENTS.md 可供其 Agent 直接读取），详见 [EX_IDE_GUIDE.md](EX_IDE_GUIDE.md)。
> Tip: the **Ex_IDE hand-written mode** (`g2v ex-ide init` → write story & code → `g2v ex-ide run`) makes no LLM calls during rendering; the code is typically authored and debugged in external AI coding IDEs (Codex / Trae / WorkBuddy — coding cost depends on your model; AGENTS.md at the repo root is ready for their agents). See [EX_IDE_GUIDE.md](EX_IDE_GUIDE.md).

---

## 全局选项 / Global Options

所有命令都支持以下全局选项（可放在子命令前或后）：

| 选项 | 环境变量 | 说明 |
|---|---|---|
| `--config PATH` | `G2V_CONFIG` | 配置文件路径 / Config file path |
| `--remote URL` | `G2V_REMOTE` | 远程服务 URL（切换为远程模式）/ Remote server URL |
| `--api-key KEY` | `G2V_API_KEY` | 远程服务认证密钥 / Remote auth key |
| `-v / -vv` | - | 详细日志 / Verbose logging |
| `-q` | - | 静默模式（仅输出结果）/ Quiet mode |
| `--no-color` | `G2V_NO_COLOR` | 禁用彩色输出 / Disable colored output |
| `--format text\|json` | `G2V_FORMAT` | 输出格式（json 供脚本解析）/ Output format |
| `-L zh\|en` | `G2V_LANG` | 输出语言 / Output language |

**示例 / Examples**:

```bash
# JSON 输出（供 jq 解析）/ JSON output for jq
g2v --format json project list | jq '.[0].id'

# 远程模式 / Remote mode
g2v --remote http://server:7878 --api-key secret generate "prompt"

# 英文输出 / English output
g2v -L en render list
```

---

## 命令组索引 / Command Index

| 命令组 | 子命令数 | 说明 |
|---|---|---|
| [`generate`](#g2v-generate) | 1 | ★ 核心生成命令 / Core generation |
| [`batch`](#g2v-batch) | 1 | ★ 批量生成 / Batch generation |
| [`ex-ide`](#g2v-ex-ide) | 3 | ★ Ex_IDE 手写模式（渲染零 LLM）/ Hand-written mode (zero LLM in rendering) |
| [`project`](#g2v-project) | 5 | 项目管理 / Project management |
| [`render`](#g2v-render) | 6 | 渲染任务管理 / Render task management |
| [`config`](#g2v-config) | 5 | 配置管理 / Configuration |
| [`llm`](#g2v-llm) | 3 | LLM Provider 管理 / LLM provider |
| [`asset`](#g2v-asset) | 3 | 资产库 / Asset library |
| [`template`](#g2v-template) | 3 | 场景模板 / Scene templates |
| [`tts`](#g2v-tts) | 3 | TTS 引擎与语音 / TTS engine & voices |
| [`bgm`](#g2v-bgm) | 4 | BGM 库管理 / BGM library |
| [`skill`](#g2v-skill) | 3 | Skill 管理 / Skill management |
| [`install`](#g2v-install) | 3 | 资源下载 / Resource download |
| [`distribution`](#g2v-distribution) | 3 | 视频分发 / Video distribution |
| [`voice-clone`](#g2v-voice-clone) | 4 | 语音克隆 / Voice cloning |
| [`serve`](#g2v-serve) | 1 | 启动 HTTP 服务 / Start HTTP server |
| [`doctor`](#g2v-doctor) | 1 | 环境诊断 / Environment diagnosis |
| [`version`](#g2v-version) | 1 | 版本信息 / Version info |

**总计 18 个命令组、53 个子命令。**

---

## 核心命令 / Core Commands

### g2v generate

★ 生成视频/游戏（核心命令）/ Generate video/game.

```bash
g2v generate "<prompt>" [OPTIONS]
```

**基础参数 / Basic Options**:

| 参数 | 说明 |
|---|---|
| `prompt` (位置参数) | 需求描述 / Requirement description |
| `-p, --prompt TEXT` | 需求描述（与位置参数二选一）/ Alternative prompt |
| `--stdin` | 从标准输入读取 / Read from stdin |
| `-t, --template ID` | 场景模板 ID / Template ID |
| `-o, --output DIR` | 输出目录（默认 `./outputs/`）/ Output dir |
| `--modes VIDEO,GAME` | 输出模式（默认 `video,game`）/ Output modes |
| `--video-only` | 仅视频 / Video only |
| `--game-only` | 仅游戏 / Game only |
| `-r, --resolution 720p\|1080p\|4k` | 分辨率（默认 1080p）/ Resolution |
| `--fps N` | 帧率（默认 30）/ Frame rate |
| `--duration SEC` | 目标时长秒 / Target duration |
| `--name TEXT` | 项目名称 / Project name |

**高级参数 / Advanced Options**（新增）:

| 参数 | 说明 |
|---|---|
| `--story TEXT` | 故事线（覆盖 LLM 自动生成）/ Storyline override |
| `--dimension 2d\|3d` | 维度（默认 3d）/ Dimension |
| `--batch-count 1-5` | 批量生成版本数（多变体择优）/ Batch variant count |
| `--llm-roles JSON` | LLM 角色映射，如 `'{"engine_code":"glm"}'` / LLM role mapping |
| `--skill-config JSON` | 技能配置 / Skill config |
| `--asset-config JSON` | 资产生成配置 / Asset gen config |
| `--render-options JSON` | 渲染选项（TTS/字幕/BGM/CRF）/ Render options |

**执行控制 / Execution Control**:

| 参数 | 说明 |
|---|---|
| `--async, --no-wait` | 异步模式，立即返回 job_id / Async mode |
| `--stream` | 实时输出进度到 stderr / Stream progress |
| `--dry-run` | 只生成代码不渲染 / Code only, no render |
| `-y, --yes` | 跳过确认 / Skip confirmation |

**示例 / Examples**:

```bash
# 基础生成 / Basic
g2v generate "太阳系" -t education/solar_system

# 仅视频 + 4K / Video only + 4K
g2v generate "销售数据可视化" --video-only -r 4k

# 批量 3 版本 / Batch 3 variants
g2v generate "赛博朋克城市" --batch-count 3

# 自定义 LLM 角色 + 渲染选项 / Custom LLM roles + render options
g2v generate "古风仙侠" \
    --llm-roles '{"story_prompt":"deepseek","engine_code":"claude"}' \
    --render-options '{"tts":{"engine":"edge_tts","voice":"zh-CN-XiaoxiaoNeural"},"subtitle":{"font_size":28}}'

# 异步模式 + 流式进度 / Async + stream
g2v generate "产品营销视频" --async
g2v render events <render_id>

# 从文件读取 / Read from file
cat prompt.txt | g2v generate --stdin
```

### g2v batch

★ 批量生成（多 prompt）/ Batch generation.

```bash
g2v batch -i prompts.txt [OPTIONS]
```

| 参数 | 说明 |
|---|---|
| `-i, --input FILE` | 输入文件（每行一个 prompt）/ Input file |
| `-o, --output DIR` | 输出目录 / Output dir |
| `-c, --concurrency N` | 并发数（默认 1）/ Concurrency |
| `-t, --template ID` | 模板（应用于全部）/ Template for all |
| `--retries N` | 失败重试次数 / Retry count |
| `--continue` | 从上次中断处继续 / Resume mode |

**输入文件格式 / Input file format**:

```
# 每行一个 prompt（# 开头为注释）
太阳系行星运行
Q3 销售数据可视化
# 这是注释
古风仙侠御剑飞行
```

**示例 / Examples**:

```bash
g2v batch -i prompts.txt -o ./outputs/ -c 2
g2v batch -i prompts.txt --retries 3 --continue
```

### g2v ex-ide

★ Ex_IDE 手写模式：编写故事 → 编写代码 → TTS → 成品视频的纯 CLI 流水线，**渲染全程零 LLM 调用**；代码通常在 Codex / Trae / WorkBuddy 等外部 AI IDE 中编写与调试（编码费用取决于所用模型，仓库根目录 AGENTS.md 可供其 Agent 直接读取）；完整工作手册见 [EX_IDE_GUIDE.md](EX_IDE_GUIDE.md)。
Ex_IDE hand-written mode: a pure-CLI "story → code → TTS → video" pipeline that makes **zero LLM calls during rendering**, designed to pair with external AI coding IDEs (Codex / Trae / WorkBuddy) where the code is authored and debugged (coding cost depends on the model you use; AGENTS.md at the repo root guides those agents); see [EX_IDE_GUIDE.md](EX_IDE_GUIDE.md) for the full workbook.

```bash
g2v ex-ide <subcommand> [OPTIONS]
```

| 子命令 | 说明 | 示例 |
|---|---|---|
| `init` | 初始化目录与专属配置（仅 render/tts，无 LLM）/ Init dirs & dedicated config | `g2v ex-ide init` |
| `list` | 查看故事/手写代码/视频状态 / Status overview | `g2v ex-ide list` |
| `run` | ★ 渲染故事（无 LLM）/ Render stories (no LLM) | `g2v ex-ide run --story 01_xxx` |

**目录结构 / Directory Layout**:

```
Ex_IDE/
├── stories/                # 故事线（*.md，手写投放）/ storylines
├── handwritten/<故事名>/   # ★ 手写代码：main.gd + storyboard.json（可选 main.tscn）
├── projects/               # Godot 代码项目（自动生成，含 165+ 代码素材）
├── tts/                    # TTS 音频与字幕中间产物
├── videos/                 # 最终成品 .mp4
├── build/                  # 管线工作区 / pipeline workspace
└── ex_ide_config.json      # 专属配置（仅 render/tts，无 LLM）
```

**ex-ide run 参数 / Options**:

| 参数 | 默认 | 说明 |
|---|---|---|
| `--story NAME` | 全部 / all | 只处理指定故事（文件名去扩展名）/ One story (filename stem) |
| `--duration SEC` | 150 | 目标视频时长秒 / Target duration (s) |
| `-r, --resolution 720p\|1080p\|4k` | 1080p | 分辨率 / Resolution |
| `--fps N` | 30 | 帧率 / Frame rate |
| `--voice VOICE` | zh-CN-YunjianNeural | Edge-TTS 语音（默认男·浑厚）/ TTS voice |
| `--bgm PATH` | 自动 / auto | BGM 文件路径 / BGM file path |
| `--bgm-volume F` | 0.18 | BGM 音量 0.0-1.0 / BGM volume |
| `--dry-run` | - | 只生成代码不渲染 / Code only, no render |
| `--force` | - | 已有成品也重新生成 / Regenerate existing |
| `--root PATH` | ./Ex_IDE | Ex_IDE 根目录 / Ex_IDE root dir |

**示例 / Examples**:

```bash
# 初始化 / Init
g2v ex-ide init

# 1. 手写故事线 stories/<故事名>.md
# 2. 手写代码 handwritten/<故事名>/main.gd + storyboard.json
#    Hand-write the story .md and the main.gd + storyboard.json

# 渲染单个故事（不加 --story 处理全部）/ Render one story (all if omitted)
g2v ex-ide run --story 01_张飞美人图之谜

# 只生成 Godot 代码不渲染 / Code only
g2v ex-ide run --story 01_xxx --dry-run

# 强制重渲 / Force re-render
g2v ex-ide run --story 01_xxx --force

# 状态总览 / Status overview
g2v ex-ide list
```

**注意 / Notes**:

- 故事名 = `stories/*.md` 文件名去扩展名；`handwritten/<故事名>/` 目录名必须与之完全一致，否则该故事被跳过 / Story name = filename stem; the `handwritten/<story>/` dir must match exactly or the story is skipped.
- 旁白唯一来源是 `storyboard.json` 的 `narration` 字段（TTS 与字幕都从这里取）/ Narration comes solely from `storyboard.json`'s `narration` fields (used by both TTS and subtitles).
- 渲染管线会把 165+ 个代码素材自动导出到项目 `res://assets/`，素材清单见 [CODE_ASSETS.md](CODE_ASSETS.md) / The pipeline auto-exports 165+ code assets to `res://assets/`; see [CODE_ASSETS.md](CODE_ASSETS.md).

---

## 项目管理 / Project Management

### g2v project

```bash
g2v project <subcommand> [OPTIONS]
```

| 子命令 | 说明 | 示例 |
|---|---|---|
| `list` | 列出项目 / List projects | `g2v project list --limit 50` |
| `show <id>` | 查看详情 / Show details | `g2v project show abc123` |
| `create` | 创建项目 / Create project | `g2v project create --name "太阳系" --prompt "..."` |
| `delete <id>` | 删除项目 / Delete project | `g2v project delete abc123 -y` |
| `export <id>` | 导出项目（代码+资产清单）/ Export | `g2v project export abc123 -o ./proj/` |

**project create 参数**:

```bash
g2v project create \
    --name "项目名称" \
    --prompt "需求描述" \
    --template education/solar_system \
    --story "开篇：... 场景1：..." \
    --dimension 3d
```

**project export 输出**:

```
./proj/
├── prompt.txt              # 用户需求
├── story.md                # 故事线
├── generated_code.json     # LLM 生成的代码
└── code/                   # 拆出的 GDScript 文件
    ├── main.gd
    └── ...
```

---

## 渲染任务 / Render Tasks

### g2v render

```bash
g2v render <subcommand> [OPTIONS]
```

| 子命令 | 说明 | 示例 |
|---|---|---|
| `status <id>` | 查询状态 / Query status | `g2v render status abc123` |
| `list` | 列出任务 / List renders | `g2v render list --status done` |
| `cancel <id>` | 取消任务 / Cancel render | `g2v render cancel abc123` |
| `download <id>` | 下载结果 / Download result | `g2v render download abc123 -o ./video.mp4` |
| `events <id>` | 订阅 SSE 进度 / Subscribe SSE | `g2v render events abc123` |
| `result <id>` | 查看结果详情 / View result | `g2v render result abc123` |

**render list 参数**:

```bash
g2v render list \
    --project-id <pid>      # 按项目过滤 / Filter by project
    --status done|failed|running  # 按状态过滤 / Filter by status
    --limit 50              # 最多数量 / Max count
```

**render download 参数**:

```bash
g2v render download <render_id> \
    --type video|game       # 下载类型 / Download type
    -o ./output.mp4         # 输出路径 / Output path
```

**render events（独立 SSE 订阅）/ Subscribe to SSE**:

```bash
# 在一个终端提交任务 / Submit in one terminal
g2v generate "..." --async

# 在另一个终端订阅进度 / Subscribe in another terminal
g2v render events <render_id>

# JSON 格式输出（供脚本处理）/ JSON output
g2v render events <render_id> --format json
```

**render result 输出**:

```
渲染结果 / Render Result: abc123
  视频 / Video:        /outputs/abc123/video.mp4
  游戏 / Game:         /outputs/abc123/game/
  成本 / Cost:         ¥0.2847
  Token Input:         12500
  Token Output:        3200
  Content Graph:       8 个场景 / 8 scenes
```

---

## 配置 / Configuration

### g2v config

```bash
g2v config <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `init` | 初始化配置文件 / Initialize config |
| `set KEY VALUE` | 设置配置项 / Set config value |
| `get KEY` | 获取配置项 / Get config value |
| `list` | 列出全部配置 / List all config |
| `path` | 显示配置文件路径 / Show config path |

**示例**:

```bash
g2v config init
g2v config set llm.provider glm
g2v config set llm.providers.glm.api_key "your-key"
g2v config get llm.provider
g2v config list
```

### g2v llm

```bash
g2v llm <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `list` | 列出已配置的 Provider / List configured providers |
| `test [PROVIDER]` | 测试 Provider 连通性 / Test provider |
| `use PROVIDER` | 切换激活 Provider / Switch active provider |

**示例**:

```bash
g2v llm list
g2v llm test glm
g2v llm use deepseek
```

---

## 资源管理 / Resource Management

### g2v asset

```bash
g2v asset <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `search QUERY` | 搜索资产 / Search assets |
| `list` | 列出资产 / List assets |
| `info <id>` | 资产详情 / Asset details |

**示例**:

```bash
g2v asset search "tree"
g2v asset list --type model
g2v asset info ambientcg_tex_concrete033
```

### g2v template

```bash
g2v template <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `list` | 列出模板 / List templates |
| `show <id>` | 模板详情 / Template details |
| `validate DIR` | 验证自定义模板 / Validate custom template |

**示例**:

```bash
g2v template list
g2v template list --category education
g2v template show education/solar_system
```

### g2v tts

TTS 引擎与语音管理 / TTS engine & voice management.

```bash
g2v tts <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `engines` | 列出 TTS 引擎 / List TTS engines |
| `voices <engine>` | 列出某引擎的语音 / List voices of engine |
| `preview <text>` | TTS 预览 / TTS preview |

**示例**:

```bash
# 列出所有 TTS 引擎 / List all TTS engines
g2v tts engines

# 列出 Edge-TTS 的中文语音 / List Edge-TTS Chinese voices
g2v tts voices edge_tts --lang zh

# 预览 / Preview
g2v tts preview "你好，世界" --engine edge_tts --voice zh-CN-XiaoxiaoNeural
```

### g2v bgm

BGM 库管理 / BGM library management.

```bash
g2v bgm <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `list` | 列出 BGM / List BGM tracks |
| `info <id>` | BGM 详情 / BGM details |
| `import <file>` | 导入自定义 BGM / Import custom BGM |
| `delete <id>` | 删除 BGM / Delete BGM |

**示例**:

```bash
g2v bgm list --category cinematic
g2v bgm list --source custom

g2v bgm import /path/to/music.mp3 --name "片头曲" --category vlog
g2v bgm delete bgm_custom_xxx -y
```

### g2v skill

Skill 管理 / Skill management.

```bash
g2v skill <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `list` | 列出 Skills / List skills |
| `info <name>` | Skill 详情 / Skill details |
| `delete <name>` | 删除自定义 Skill / Delete custom skill |

**示例**:

```bash
g2v skill list
g2v skill list --category camera
g2v skill info create_scene
```

---

## 资源下载 / Resource Download

### g2v install

下载运行时与 BGM 库 / Download runtimes & BGM.

> 提示 / Tip: 视觉素材已全部代码化（`assets/code_assets/`，165+ 个随源码分发），无需下载二进制素材库 / Visual assets are pure code now (`assets/code_assets/`, 165+ shipped with source); no binary asset downloads needed.

```bash
g2v install <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `runtime` | 下载 Godot + FFmpeg / Download Godot + FFmpeg |
| `bgm` | 下载 BGM 库 / Download BGM library |
| `sources` | 列出可下载的源 / List downloadable sources |

**install runtime**:

```bash
# 下载全部运行时 / Download all runtimes
g2v install runtime

# 仅下载 Godot / Download Godot only
g2v install runtime --target godot

# 强制重新下载 / Force re-download
g2v install runtime --force
```

**install bgm**:

```bash
# 下载全部 BGM / Download all BGM
g2v install bgm

# 仅国风古风 / Chinese traditional only
g2v install bgm --category chinese

# 仅 SoundHelix / SoundHelix only
g2v install bgm --source soundhelix
```

**install sources（查看可下载清单）/ List sources**:

```bash
g2v install sources
```

---

## 分发 / Distribution

### g2v distribution

视频分发（剪映导出 + 平台发布）/ Video distribution.

```bash
g2v distribution <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `jianying <render_id>` | 导出剪映草稿 / Export JianYing draft |
| `platforms` | 列出发布平台 / List platforms |
| `publish` | 构建发布 URL / Build publish URL |

**剪映导出 / JianYing export**:

```bash
g2v distribution jianying <render_id> \
    --title "我的视频" \
    -o ./jianying_draft/
```

产出 `draft_content.json` + `draft_meta_info.json`，可在剪映/CapCut 中打开继续编辑。

**平台发布 / Platform publish**:

```bash
# 列出支持的平台 / List platforms
g2v distribution platforms

# 构建发布 URL（会自动打开浏览器）/ Build publish URL
g2v distribution publish \
    --platform bilibili \
    --render <render_id> \
    --title "AI 生成的太阳系" \
    --description "用 game2video 生成" \
    --tags "AI,Godot,科普"
```

**支持的平台 / Supported platforms**:

| 平台 | ID | API 上传 |
|---|---|---|
| 🎵 抖音 | `douyin` | ❌ 引导式 |
| 📺 B 站 | `bilibili` | ✅ |
| ▶️ YouTube Shorts | `youtube` | ✅ |
| 🎶 TikTok | `tiktok` | ❌ 引导式 |
| 💚 视频号 | `wechat` | ❌ 引导式 |
| 📕 小红书 | `xiaohongshu` | ❌ 引导式 |

### g2v voice-clone

语音克隆（CosyVoice 零样本）/ Voice cloning.

```bash
g2v voice-clone <subcommand> [OPTIONS]
```

| 子命令 | 说明 |
|---|---|
| `status` | 查看后端状态 / Backend status |
| `list` | 列出克隆音色 / List cloned voices |
| `upload <file>` | 上传参考音频 / Upload reference audio |
| `delete <id>` | 删除克隆音色 / Delete cloned voice |

**示例**:

```bash
# 检查后端是否就绪 / Check backend
g2v voice-clone status

# 上传参考音频（5-30s）/ Upload reference
g2v voice-clone upload /path/to/voice.wav \
    --name "我的音色" \
    --description "男声，低沉"

# 列出已克隆的音色 / List cloned voices
g2v voice-clone list

# 删除 / Delete
g2v voice-clone delete clone_xxx -y
```

**参考音频要求 / Requirements**:

- 时长：5-30 秒（建议 10-20 秒）/ Duration: 5-30s
- 单一说话人，清晰无背景噪声 / Single speaker, clean
- 格式：WAV / MP3 / FLAC / OGG / M4A
- 大小：≤ 20MB

---

## 工具 / Utilities

### g2v serve

启动 game2video HTTP 服务 / Start HTTP server.

```bash
g2v serve [OPTIONS]
```

| 参数 | 说明 |
|---|---|
| `--host HOST` | 监听地址（默认 127.0.0.1）/ Host |
| `--port PORT` | 监听端口（默认 7878）/ Port |
| `--reload` | 开发模式（自动重载）/ Dev mode |

**示例**:

```bash
g2v serve
g2v serve --host 0.0.0.0 --port 8080
```

### g2v doctor

环境诊断 / Environment diagnosis.

```bash
g2v doctor
```

检查项 / Checks:
- Python 版本 / Python version
- Godot 引擎 / Godot engine
- FFmpeg
- LLM Provider 配置 / LLM provider config
- TTS 引擎 / TTS engine
- 素材库 / Asset library
- 数据库 / Database

### g2v version

显示版本信息 / Show version info.

```bash
g2v version
```

---

## 输出格式 / Output Format

### Text 模式（默认）/ Text Mode (default)

人类可读，用 rich 美化表格与颜色 / Human-readable with rich.

```bash
g2v project list
```

```
┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
┃ Projects                                                                ┃
┡━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┩
│ abc123  太阳系          education/solar_system  active    2026-07-20    │
│ def456  销售数据        dataviz/sales          generated 2026-07-19    │
└────────────────────────────────────────────────────────────────────────┘
```

### JSON 模式 / JSON Mode

程序可解析，stdout 纯 JSON / Machine-parseable pure JSON.

```bash
g2v --format json project list
```

```json
[
  {"id": "abc123", "name": "太阳系", "template_id": "education/solar_system", ...},
  {"id": "def456", "name": "销售数据", ...}
]
```

**配合 jq 使用 / With jq**:

```bash
# 提取所有项目 ID / Extract all project IDs
g2v --format json project list | jq '.[].id'

# 查找已完成的渲染 / Find completed renders
g2v --format json render list --status done | jq '.[] | {id, cost_cny}'
```

---

## 嵌入式 vs 远程模式 / Embedded vs Remote Mode

### 嵌入式模式（默认）/ Embedded Mode (default)

同进程直接调用核心引擎，无 HTTP 开销 / Direct in-process call, no HTTP overhead.

```bash
# 默认就是嵌入式 / Default is embedded
g2v generate "..."
```

适合：本地开发、批处理、单机使用 / For: local dev, batch, single-machine.

### 远程模式 / Remote Mode

通过 HTTP 调用远程 game2video 服务 / Call remote game2video service via HTTP.

```bash
# 指定远程服务 URL / Specify remote URL
g2v --remote http://server:7878 generate "..."

# 带认证 / With auth
g2v --remote http://server:7878 --api-key secret generate "..."

# 或用环境变量 / Or via env vars
export G2V_REMOTE=http://server:7878
export G2V_API_KEY=secret
g2v generate "..."
```

适合：CI/CD、远程服务器、多用户共享 / For: CI/CD, remote servers, multi-user.

---

## 退出码 / Exit Codes

| 退出码 | 含义 |
|---|---|
| 0 | 成功 / Success |
| 1 | 通用错误 / General error |
| 2 | 配置错误 / Config error |
| 3 | 网络错误 / Network error |
| 130 | 用户中断（Ctrl+C）/ Interrupted |

---

## 环境变量 / Environment Variables

| 变量 | 说明 |
|---|---|
| `G2V_CONFIG` | 配置文件路径 / Config file path |
| `G2V_REMOTE` | 远程服务 URL / Remote server URL |
| `G2V_API_KEY` | 远程认证密钥 / Remote auth key |
| `G2V_NO_COLOR` | 禁用彩色输出 / Disable color |
| `G2V_FORMAT` | 输出格式 / Output format |
| `G2V_LANG` | 输出语言 / Output language |

---

## 完整示例 / Complete Examples

### 场景 1：从零开始生成 / From Scratch

```bash
# 1. 初始化 / Initialize
g2v config init
g2v config set llm.providers.glm.api_key "your-key"

# 2. 下载运行时 / Download runtime
g2v install runtime

# 3. 下载 BGM（可选；视觉素材已代码化随源码自带）
#    Download BGM (optional; visual assets are code and ship with source)
g2v install bgm

# 4. 生成 / Generate
g2v generate "太阳系行星运行" -t education/solar_system

# 5. 查看结果 / View result
g2v render list
g2v render result <render_id>
```

### 场景 2：批量生产 / Batch Production

```bash
# 准备 prompts.txt / Prepare prompts
cat > prompts.txt <<EOF
太阳系科普
DNA 结构动画
城市交通模拟
EOF

# 批量生成（2 并发）/ Batch generate
g2v batch -i prompts.txt -o ./outputs/ -c 2

# 查看全部结果 / View all results
g2v --format json render list --status done | jq '.[] | {id, video_path, cost_cny}'
```

### 场景 3：远程服务器 / Remote Server

```bash
# 在服务器上启动 / Start on server
g2v serve --host 0.0.0.0 --port 7878

# 在客户端调用 / Call from client
g2v --remote http://server:7878 generate "..." --async
g2v --remote http://server:7878 render events <render_id>
g2v --remote http://server:7878 render download <render_id> -o ./video.mp4
```

### 场景 4：分发到平台 / Distribute

```bash
# 生成 / Generate
g2v generate "产品营销视频" --video-only

# 导出剪映草稿（精修）/ Export JianYing draft
g2v distribution jianying <render_id> -o ./draft/

# 或直接发布到 B 站 / Or publish to Bilibili
g2v distribution publish \
    --platform bilibili \
    --render <render_id> \
    --title "AI 生成的产品视频" \
    --tags "AI,产品,营销"
```

### 场景 5：Ex_IDE 手写流水线（渲染零 LLM）/ Ex_IDE Hand-written Pipeline (zero LLM in rendering)

```bash
# 1. 初始化 / Init
g2v ex-ide init

# 2. 手写故事与代码（可配合 Codex / Trae 等外部 AI 编程 IDE 迭代）
#    Hand-write story & code (pair with external AI coding IDEs)
#    Ex_IDE/stories/01_demo.md
#    Ex_IDE/handwritten/01_demo/main.gd + storyboard.json

# 3. 渲染出片 / Render
g2v ex-ide run --story 01_demo

# 4. 查看状态与成品 / Status & output
g2v ex-ide list
# 成品 / Output: Ex_IDE/videos/01_demo.mp4
```

---

*本文档与 game2video v0.1.0+ 同步。如有疑问请运行 `g2v <command> --help` 查看最新帮助。*
