# AGENTS.md

> 给在本仓库工作的外部 AI Agent（Claude Code / Cursor / Copilot / Codex 等）的指南。
> 本文件与 [CONTRIBUTING.md](CONTRIBUTING.md) 保持一致；如果出现冲突，以 CONTRIBUTING 为准。
>
> A guide for external AI Agents (Claude Code / Cursor / Copilot / Codex) working in this repository.
> This file is kept in sync with [CONTRIBUTING.md](CONTRIBUTING.md); if conflicts arise, CONTRIBUTING prevails.

## 项目概述 / Overview

game2video 用 **LLM 生成 Godot 代码**驱动游戏引擎，**同一份代码零边际成本输出视频 + 游戏 + 互动叙事**。
具体来说：LLM 接收用户的自然语言提示词 → 生成 GDScript → 由本地的 Godot 4.4.1 渲染（Movie Maker 离屏录制）→ FFmpeg 后处理 → 输出 `.mp4` 与可运行的 Godot 项目。

game2video uses **LLM-generated Godot code** to drive the game engine and **outputs video + game + interactive narrative from one codebase at zero marginal cost**.
Pipeline: LLM takes a natural-language prompt → generates GDScript → rendered by local Godot 4.4.1 (Movie Maker offscreen) → FFmpeg post-processing → outputs `.mp4` and a runnable Godot project.

GitHub: https://github.com/carpenterma7/game2video · License: PolyForm Noncommercial 1.0.0（非商业免费，商用需作者授权 / free for noncommercial use, commercial use requires the author's license）

### 三种使用方式 / Three Ways to Use

- **桌面 UI / Desktop UI**：Electron + React 图形界面创作（`g2v serve` 或 `./dev.sh`）。/ GUI workflow.
- **CLI**：`g2v` 命令行，适合自动化与批处理。见 `docs/CLI_REFERENCE.md`。/ For automation.
- **Ex_IDE 手写模式 / Ex_IDE hand-written mode**：纯 CLI 流水线（编写故事 → 编写 `main.gd` → `g2v ex-ide run` 出片），渲染全程零 LLM 调用；代码通常在 Codex / Trae / WorkBuddy 等外部 AI 编程 IDE 中编写调试（编码费用取决于所用模型）。见 `docs/EX_IDE_GUIDE.md`。/ Pure-CLI pipeline (zero LLM calls during rendering); the driver code is typically authored & debugged in external AI coding IDEs.

## 技术栈 / Tech Stack

| 层 / Layer | 技术 / Technology |
| --- | --- |
| 后端 / Backend | Python 3.11+ (3.13 recommended), FastAPI, SQLite, Typer |
| LLM | OpenAI-compatible / Anthropic / LiteLLM 多 Provider（GLM / DeepSeek / Claude / Ollama …） |
| TTS | Edge-TTS / Sherpa-ONNX / CosyVoice / 云端引擎 |
| 游戏引擎 / Game engine | Godot 4.4.1+（GDScript 2.0 / Movie Maker） |
| 视频处理 / Video | FFmpeg |
| 前端 / Frontend | Electron + React 18 + TypeScript + Ant Design 5 |
| 包管理 / Packaging | `pyproject.toml` (PEP 621) + npm |

## 关键目录结构 / Key Directories

```
core_engine/                     # FastAPI 后端 + 业务核心
├── api/                          # HTTP 路由（generation / llm_tasks / renders / skills / tts / assets ...）
├── core/                         # config / paths / i18n
├── db/                           # SQLite repositories
├── prompts/                      # system.md / dual_output.md / godot_api_ref.md
├── schemas/                      # Pydantic 数据模型
└── services/
    ├── llm/                      # LLM Provider 抽象（provider.py / manager.py / catalog.py）
    ├── tts/                      # TTS 引擎抽象（engine.py / manager.py）
    ├── generation/               # 图像 / 3D 资产生成
    ├── godot_runner.py           # ★ 调用 Godot 渲染（沙箱 + 超时）
    ├── repair_loop.py            # ★ 自动修复闭环（最多 3 轮）
    ├── download_runner.py        # 资产下载
    ├── template_manager.py       # 模板加载
    ├── skill_registry.py         # Skill 注册
    └── ...

game2video/                       # Python SDK + CLI（Typer）
frontend/                         # Electron + React + TS + AntD
├── electron/                     # main.ts / preload.ts / ipc-handlers.ts / python-manager.ts
└── src/                          # React 渲染进程（pages / components / locales）
scripts/                          # download_runtimes.py / download_bgm.py / build.py / build_portable.sh
assets/                           # 代码素材（assets/code_assets/，纯 GDScript）+ BGM 清单
godot-templates/                  # 场景模板根目录
Ex_IDE/                           # ★ Ex_IDE 手写模式（stories / handwritten / videos；build / projects / tts 为产物）
build/                            # PyInstaller / electron-builder 配置
```

## 代码规范 / Code Style

### Python

