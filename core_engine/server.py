"""
core_engine.server - FastAPI 应用组装 / FastAPI App Assembly

中文：组装 FastAPI 应用，注册中间件、路由、静态文件托管。
     提供应用启动入口与 lifespan 管理（启动时初始化数据库等）。
English: Assembles FastAPI app, registers middleware, routers, static file mounting.
         Provides app entry point and lifespan management (init DB on startup).

启动 / Startup:
    # 开发模式 / Dev mode
    python -m core_engine.server

    # 或用 uvicorn / Or via uvicorn
    uvicorn core_engine.server:app --host 127.0.0.1 --port 7878 --reload

    # CLI 启动 / Via CLI
    g2v serve --port 7878
"""

import logging
import os
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.responses import Response

from .api import projects, renders, assets, settings, templates, resources, tts, skills, generation, llm_tasks, bgm, distribution, voice_clone
from .api.middleware import I18nMiddleware, error_response
from .services.game_exporter import CoopCoepMiddleware
from .core.paths import get_outputs_dir, ensure_dirs

logger = logging.getLogger(__name__)


# ============================================================================
# 认证中间件 / Auth Middleware
# ============================================================================

# 无需认证的路径前缀 / Paths that skip authentication
_PUBLIC_PATHS = ("/api/health", "/api/health/", "/docs", "/redoc", "/openapi.json", "/play")


class AuthMiddleware(BaseHTTPMiddleware):
    """API 认证中间件 / API authentication middleware

    中文：当配置了 auth_key 时，校验 /api/* 请求的 Authorization 头。
         未配置 auth_key 时放行所有请求（本地开发模式）。
    English: When auth_key is set, validates Authorization header on /api/* requests.
             Without auth_key, all requests pass (local dev mode).
    """

    def __init__(self, app, auth_key: str | None = None):
        super().__init__(app)
        self._auth_key = auth_key

    async def dispatch(self, request: Request, call_next) -> Response:
        # 未启用认证 → 放行 / Auth disabled → pass through
        if not self._auth_key:
            return await call_next(request)

        path = request.url.path

        # 公开路径放行（健康检查、文档、游戏播放）/ Allow public paths
        if path.startswith(_PUBLIC_PATHS):
            return await call_next(request)

        # 仅校验 /api/* 路径 / Only validate /api/* paths
        if not path.startswith("/api/"):
            return await call_next(request)

        # 校验 Authorization: Bearer {key} / Validate bearer token
        auth_header = request.headers.get("Authorization", "")
        token = ""
        if auth_header.startswith("Bearer "):
            token = auth_header[7:]

        # 使用 hmac.compare_digest 防止时序攻击 / Use hmac to prevent timing attacks
        import hmac
        if not hmac.compare_digest(token, self._auth_key):
            return JSONResponse(
                status_code=401,
                content=error_response(
                    "UNAUTHORIZED",
                    "认证失败 / Authentication failed",
                    suggestion="请在请求头中提供有效的 Authorization: Bearer {key}",
                ),
            )

        return await call_next(request)


# ============================================================================
# Lifespan 管理 / Lifespan Management
# ============================================================================

# 应用状态：记录 DB 初始化是否成功 / App state: tracks DB init success
_db_ready: bool = False


@asynccontextmanager
async def lifespan(app: FastAPI):
    """应用生命周期管理 / Application lifespan management

    中文：启动时初始化数据库、确保目录存在、注册成本回调。
         关闭时清理数据库连接。
    English: On startup, init DB, ensure dirs, register cost callback.
             On shutdown, close DB connection.
    """
    global _db_ready
    logger.info("game2video 核心引擎启动 / Core engine starting...")

    # 确保必要目录存在 / Ensure necessary directories exist
    ensure_dirs()

    # 初始化数据库 / Initialize database
    try:
        from .db.database import init_db, get_db
        db = await get_db()
        await init_db(db)
        _db_ready = True
        logger.info("数据库已初始化 / Database initialized")

        # 注册 LLM 成本记录回调 / Register LLM cost log callback
        from .db.repositories import log_llm_call
        from .services.llm.manager import set_cost_log_callback
        set_cost_log_callback(log_llm_call)
        logger.info("LLM 成本回调已注册 / LLM cost callback registered")
    except Exception as e:
        _db_ready = False
        logger.error(f"数据库初始化失败 / Database init failed: {e}")

    yield

    # 关闭数据库连接 / Close database connection
    try:
        from .db.database import close_db
        await close_db()
        logger.info("数据库连接已关闭 / Database connection closed")
    except Exception as e:
        logger.warning(f"关闭数据库失败 / Failed to close DB: {e}")

    logger.info("game2video 核心引擎已停止 / Core engine stopped")


# ============================================================================
# FastAPI 应用 / FastAPI App
# ============================================================================

