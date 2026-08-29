# 变更日志 / Changelog

> 本项目遵循 [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) 与 [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html)。
>
> This project adheres to [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).

分类说明 / Category key:

- **Added** 新增功能 / for new features
- **Changed** 对现有功能的变更 / for changes in existing functionality
- **Deprecated** 即将移除的功能 / for soon-to-be removed features
- **Removed** 本版本已移除 / for removed features
- **Fixed** Bug 修复 / for any bug fixes
- **Security** 安全相关修复 / in case of vulnerabilities
- **Known Limitations** 已知限制 / known limitations

---

## [Unreleased] - 待发布 / Pending

_本版本尚在开发中。/ Under active development._

### Added

#### 许可证变更 / License Change
- **AGPL-3.0 → PolyForm Noncommercial 1.0.0（双许可）**: 非商业用途（学习/研究/教学/爱好/非商业二次开发与分发）免费；商业用途需获得作者商业授权（carpenterma7@163.com）。LICENSE 含中英双许可说明；README / AGENTS.md / ATTRIBUTIONS.md / CITATION.cff / pyproject.toml / docs 同步更新。/ Switched from AGPL-3.0 to PolyForm Noncommercial 1.0.0 (dual licensing): free for noncommercial use; commercial use requires the author's separate license. All references updated.

#### Ex_IDE 手写模式 / Ex_IDE Hand-written Mode（渲染零 LLM / zero LLM in rendering）
- **纯 CLI 流水线 / Pure-CLI pipeline**: 新增 `g2v ex-ide` 命令组（`init` / `list` / `run`）——编写故事（`Ex_IDE/stories/*.md`）→ 编写代码（`Ex_IDE/handwritten/<故事名>/main.gd + storyboard.json`）→ TTS → 成片（`Ex_IDE/videos/`）。渲染全程不调用 LLM（渲染零 LLM 成本）；驱动代码通常在 Codex / Trae / WorkBuddy 等外部 AI IDE 中编写调试，编码费用取决于所用模型 / New `g2v ex-ide` command group (init/list/run) implementing "story → code → TTS → final video". Rendering makes zero LLM calls; the driver code is typically authored & debugged in external AI coding IDEs (coding cost depends on your model).
- **run 参数 / run options**: `--story` / `--duration` / `-r, --resolution` / `--fps` / `--voice` / `--bgm` / `--bgm-volume` / `--dry-run` / `--force` / `--root`。
- **代码素材库 / Code asset library**: 165+ 个程序化代码素材（角色 / 兵器 / 场景 / 特效），渲染管线自动导出到 Godot 项目 `res://assets/`；源码位于 `assets/code_assets/`，文档见 `docs/CODE_ASSETS.md`。
- **新文档 / New docs**: `docs/EX_IDE_GUIDE.md`（Ex_IDE 模式工作手册）；`docs/CLI_REFERENCE.md` 收录 `ex-ide` 命令组（现 18 个命令组、53 个子命令）；`docs/OPEN_SOURCE_GUIDE.md` 仓库清单同步（新增 `Ex_IDE/`、`ReadMe-preview/`、`wechat.png`，并移除对即将删除的 00~07 号根目录设计文档的引用，保留 08 手册）。
- **文档体系更新 / Docs overhaul**: README 中英双语大改版（系统背景/优势/架构、三种使用方式、11 张截图内嵌、4 个样例视频页内播放、微信/邮箱联系方式、优先使用代码素材的版权提示、"几毛钱≈几美分"成本说明与预览质量说明）；新增 `docs/THIRD_PARTY_ASSETS.md`（第三方素材使用指南：许可证速查表、署名登记、发布前自检）；两份 08 系统操作手册新增第 11 章 Ex_IDE 模式并同步三模式总览（后更名为 `OPERATIONS_MANUAL_ZH/EN.md`）；AGENTS.md / CONTRIBUTING.md / SECURITY.md / TROUBLESHOOTING.md 同步更新；删除 00~07 号早期内部设计文档（商业敏感，不再随仓库分发）。
- **Ex_IDE 成本表述澄清 / Cost wording clarified**: 全部文档统一为"渲染零 LLM 成本；编码由外部 AI IDE 完成，费用取决于所用模型（flash 级约几毛钱人民币 ≈ 几美分，本地模型为 0）" / All docs now state "zero LLM cost in rendering; coding is done in external AI IDEs — cost depends on the model (flash-tier ≈ a few cents; local models free)".

