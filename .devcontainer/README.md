# .devcontainer/README.md - Dev Container 使用说明 / Dev Container Usage
#
# 中文：VSCode Dev Container / GitHub Codespaces 一键开发环境使用说明
# English: VSCode Dev Container / GitHub Codespaces one-click dev environment usage

# 游戏开发容器 / Game Development Container

中文：本目录配置了 VSCode Dev Container / GitHub Codespaces 的一键开发环境。
     无需本地安装 Python、Node.js、FFmpeg，打开仓库即可直接开发。

English: This directory configures a one-click dev environment for VSCode Dev Container
         / GitHub Codespaces. No need to install Python, Node.js, FFmpeg locally—just
         open the repo and start coding.

## 快速开始 / Quick Start

### 方式 1：本地 VSCode Dev Container / Local VSCode Dev Container

前置要求 / Prerequisites:
- [Docker](https://www.docker.com/) 已运行 / running
- [VSCode](https://code.visualstudio.com/) + [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers)

步骤 / Steps:

```bash
# 1. 克隆仓库 / Clone repo
git clone https://github.com/carpenterma7/game2video.git
cd game2video

# 2. 用 VSCode 打开 / Open in VSCode
code .

# 3. Ctrl/Cmd+Shift+P → "Dev Containers: Reopen in Container"
#    首次构建约 5-10 分钟（下载 Python/Node/FFmpeg 镜像）
#    Ctrl/Cmd+Shift+P → "Dev Containers: Reopen in Container"
#    First build takes ~5-10 min (downloads Python/Node/FFmpeg image)
```

### 方式 2：GitHub Codespaces（云端，零本地依赖）/ GitHub Codespaces (cloud, zero local deps)

```bash
# 在 GitHub 仓库页面点击 "Code" → "Codespaces" → "Create codespace on main"
# On GitHub repo page: "Code" → "Codespaces" → "Create codespace on main"
```

## 容器包含 / What's Inside

| 工具 | 版本 | 用途 |
|------|------|------|
| Python | 3.12 | 后端 FastAPI 核心 / Backend core |
| Node.js | 20 (LTS) | 前端构建 / Frontend build |
| FFmpeg | 系统最新 | 视频后处理 / Video post-processing |
| ruff / mypy | latest | Python lint + type check |
| ESLint / Prettier | latest | TypeScript / JavaScript lint |
| pytest | latest | Python 测试 / Python testing |

## 已自动完成 / What's Auto-Installed

容器创建时（`postCreateCommand`）自动执行：

1. ✅ 安装 FFmpeg 系统包 / Install FFmpeg system package
2. ✅ `pip install -e ".[dev]"` 安装 Python 全部依赖（含 dev extras）
3. ✅ `npm install --prefix frontend` 安装前端依赖

## 需要手动完成 / What You Need to Do Manually

### ⚠️ 下载 Godot 运行时 / Download Godot Runtime

中文：Godot 运行时（约 200MB）未在容器中预装，因其体积过大且平台特定。
     请运行以下命令下载：

English: Godot runtime (~200MB) is NOT pre-installed due to size and platform specificity.
         Run the following command to download:

```bash
python scripts/download_runtimes.py
```

### 可选：下载背景音乐 / Optional: Download BGM

中文：视觉素材已全部代码化（`assets/code_assets/`，随仓库内置，无需下载任何二进制素材库）。
     唯一可选下载的第三方文件资产是背景音乐：

English: Visual assets are fully code-based (`assets/code_assets/`, bundled with the repo —
         no binary asset downloads needed). The only optional third-party file assets are BGM:

```bash
# BGM（约 500MB）/ BGM (~500MB)
python scripts/download_bgm.py
```

## 启动开发服务 / Start Dev Services

### 后端 / Backend

```bash
# 启动 FastAPI 核心引擎（监听 7878）
# Start FastAPI core engine (listens on 7878)
g2v serve
```

访问 / Visit: http://localhost:7878/docs (Swagger UI)

### 前端 / Frontend

```bash
# 进入前端目录 / Enter frontend dir
cd frontend

# 启动 Vite 开发服务器（HMR，监听 5173）
# Start Vite dev server (HMR, listens on 5173)
npm run dev
```

访问 / Visit: http://localhost:5173

> **端口转发 / Port Forwarding**: 容器内 7878 和 5173 端口自动转发到宿主机。
> Ports 7878 and 5173 are auto-forwarded to the host.

## VSCode 推荐扩展 / Recommended VSCode Extensions

容器自动安装以下扩展（见 `devcontainer.json` 的 `customizations.vscode.extensions`）：

| 扩展 | 用途 |
|------|------|
| ms-python.python | Python 核心支持 |
| charliermarsh.ruff | Ruff linter + formatter |
| ms-python.mypy-type-checker | mypy 类型检查 |
| ms-python.vscode-pylance | Python 语言服务器 |
| dbaeumer.vscode-eslint | ESLint |
| esbenp.prettier-vscode | Prettier 格式化 |
| redhat.vscode-yaml | YAML 支持（CI 配置） |
| GitHub.copilot + GitHub.copilot-chat | AI 辅助编程 |
| ms-azuretools.vscode-docker | Docker 支持 |
| GitHub.vscode-github-actions | GitHub Actions 支持 |

## 故障排查 / Troubleshooting

### Q: 容器构建失败 / Container build fails

```bash
# 重建容器（无缓存）/ Rebuild container without cache
# Ctrl/Cmd+Shift+P → "Dev Containers: Rebuild Container Without Reusing Layers"
```

### Q: 端口已被占用 / Port already in use

中文：检查本地 7878/5173 端口，或修改 `devcontainer.json` 的 `forwardPorts`。

English: Check local ports 7878/5173, or modify `forwardPorts` in `devcontainer.json`.

### Q: pip install 超时 / pip install timeout

中文：配置国内 PyPI 镜像（如清华源）：

English: Use a faster PyPI mirror (e.g., Tsinghua):

```bash
pip config set global.index-url https://pypi.tuna.tsinghua.edu.cn/simple
```

### Q: Godot 在 Linux 容器中无法启动 / Godot won't start in Linux container

中文：Godot headless 模式需要 X11 或 dummy 显示。在容器中可能需要 `xvfb`：

English: Godot headless mode needs X11 or dummy display. May need `xvfb` in container:

```bash
sudo apt-get install -y xvfb
xvfb-run godot --headless --version
```