def create_app(auth_key: str | None = None) -> FastAPI:
    """创建并配置 FastAPI 应用 / Create and configure FastAPI app

    中文：组装中间件、路由、静态文件托管，返回配置好的 app 实例。
         当提供 auth_key 时，启用 API 认证中间件。
    English: Assembles middleware, routers, static file mounting, returns configured app.
             When auth_key is provided, enables API auth middleware.

    Args:
        auth_key: 认证密钥，None 则不启用认证（本地开发模式）
                  Auth key, None = no auth (local dev mode)
    """
    app = FastAPI(
        title="game2video Core Engine",
        description=(
            "AI 驱动游戏引擎互动内容生成系统 / "
            "AI-Driven Game Engine Interactive Content Generation System"
        ),
        version="0.1.0",
        lifespan=lifespan,
    )

    # ===== 中间件注册（顺序：后注册的先执行）/ Register middleware =====
    # CORS：allow_origins=["*"] 时禁止 allow_credentials=True（CORS 规范要求）
    # CORS: allow_credentials must be False when allow_origins is ["*"] (CORS spec)
    # 本地开发用通配符 + 无凭证；生产环境应配置具体 origin 列表
    # Dev: wildcard + no credentials; prod: configure explicit origins
    cors_origins = os.environ.get("G2V_CORS_ORIGINS", "*").split(",")
    allow_credentials = cors_origins != ["*"]
    app.add_middleware(
        CORSMiddleware,
        allow_origins=cors_origins,
        allow_credentials=allow_credentials,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # 认证中间件：auth_key 非空时校验 /api/* 请求 / Auth middleware
    app.add_middleware(AuthMiddleware, auth_key=auth_key)

    # COOP/COEP：为 Web 游戏托管启用 SharedArrayBuffer / For Web game hosting
    if CoopCoepMiddleware:
        app.add_middleware(CoopCoepMiddleware)

    # i18n：解析 Accept-Language / Parse Accept-Language
    if I18nMiddleware:
        app.add_middleware(I18nMiddleware)

    # ===== 路由注册 / Register routers =====
    app.include_router(projects.router, prefix="/api")
    app.include_router(renders.router, prefix="/api")
    app.include_router(assets.router, prefix="/api")
    app.include_router(settings.router, prefix="/api")
    app.include_router(templates.router, prefix="/api")
    app.include_router(resources.router, prefix="/api")
    app.include_router(tts.router, prefix="/api")
    app.include_router(skills.router, prefix="/api")
    app.include_router(generation.router, prefix="/api")
    app.include_router(llm_tasks.router, prefix="/api")
    app.include_router(bgm.router, prefix="/api")
    app.include_router(distribution.router, prefix="/api")
    app.include_router(voice_clone.router, prefix="/api")

    # ===== 静态文件托管 / Static file mounting =====
    # 游戏导出产物托管在 /play 下 / Game exports hosted under /play
    outputs_dir = get_outputs_dir()
    outputs_dir.mkdir(parents=True, exist_ok=True)
    app.mount("/play", StaticFiles(directory=str(outputs_dir), html=True), name="play")

    # ===== 健康检查 / Health check =====
    @app.get("/api/health", tags=["system"], summary="健康检查 / Health check")
    async def health() -> dict:
        """健康检查 / Health check

        中文：返回服务状态与数据库就绪情况，用于探活。
        English: Returns service status and DB readiness for liveness probe.
        """
        return {
            "status": "ok" if _db_ready else "degraded",
            "db_ready": _db_ready,
            "service": "game2video-core-engine",
            "version": "0.1.0",
        }

    # ===== 根路径 / Root =====
    @app.get("/", tags=["system"], summary="根路径 / Root")
    async def root() -> dict:
        """根路径信息 / Root info

        中文：返回服务基本信息与 API 文档链接。
        English: Returns service info and API docs link.
        """
        return {
            "service": "game2video Core Engine",
            "version": "0.1.0",
            "docs": "/docs",
            "redoc": "/redoc",
            "health": "/api/health",
        }

    # ===== 全局异常处理 / Global exception handler =====
    @app.exception_handler(Exception)
    async def global_exception_handler(request, exc):
        """全局异常处理 / Global exception handler

        中文：捕获未处理异常，返回 500 错误，不泄露内部异常详情。
        English: Catches unhandled exceptions, returns 500 without leaking details.
        """
        logger.exception(f"未处理异常 / Unhandled exception: {exc}")
        # 不向客户端暴露异常详情，防止信息泄露 / Don't leak exception details to client
        return JSONResponse(
            status_code=500,
            content=error_response(
                "INTERNAL_ERROR",
                "内部错误 / Internal error",
                suggestion="请查看服务日志 / Please check server logs",
            ),
        )

    return app


# ============================================================================
# 模块级 app 实例 / Module-level app instance
# ============================================================================

app = create_app()


# ============================================================================
# 启动入口 / Entry point
# ============================================================================

def main() -> None:
    """启动 FastAPI 服务 / Start FastAPI server

    中文：用 uvicorn 启动服务，默认监听 127.0.0.1:7878。
    English: Starts server via uvicorn, default listen on 127.0.0.1:7878.
    """
    import uvicorn

    from .core.config import get_config
    cfg = get_config()

    # 从配置读取端口（默认 7878）/ Read port from config (default 7878)
    host = "127.0.0.1"
    port = 7878  # 默认端口 / Default port

    uvicorn.run(
        "core_engine.server:app",
        host=host,
        port=port,
        reload=False,
        log_level="info",
    )


if __name__ == "__main__":
    main()