#### 开源运营基础设施 / Open-source Infrastructure (Phase 1)
- **README 大改版 / README overhaul**: 从 95 行扩展至 342 行，新增徽章、与 Sora/Runway 对比表、作品展示墙、架构图、Roadmap、社区板块 / Expanded from 95 to 342 lines with badges, comparison tables, gallery, architecture diagram, roadmap.
- **开源文件矩阵 / Open-source file matrix**: CONTRIBUTING.md / CODE_OF_CONDUCT.md / SECURITY.md / CHANGELOG.md / CODEOWNERS / AGENTS.md / CITATION.cff / TROUBLESHOOTING.md（8 个必备文件）/ 8 essential community files.
- **CI/CD 流水线 / CI/CD pipelines**: `.github/workflows/ci.yml`（lint+test+build，矩阵 OS × Python）/ `.github/workflows/release.yml`（PyPI Trusted Publishing + GH Release）/ `.github/workflows/docker.yml`（GHCR 多架构镜像）/ `.github/workflows/code-review.yml`（Conventional Commits + AI Review）/ `.github/dependabot.yml`.
- **Dev Container 支持 / Dev Container support**: `.devcontainer/devcontainer.json` + README，一键拉起 Python 3.12 + Node.js 20 + FFmpeg 环境（Codespaces 兼容）/ One-click dev env with Python 3.12 + Node 20 + FFmpeg.
- **Issue/PR 模板 / Issue/PR templates**: bug_report.yml / feature_request.yml / config.yml / PULL_REQUEST_TEMPLATE.md，结构化收集 bug 与 feature 信息.
- **Dockerfile**（`.github/Dockerfile`）: 服务端镜像，基于 python:3.12-slim + ffmpeg.

#### 前端 UX 升级 / Frontend UX Upgrade (Phase 2)
- **全局快捷键体系 / Global shortcuts**:
  - `⌘/Ctrl + K`：命令面板（搜索项目/模板/动作）/ Command palette (VSCode/Linear style).
  - `⌘/Ctrl + Enter`：触发生成 / Trigger generation.
  - `⌘/Ctrl + S`：保存项目 / Save project.
  - `⌘/Ctrl + B`：切换侧边栏 / Toggle sidebar.
  - `⌘/Ctrl + /`：快捷键帮助弹窗 / Shortcuts help.
  - `1-7`：快速切换导航 / Quick nav switch.
- **命令面板 / Command Palette**: Cmd+K 唤起，模糊搜索 4 类命令（动作/导航/项目/模板），键盘上下选择 + Enter 执行 / Fuzzy search across Actions/Navigation/Projects/Templates with keyboard nav.
- **作品 Gallery 首页 / Gallery Home**: 替代原 Studio 空状态。包含品牌 Hero 区（渐变背景 + 统计指标）+ 灵感模板区（8 个模板卡片）+ 最近作品瀑布流 + 快速入口 / Replaces empty state with Hero + Templates + Recent Works masonry.
- **节点化工作流编辑器 / Node-based Workflow Editor**: 轻量级节点编辑器（无第三方依赖），可视化展示完整渲染管线（10 个节点：StoryInput → PromptBuilder → LLM → Repair → Godot → TTS → BGM → Subtitle → VideoOut/GameOut）。支持节点拖拽、画布平移、滚轮缩放、状态动画 / Visualizes full pipeline with drag, pan, zoom, status animation.

#### 核心功能补齐 / Core Features (Phase 2)
- **字幕安全区预览 / Subtitle Safe Zone Preview**: VideoPreview 组件叠加抖音/B 站/YouTube/视频号 的安全区辅助线，帮助判断字幕是否会被平台 UI 遮挡 / Overlays Douyin/Bilibili/YouTube/WeChat safe zones on video preview.
- **批量生成 + 多版本择优 / Batch Generation**: 后端 `CreateRenderRequest` 新增 `batch_count` 字段（1-5），同 prompt 生成多个变体（含轻微创意方向差异），返回 `render_ids` 列表 / Backend supports 1-5 variants per prompt with slight creative direction variations.
- **资产源一键下载 / One-click Asset Source Download**: Materials 页新增两张卡片（素材库 + BGM 库），按分类/风格一键下载 CC0/CC-BY 素材 / Materials page adds two cards for category-based CC0/CC-BY downloads.
- **`GET /api/resources/asset-sources` 接口**: 返回全部可下载素材源清单（含 BGM）/ Returns full downloadable asset + BGM source catalog.

### Changed

- **Sider 可收起 / Collapsible Sidebar**: 侧边栏现支持折叠（`⌘/Ctrl+B` 或顶部按钮），扩大内容区可用空间 / Sidebar now collapsible via shortcut or top-bar toggle.
- **导航菜单数字键提示 / Nav Menu Number Hints**: 每个导航项右侧显示 1-7 数字键提示 / Each nav item shows 1-7 shortcut hint on the right.
- **Logo 增加 emoji**: 侧边栏 logo 现包含 🎮 emoji 视觉标记 / Sidebar logo now includes 🎮 emoji.
- **Voice 页新增语音克隆面板 / Voice page adds Voice Cloning panel**: 在 TTS 配置下方展示语音克隆管理面板（上传参考音频/查看/删除）/ Shows voice cloning management panel below TTS config.
- **CreationsPanel 渲染完成后展示分发中心 / CreationsPanel shows Distribution Center after render**: 视频生成完成后自动显示剪映导出 + 平台发布入口 / Shows JianYing export + platform publish options after render completes.

