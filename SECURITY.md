# 安全策略 / Security Policy

> 本文档说明 game2video 的安全模型、受支持版本以及漏洞报告流程。
>
> This document describes game2video's security model, supported versions, and vulnerability reporting process.

## 受支持的版本 / Supported Versions

game2video 处于早期阶段，仅对最新发布版本提供安全修复。
game2video is in an early stage; security fixes are only provided for the latest release.

| 版本 / Version | 支持状态 / Supported |
| --- | --- |
| 0.1.x | ✅ 最新 / latest |
| < 0.1.0 | ❌ 不支持 / unsupported |

## 报告漏洞 / Reporting a Vulnerancy

**请不要在公开的 GitHub Issue 中披露安全漏洞。**
**Do NOT disclose security vulnerabilities in public GitHub Issues.**

请通过以下方式私密报告 / Please report privately via:

- 邮箱 / Email: [carpenterma7@163.com](mailto:carpenterma7@163.com)

报告时请尽量包含 / When reporting, please include:

1. 受影响的版本与平台 / Affected version and platform
2. 复现步骤（最小化示例最佳）/ Reproduction steps (minimal PoC preferred)
3. 影响范围与潜在攻击场景 / Impact scope and potential attack scenarios
4. 建议的修复方案（如有）/ Suggested fix (if any)

我们会在收到报告后 **48 小时内** 确认收到，并在 **7 天内** 发布修复或在必要时发布缓解建议。修复发布后，我们会在致谢中列出报告者（除非你希望匿名）。
We will **acknowledge receipt within 48 hours** and aim to ship a fix or mitigation **within 7 days**. Reporters will be credited in release notes unless anonymity is requested.

## 已知安全设计 / Known Security Design

### 1. LLM 生成代码的本地沙箱执行 / Local sandboxing of LLM-generated code

- 由 LLM 生成的 Godot（GDScript）代码由本地的 `core_engine/services/godot_runner.py` 在受限环境中执行。
- LLM-generated Godot (GDScript) code is executed in a constrained environment by the local `godot_runner.py`.
- 渲染任务带**硬性超时**与最大重试次数（自动修复闭环，默认最多 3 轮）。
- Render jobs enforce **hard timeouts** and a max retry count (auto-repair loop, default ≤ 3 rounds).
- 默认不会写入到项目目录之外 / By default, the runner does not write outside the project directory.

### 2. 可选的 API 认证中间件 / Optional API auth middleware

- FastAPI 提供可选的 API Key 中间件（`core_engine/api/middleware.py`），默认在内嵌场景下关闭，部署到公网时必须启用。
- FastAPI exposes an optional API Key middleware (`core_engine/api/middleware.py`); disabled by default for embedded use, must be enabled when exposing to the public network.

### 3. 外部素材仅来自许可清晰的来源 / Assets only from clearly licensed sources

- 内置视觉素材全部为**纯 GDScript 代码**（`assets/code_assets/`，165+ 个），原创编写随仓库分发，无第三方版权风险；**建议优先使用代码素材模式**。
  Built-in visual assets are all **pure GDScript code** (`assets/code_assets/`, 165+) — originally written and distributed with the repo, zero third-party copyright risk; **the code-asset mode is strongly recommended**.
- 可下载的外部素材仅来自 CC0 / CC-BY / CC-BY-SA 来源，清单见 `assets/asset_sources.json` 与 `ATTRIBUTIONS.md`。
  Downloadable external assets come from CC0 / CC-BY / CC-BY-SA sources only, listed in `assets/asset_sources.json` and `ATTRIBUTIONS.md`.
- 用户自行引入第三方素材的合规流程（许可证速查、署名登记、发布前自检）见 `docs/THIRD_PARTY_ASSETS.md`。
  The compliance workflow for user-supplied third-party assets (license cheat sheet, attribution registry, pre-publish checklist) is documented in `docs/THIRD_PARTY_ASSETS.md`.
- 素材下载器会校验清单中的哈希（如已提供）/ The downloader validates hashes when provided in the manifest.

### 4. 第三方凭证 / Third-party credentials

- LLM / TTS 的 API Key 仅存储于本地配置（`config.json` 或环境变量），不会上传到任何服务器。
- LLM / TTS API keys are stored only in the local config (`config.json` or env vars) and never uploaded.

## 漏洞披露范围 / Scope

欢迎报告以下类别的问题 / We welcome reports for the following categories:

| 类别 / Category | 说明 / Description |
| --- | --- |
| **LLM 代码注入 / Code injection** | LLM 输出的 GDScript 导致文件越权读写、命令执行 |
| **路径遍历 / Path traversal** | 项目、模板或素材路径可逃逸到工作目录之外 |
| **未授权 API 访问 / Unauthorized API access** | 未启用认证中间件时绕过保护，或认证实现缺陷 |
| **SSRF / 供应链** | 资产下载器、LLM Provider、TTS 引擎发起的非预期网络请求 |
| **拒绝服务 / DoS** | 提示词或素材导致 CPU/内存/磁盘耗尽，绕过硬性超时 |
| **凭证泄漏 / Credential leak** | API Key 或本地数据库在日志、错误信息中泄漏 |

不在范围内 / Out of scope:

- 已在 `KNOWN_LIMITATIONS`（见 [CHANGELOG.md](CHANGELOG.md)）中记录的能力限制。
- Capabilities already documented as Known Limitations in [CHANGELOG.md](CHANGELOG.md).
- 已启用但未配置的中间件默认值（请参考文档配置）。
- Defaults of opt-in middleware that has not been configured (see docs).

## 安全相关配置建议 / Hardening Recommendations

部署到不可信网络时 / When deploying to an untrusted network:

1. 启用 API 认证中间件并使用强随机 API Key / Enable the API auth middleware with a strong random key.
2. 限制 Godot 渲染并发数与单任务超时 / Cap Godot render concurrency and per-task timeout.
3. 在容器或专用账户下运行后端，限制文件系统访问 / Run the backend in a container/dedicated user with restricted filesystem access.
4. 定期审查 `assets/asset_sources.json` 与下载 URL / Periodically review `assets/asset_sources.json` and download URLs.
