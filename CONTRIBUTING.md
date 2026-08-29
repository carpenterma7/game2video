# 贡献指南 / Contributing to game2video

> 感谢你有兴趣为 game2video 做贡献！本文档帮助你快速参与项目。
>
> Thank you for your interest in contributing to game2video! This guide helps you get involved quickly.

英文优先版本请见每节末尾的 *English* 段落。/ English summary at the end of each section.

---

## 目录 / Table of Contents

- [我能贡献什么 / Ways to Contribute](#我能贡献什么--ways-to-contribute)
- [开发环境搭建 / Development Setup](#开发环境搭建--development-setup)
- [代码规范 / Code Style](#代码规范--code-style)
- [提交规范 / Commit Convention](#提交规范--commit-convention)
- [PR 流程 / Pull Request Workflow](#pr-流程--pull-request-workflow)
- [项目结构 / Project Structure](#项目结构--project-structure)
- [扩展点指引 / Extension Points](#扩展点指引--extension-points)
- [报告 Bug / Reporting Bugs](#报告-bug--reporting-bugs)
- [行为准则 / Code of Conduct](#行为准则--code-of-conduct)

---

## 我能贡献什么 / Ways to Contribute

欢迎以下形式的贡献 / We welcome the following types of contributions:

| 类型 / Type | 示例 / Example |
|---|---|
| **代码 / Code** | 修复 Bug、实现新特性、性能优化 |
| **文档 / Docs** | 改进 README、操作手册、API 文档、教程 |
| **场景模板 / Templates** | 新增 `godot-templates/` 下的场景模板 |
| **翻译 / i18n** | 完善 `core_engine/locales/` 和 `frontend/src/locales/` 的翻译 |
| **代码素材 / Code Assets（优先 / preferred）** | 用纯 GDScript 编写新的角色 / 兵器 / 场景 / 特效素材（见 `assets/code_assets/` 与 `docs/CODE_ASSETS.md`），零版权风险 / New pure-GDScript assets (characters / weapons / scenes / FX), zero copyright risk |
| **第三方素材 / Third-party Assets** | 仅接受 CC0 / CC-BY / CC-BY-SA，须在 `ATTRIBUTIONS.md` 登记署名；合规流程见 `docs/THIRD_PARTY_ASSETS.md` / CC0 / CC-BY / CC-BY-SA only, registered in `ATTRIBUTIONS.md` (see `docs/THIRD_PARTY_ASSETS.md`) |
| **Bug 反馈 / Bug Reports** | 通过 GitHub Issues 提交可复现的问题 |
| **LLM Provider / TTS 引擎** | 接入新的 LLM 服务或 TTS 引擎（见扩展点） |

---

## 开发环境搭建 / Development Setup

### 依赖准备 / Prerequisites

- Python 3.11+（推荐 3.13）/ Python 3.11+ (3.13 recommended)
- Node.js 20+ 与 npm / Node.js 20+ and npm
- Git
- Godot 4.4.1+（可选，渲染视频时需要 / optional, required for video rendering）
- FFmpeg（可选，视频后处理 / optional, for video post-processing）

### 步骤 / Steps

```bash
# 1. 克隆仓库 / Clone the repository
git clone https://github.com/carpenterma7/game2video.git
cd game2video

# 2. 创建虚拟环境并安装 Python 依赖（含开发依赖）
#    Create venv and install Python deps (with dev extras)
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -e ".[dev]"

# 3. 下载运行时（Godot / FFmpeg，按需）
#    Download runtimes (Godot / FFmpeg, on demand)
python scripts/download_runtimes.py

# 4. 安装前端依赖 / Install frontend dependencies
npm install --prefix frontend

# 5. 启动后端（默认 http://localhost:8000）
#    Start backend (default http://localhost:8000)
g2v serve

# 6. 启动前端开发服务器（另开终端）
#    Start frontend dev server (in another terminal)
npm run dev --prefix frontend
```

### 健康检查 / Health Check

```bash
g2v doctor
```

`g2v doctor` 会输出 Python/Node/Godot/FFmpeg 版本与配置状态，便于排查环境问题。
`g2v doctor` prints Python/Node/Godot/FFmpeg versions and config status, useful for troubleshooting.

---

## 代码规范 / Code Style

### Python

- **Linter**: [ruff](https://docs.astral.sh/ruff/) — `target-version = "py311"`, `line-length = 100`
- **Type Checker**: [mypy](https://mypy-lang.org/) — `--strict`
- **格式化 / Formatter**: `ruff format`

```bash
# 检查 / Lint
ruff check .

# 自动修复 / Auto-fix
ruff check . --fix

# 格式化 / Format
ruff format .

# 类型检查 / Type check
mypy core_engine game2video
```

### TypeScript / React

- **Linter**: ESLint
- **Formatter**: Prettier
- 配置见 `frontend/package.json` / see `frontend/package.json` for config

```bash
npm run lint --prefix frontend
npm run typecheck --prefix frontend
npm run format --prefix frontend
```

### 通用原则 / General Principles

- 不引入未在 `pyproject.toml` / `package.json` 中声明的新依赖。
- Do not introduce dependencies not declared in `pyproject.toml` / `package.json`.
- 公共 API 必须有类型注解和 docstring（中英双语优先）。
- Public APIs must have type annotations and docstrings (bilingual preferred).
- 提交前运行本地测试 / Run tests before submitting:

```bash
pytest
npm run typecheck --prefix frontend
npm run build --prefix frontend
```

---

## 提交规范 / Commit Convention

采用 [Conventional Commits](https://www.conventionalcommits.org/) / We follow Conventional Commits:

```
<type>(<scope>): <subject>
```

| type | 用途 / Purpose |
|---|---|
| `feat` | 新功能 / New feature |
| `fix` | Bug 修复 / Bug fix |
| `docs` | 文档变更 / Documentation only |
| `refactor` | 重构（无功能变化）/ Refactor (no behavior change) |
| `perf` | 性能优化 / Performance improvement |
| `test` | 测试相关 / Test additions/changes |
| `chore` | 构建/工具/依赖等杂项 / Build, tooling, deps |
| `ci` | CI 配置 / CI changes |

示例 / Examples:

```
feat(llm): add DeepSeek-V3 provider
fix(tts): handle edge-tts network timeout
docs: update CONTRIBUTING.md bilingual section
chore(deps): bump antd to 5.21.x
```

---

## PR 流程 / Pull Request Workflow

1. **Fork** 仓库到你的 GitHub 账号 / Fork the repository.
2. **创建分支** / Create a feature branch:

   ```bash
   git checkout -b feat/my-awesome-feature
   ```

3. **提交** 遵循 Conventional Commits / Commit following the convention above.
4. **推送** 到你的 fork / Push to your fork:

   ```bash
   git push origin feat/my-awesome-feature
   ```

5. **发起 PR** 到 `main` 分支 / Open a Pull Request against `main`.
6. **填写 PR 模板**: 描述动机、改动范围、测试方式、是否破坏向后兼容。
   Fill in the PR template: motivation, scope, how to test, breaking changes.
7. **通过 CI 与代码审查**: 所有 CI 检查必须通过，至少一名 CODEOWNERS 审查者批准。
   All CI checks must pass and at least one CODEOWNERS reviewer must approve.
8. **合并** 由维护者执行 / A maintainer will merge.

---

## 项目结构 / Project Structure

```
game2video/
├── core_engine/          # FastAPI 后端 + 业务核心 / Backend & core services
│   ├── api/              # HTTP 路由 / HTTP routes
│   ├── core/             # 配置、i18n、路径 / Config, i18n, paths
│   ├── db/               # SQLite 数据层 / SQLite data layer
│   ├── prompts/          # LLM 提示词 / LLM prompts
│   ├── schemas/          # Pydantic 数据模型 / Pydantic schemas
│   ├── services/
│   │   ├── llm/          # LLM Provider 抽象 / LLM providers
│   │   ├── tts/          # TTS 引擎抽象 / TTS engines
│   │   ├── generation/   # 图像/3D 资产生成 / Image / 3D generation
│   │   ├── godot_runner.py
│   │   ├── repair_loop.py
│   │   └── ...
│   └── skills/           # 可复用技能 / Reusable skills
├── game2video/           # Python SDK + CLI (Typer) / Python SDK & CLI
├── frontend/             # Electron + React + TS + AntD / Desktop frontend
│   ├── electron/         # 主进程 / preload / Main & preload
│   └── src/              # React 渲染进程 / React renderer
├── scripts/              # 构建/下载脚本 / Build & download scripts
├── assets/               # 代码素材（assets/code_assets/）与清单 / Code assets & manifests
├── godot-templates/      # 场景模板 / Scene templates
├── Ex_IDE/               # Ex_IDE 手写模式（stories / handwritten / videos）/ Hand-written mode
├── build/                # 打包配置 / Packaging config
└── docs/                 # CLI 参考 / 素材库 / Ex_IDE 指南等文档 / CLI ref, assets, Ex_IDE guides
```

面向外部 AI Agent（Codex / Trae / Cursor 等）的项目指南见根目录 [AGENTS.md](AGENTS.md)；系统完整操作手册见 `OPERATIONS_MANUAL_ZH.md` / `OPERATIONS_MANUAL_EN.md`。
For external AI agents (Codex / Trae / Cursor, etc.) see [AGENTS.md](AGENTS.md) at the repo root; full operations manuals: `OPERATIONS_MANUAL_ZH.md` / `OPERATIONS_MANUAL_EN.md`.

---

## 扩展点指引 / Extension Points

game2video 提供多个扩展点。详细步骤见对应文档，这里给出入口：
game2video exposes several extension points. Detailed steps are in the corresponding docs; here are the entry points:

### 1. 新增 LLM Provider / Add a new LLM Provider

- 抽象基类: `core_engine/services/llm/provider.py`
- 现有实现: `openai_provider.py`, `anthropic_provider.py`, `litellm_provider.py`
- 注册表: `core_engine/services/llm/catalog.py`
- 遵循 OpenAI 兼容协议或实现 `LLMProvider` 接口。
- Follow the OpenAI-compatible protocol or implement the `LLMProvider` interface.
- 在 `catalog.py` 注册并补全单元测试。

### 2. 新增 TTS 引擎 / Add a new TTS engine

- 抽象基类: `core_engine/services/tts/engine.py`
- 现有实现: `edge_tts_engine.py`, `sherpa_engine.py`, `cosyvoice_engine.py`, `cloud_engine.py`
- 管理器: `core_engine/services/tts/manager.py`
- 实现合成接口并在 `manager.py` 注册。

### 3. 新增场景模板 / Add a scene template

- 模板目录: `godot-templates/`
- 模板元数据通过 `core_engine/services/template_manager.py` 加载。
- 参考 `education/solar_system` 等已有模板结构。
- Refer to existing templates like `education/solar_system`.

### 4. 新增 Skill / Add a Skill

- 定义文件: `core_engine/skills/*.json`
- 注册: `core_engine/services/skill_registry.py`

### 5. 新增资产源 / Add an asset source

- 资产清单: `assets/manifest.json`、`assets/asset_sources.json`
- 下载器: `scripts/download_assets.py`、`core_engine/services/download_runner.py`
- **必须** 在 `ATTRIBUTIONS.md` 登记许可证与署名（仅接受 CC0 / CC-BY / CC-BY-SA）。
- **MUST** register license & attribution in `ATTRIBUTIONS.md` (only CC0 / CC-BY / CC-BY-SA accepted).

---

## 报告 Bug / Reporting Bugs

通过 [GitHub Issues](https://github.com/carpenterma7/game2video/issues) 提交。提交前请：
Open an issue at [GitHub Issues](https://github.com/carpenterma7/game2video/issues). Before filing:

1. 搜索现有 issue 避免重复 / Search existing issues to avoid duplicates.
2. 运行并附上 `g2v doctor` 的完整输出 / Run and attach the full output of `g2v doctor`.
3. 提供可复现的最小步骤 / Provide minimal reproducible steps.
4. 注明操作系统、Python 版本、Godot 版本 / Note OS, Python version, Godot version.

安全漏洞请勿在公开 Issue 披露，参见 [SECURITY.md](SECURITY.md)。
Do **not** disclose security vulnerabilities in public Issues — see [SECURITY.md](SECURITY.md).

---

## 行为准则 / Code of Conduct

参与本项目即表示你同意遵守 [Code of Conduct](CODE_OF_CONDUCT.md)。请保持友善、尊重、包容。
Participating in this project means you agree to abide by our [Code of Conduct](CODE_OF_CONDUCT.md). Be kind, respectful, and inclusive.