### Added (新增 - 整合包 + 分发 + 语音克隆)

#### 整合包分发 / Portable Bundle Distribution
- **一键启动脚本 / One-Click Launcher Scripts**:
  - `start_macos.command`（Finder 双击入口）/ Finder double-click entry
  - `scripts/start_macos.sh`（macOS/Linux 实际启动逻辑）/ Actual startup logic
  - `scripts/start_windows.bat`（Windows 双击启动）/ Windows double-click entry
  - 自动检测 Python/依赖/Godot/FFmpeg，缺失时自动下载安装 / Auto-detects & installs Python/deps/Godot/FFmpeg
  - 支持内嵌 .venv 与 Electron 桌面应用启动 / Supports embedded venv & Electron app launch
- **整合包构建脚本 / Portable Bundle Build Script**: `scripts/build_portable.sh`，自动打包源码+venv+运行时为 zip / Auto-packages source+venv+runtimes as zip
- **整合包文档 / Portable Bundle Docs**: `docs/PORTABLE_BUNDLE.md`，面向用户和维护者的完整指南 / Complete guide for users and maintainers

#### 剪映草稿导出 / JianYing Draft Export
- **核心服务 / Core Service**: `core_engine/services/jianying_exporter.py`，生成剪映/CapCut 兼容的 `draft_content.json` + `draft_meta_info.json`
- **支持轨道 / Supported Tracks**: 视频轨道（主视频）+ 音频轨道（TTS 配音）+ 字幕轨道（按场景的旁白文本片段）/ Video + Audio (TTS) + Text (per-scene narration)
- **自动转码 / Auto Transcode**: 参考音频自动转 wav（FFmpeg），路径自动相对化 / Auto-converts reference audio to wav, relative paths
- **API 接口**: `POST /api/distribution/jianying/export`

#### 短视频平台发布 / Short-Video Platform Publishing
- **核心服务 / Core Service**: `core_engine/services/platform_publisher.py`，支持 6 大平台 / Supports 6 platforms:
  - 🎵 抖音 (Douyin)
  - 📺 B 站 (Bilibili) — 支持 API 上传
  - ▶️ YouTube Shorts — 支持 API 上传
  - 🎶 TikTok
  - 💚 视频号 (WeChat Channels)
  - 📕 小红书 (Xiaohongshu/RED)
- **引导式发布 / Guided Publishing**: 自动打开平台发布页 + 预填标题/描述/标签 + 复制到剪贴板（不支持预填的平台）/ Auto-opens publish page + prefills title/desc/tags + clipboard fallback
- **平台规格检查 / Compliance Check**: 时长/文件大小/分辨率合规性检查，不合规时给出明确问题清单 / Duration/size/resolution compliance check with clear issue list
- **API 接口**: `GET /api/distribution/platforms` / `POST /api/distribution/publish` / `POST /api/distribution/check-compliance`

#### 语音克隆 / Voice Cloning
- **核心服务 / Core Service**: `core_engine/services/voice_clone.py`，基于 CosyVoice 2 零样本克隆 / Based on CosyVoice 2 zero-shot cloning
- **后端检测 / Backend Detection**: 自动检测 CosyVoice 2 / XTTS / 设备（cuda/cpu/mps）/ Auto-detects CosyVoice 2 / XTTS / device
- **参考音频管理 / Reference Audio Management**: 上传/列表/删除，自动转 wav + 时长校验（3-60s）/ Upload/list/delete with auto-wav conversion + duration validation
- **克隆音色持久化 / Voice Persistence**: `runtimes/tts_models/custom_voices/voices.json` 清单管理 / Manifest-based voice management
- **API 接口**: `GET /api/voice-clone/status` / `GET|POST /api/voice-clone/voices` / `DELETE /api/voice-clone/voices/{id}` / `POST /api/voice-clone/synthesize`
- **前端组件 / Frontend Component**: `VoiceClonePanel.tsx`，集成在 Voice 页，拖拽上传 + 音色列表管理 / Integrated in Voice page with drag-upload + voice list

### Fixed

- _暂无 / None yet._

### CLI 大幅扩展 / CLI Major Expansion

#### SDK 扩展 / SDK Expansion
- **BaseClient 新增 30+ 方法 / 30+ new methods**：覆盖渲染管理、项目管理、TTS、BGM、Skill、资源下载、分发、语音克隆、LLM 配置、模板等全部后端能力
- **GenerateRequest 新增 9 字段 / 9 new fields**：`story` / `dimension` / `batch_count` / `llm_roles` / `skill_config` / `asset_config` / `fill_values` / `use_generated_code` / `render_options`
- **ClientSync 同步包装全部新方法 / Sync wrappers for all new methods**

