# ============================================================================
# game2video - CI/CD Docker 镜像 / CI/CD Docker Image
# ============================================================================
# 该 Dockerfile 仅用于 GitHub Actions (docker.yml) 构建发布镜像。
# This Dockerfile is used ONLY by GitHub Actions (docker.yml) to build the
# published image on GHCR.
#
# 重要说明 / Important notes:
#   - 仅打包 Python 后端（FastAPI + CLI），EXPOSE 7878 端口
#     Only Python backend (FastAPI + CLI) is packaged; port 7878 exposed.
#   - Godot 运行时不打包（体积过大且平台特定）。
#     Godot runtime is NOT bundled (too large and platform-specific).
#     容器内需挂载或自行下载 Godot。
#     Users must mount or download Godot inside the container.
#   - 前端 Electron 桌面应用不在此镜像中（请参考 frontend/ 构建）。
#     Frontend Electron app is NOT included (see frontend/ for builds).
# ============================================================================

# 基础镜像：Python 3.12 slim / Base image: Python 3.12 slim
FROM python:3.12-slim

# 维护者 / Maintainer
LABEL org.opencontainers.image.title="game2video"
LABEL org.opencontainers.image.description="AI驱动游戏引擎互动内容生成系统 - 服务端镜像"
LABEL org.opencontainers.image.licenses="AGPL-3.0"
LABEL org.opencontainers.image.source="https://github.com/game2video/game2video"

# 安装系统依赖（ffmpeg 为视频处理必需）/ Install system deps (ffmpeg required for video)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ffmpeg \
        ca-certificates \
        curl \
    && rm -rf /var/lib/apt/lists/*

# 设置工作目录 / Set working directory
WORKDIR /app

# 先复制构建元数据，利用 Docker 缓存 / Copy build metadata first (layer caching)
COPY pyproject.toml README.md ./

# 复制源码包 / Copy source packages
COPY core_engine/ ./core_engine/
COPY game2video/ ./game2video/

# 安装 Python 包（仅运行时依赖）/ Install Python package (runtime only)
RUN pip install --no-cache-dir .

# 暴露服务端口 / Expose service port
EXPOSE 7878

# 健康检查 / Healthcheck
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD curl -f http://localhost:7878/ || exit 1

# 默认启动命令：运行 g2v 服务 / Default command: run g2v serve
CMD ["g2v", "serve", "--host", "0.0.0.0", "--port", "7878"]