- Linter: **ruff**，`target-version = "py311"`，`line-length = 100`
- Type checker: **mypy**（`--strict` 推荐用于新增公共 API）
- Formatter: `ruff format`
- 新增公共 API 必须有类型注解 + docstring（中英双语优先）。

### TypeScript / React

- ESLint + Prettier，配置见 `frontend/package.json`
- 公共组件需要 Prop 类型，禁止 `any`（必要时加 `// eslint-disable-next-line` 并写明原因）。

### 提交规范 / Commits

采用 [Conventional Commits](https://www.conventionalcommits.org/)：`feat | fix | docs | refactor | perf | test | chore | ci`。
示例：`feat(llm): add DeepSeek-V3 provider`。

## 扩展点 / Extension Points

| 扩展点 / Extension | 抽象基类 / Interface | 注册表 / Registry | 说明 / Note |
| --- | --- | --- | --- |
| LLM Provider | `core_engine/services/llm/provider.py` | `catalog.py` | 优先复用 LiteLLM 适配 |
| TTS 引擎 | `core_engine/services/tts/engine.py` | `manager.py` | 同步实现 `synthesize` 接口 |
| 场景模板 | `godot-templates/<category>/<name>/` | `template_manager.py` | 包含 `project.godot` 与元数据 |
| Skill | `core_engine/skills/<name>.json` | `skill_registry.py` | JSON Schema 见现有示例 |
| 资产源 | `assets/asset_sources.json` | `download_runner.py` | 仅 CC0/CC-BY/CC-BY-SA；必须在 `ATTRIBUTIONS.md` 登记 |

扩展任何点都请补上对应的单元测试（`tests/`）。

## 测试与构建命令 / Test & Build Commands

```bash
# 后端测试 / Backend tests
pytest

# 类型检查 / Type checks
mypy core_engine game2video
cd frontend && npx tsc --noEmit

# 构建 / Build
npm run build --prefix frontend          # 前端生产构建
python scripts/build.py                  # 打包桌面应用（按需）

# Lint
ruff check .
ruff format --check .
npm run lint --prefix frontend
```

## 常见陷阱 / Common Pitfalls

> 改动下列子系统前请仔细阅读 / Read carefully before touching these subsystems.

1. **GDScript 版本是 Godot 4.4**，不是 3.x。`@onready` / `await` / `Signal` / `ResourceLoader.load_threaded_*` 的 API 与 3.x 不同；提示词中的 API 参考见 `core_engine/prompts/godot_api_ref.md`。
   GDScript targets Godot 4.4, not 3.x. `@onready`, `await`, `Signal`, threaded resource loading APIs differ from 3.x; see `core_engine/prompts/godot_api_ref.md`.

2. **Lifespan 管理**：FastAPI 应用在 `core_engine/server.py` 中启动后台任务（资产清单加载、TTS 模型预热、LLM 客户端缓存等）。新增后台任务必须注册到 lifespan，避免进程退出时残留线程。
   Lifespan: background tasks are started in `core_engine/server.py`. Register any new long-running task there to avoid orphaned threads on shutdown.

3. **SSE 队列清理**：`core_engine/api/generation.py` 等通过 Server-Sent Events 向前端推送进度。务必在客户端断开时清理 `asyncio.Queue`，否则会泄漏内存。
   SSE cleanup: progress streams use `asyncio.Queue`; clean up on client disconnect to avoid leaks.

4. **macOS Godot.app 必须整体复制**：从 `.app` 内直接调用二进制会因 dylib 路径失败。`scripts/download_runtimes.py` 会整体下载并保留 bundle 结构；不要把 `Godot.app` 拆散。
   On macOS, copy the entire `Godot.app` bundle; invoking the binary inside breaks dylib resolution. Keep the bundle structure intact.

5. **路径解析**：素材、模板、Godot 可执行文件的路径统一通过 `core_engine/core/paths.py` 解析，不要在业务代码里硬编码相对路径。
   All asset/template/runtime paths must go through `core_engine/core/paths.py`; never hardcode relative paths in business code.

6. **成本追踪一致性**：所有 LLM / TTS 调用都必须通过 `services/llm/manager.py` 与 `services/tts/manager.py` 走，否则不会进入成本统计。
   All LLM/TTS calls must go through the respective managers to be counted in cost tracking.

7. **i18n**：面向用户的字符串必须同时提供 `zh-CN` 与 `en-US` 翻译（CLI 走 `core_engine/locales/`，前端走 `frontend/src/locales/`）。
   User-facing strings must ship both `zh-CN` and `en-US` translations.

## 安全要点 / Security Notes

- LLM 生成的 GDScript 在本地**沙箱**中执行，带硬性超时与重试上限（默认 3 轮）。
- 永远不要把 LLM 输出直接 `eval` / `exec` 到宿主 Python 进程中。
- 永远不要把 API Key 写入代码或日志。
- 详见 [SECURITY.md](SECURITY.md)。

LLM-generated GDScript is sandboxed with hard timeouts and a retry cap (≤ 3). Never `eval`/`exec` LLM output in the host process, never log API keys. See [SECURITY.md](SECURITY.md).