#### CLI 新增 6 个命令组 / 6 New Command Groups
- **`g2v tts`**：TTS 引擎与语音管理（`engines` / `voices` / `preview`）
- **`g2v bgm`**：BGM 库管理（`list` / `info` / `import` / `delete`）
- **`g2v skill`**：Skill 管理（`list` / `info` / `delete`）
- **`g2v install`**：资源下载（`runtime` / `assets` / `bgm` / `sources`）
- **`g2v distribution`**：视频分发（`jianying` / `platforms` / `publish`）
- **`g2v voice-clone`**：语音克隆（`status` / `list` / `upload` / `delete`）

#### CLI 落地 5 个 TODO 占位 / 5 TODO Placeholders Resolved
- **`g2v project show`**：查看项目详情
- **`g2v project delete`**：删除项目
- **`g2v project export`**：导出项目（代码 + 故事线 + 资产清单）
- **`g2v render list`**：列出渲染任务（含过滤）
- **`g2v render download`**：下载渲染结果

#### CLI 新增 3 个命令 / 3 New Commands
- **`g2v project create`**：创建项目（支持 story / dimension）
- **`g2v render events`**：独立 SSE 进度订阅
- **`g2v render result`**：查看渲染结果详情（token / 成本 / content_graph）

#### generate 命令扩展 / generate Extensions
- 新增 7 个高级参数：`--story` / `--dimension` / `--batch-count` / `--llm-roles` / `--skill-config` / `--asset-config` / `--render-options`
- `--batch-count > 1` 时生成多变体择优

#### CLI 覆盖率提升 / CLI Coverage Improvement
- **从 25%（13/53）提升到 92%（49/53）**
- **17 个命令组、54 个子命令**
- **完整 CLI 文档**：`docs/CLI_REFERENCE.md`（含全部命令的参数、示例、退出码、环境变量）

---

## [0.1.0] - 2026-07-07

首发 MVP / Initial MVP release.

### Added

- **双输出 / Dual Output**: 一份 Godot 代码同时输出视频与可玩游戏 / One Godot codebase outputs both video and playable game.
- **8 场景模板 / 8 scene templates**: 教育、数据可视化、营销、故事等 / Education, data visualization, marketing, narrative, etc.
- **16+ LLM Provider**: GLM / DeepSeek / Claude / OpenAI 兼容协议 / Ollama 等 / GLM / DeepSeek / Claude / OpenAI-compatible / Ollama, etc.
- **7 TTS 引擎 / 7 TTS engines**: Edge-TTS / Sherpa-ONNX / CosyVoice / 云端引擎等 / Edge-TTS / Sherpa-ONNX / CosyVoice / cloud engines, etc.
- **自动修复闭环 / Auto-repair loop**: LLM 生成的 GDScript 失败时自动回传错误并重试，最多 3 轮 / GDScript failures are fed back to the LLM for repair, up to 3 rounds.
- **成本追踪 / Cost tracking**: 自动记录每次 LLM/TTS 调用的 token 用量与成本 / Automatically tracks token usage and cost for every LLM/TTS call.
- **中英双语 i18n / Bilingual i18n**: CLI、前端、提示词全面双语 / CLI, frontend, prompts are bilingual.
- **Electron 桌面应用 / Electron desktop app**: macOS / Windows / Linux 三端打包 / packaged for macOS / Windows / Linux.
- **Python SDK + CLI**: Typer CLI（`g2v`）与 async SDK，支持嵌入式与服务式两种模式 / Typer CLI (`g2v`) and async SDK with embedded and service modes.
- **CC0 资产下载器 / CC0 asset downloader**: 自动下载 Poly Haven / Quaternius / Kenney 等 CC0/CC-BY 资产 / Auto-downloads CC0/CC-BY assets from Poly Haven / Quaternius / Kenney.

### Known Limitations

- 仅支持 Godot 4.4+ / Requires Godot 4.4+.
- 仅支持 macOS / Windows / Linux 桌面端 / Desktop only (macOS / Windows / Linux).
- 写实真人 / 自然场景视频非擅长领域（建议使用扩散模型专用工具）。
  Photorealistic human / natural-scene video is not a strength (consider diffusion-model tools).
- 部分外部素材源（如 Quaternius 的 Google Drive）可能因网络策略下载受限。
  Some external asset sources (e.g., Quaternius on Google Drive) may be blocked by network policy.

---

[Unreleased]: https://github.com/carpenterma7/game2video/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/carpenterma7/game2video/releases/tag/v0.1.0
