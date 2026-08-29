"""
game2video.cli.serve - serve 命令 / serve command

启动 game2video HTTP 服务，供远程调用。
Start game2video HTTP service for remote calls.

用法 / Usage:
    g2v serve
    g2v serve --port 7878 --host 127.0.0.1
    g2v serve --auth-key secret123
"""

import typer

from .utils import echo_success, echo_info, echo_error


# ============================================================================
# serve —— 启动 HTTP 服务 / Start HTTP server
# ============================================================================

def serve(
    port: int = typer.Option(7878, "--port", help="监听端口 / Listen port"),
    host: str = typer.Option("127.0.0.1", "--host", help="监听地址 / Listen address"),
    auth_key: str = typer.Option(
        None, "--auth-key",
        help="认证密钥（客户端需提供）/ Auth key (client must provide)",
    ),
    daemon: bool = typer.Option(
        False, "--daemon",
        help="后台运行 / Run in background",
    ),
):
    """启动 game2video HTTP 服务 / Start game2video HTTP service

    启动后其他机器可通过 remote 模式调用。
    After starting, other machines can call via remote mode.

    示例 / Examples:
        g2v serve --port 7878
        g2v serve --host 0.0.0.0 --auth-key secret
        # 客户端 / Client: g2v generate "xxx" --remote http://server:7878
    """
    # TODO: 接入 FastAPI 应用（M8 模块）/ Integrate FastAPI app (M8 module)
    # daemon=True 时后台运行（当前仅前台模式）/ daemon=True runs in background (currently foreground only)
    if daemon:
        echo_info("[yellow]后台模式待实现 / Daemon mode not yet implemented, running foreground[/yellow]")

    echo_info(
        f"[cyan]启动 game2video HTTP 服务 / Starting game2video HTTP service...[/cyan]\n"
        f"  地址 / Address: {host}:{port}\n"
        f"  认证 / Auth: {'启用 / enabled' if auth_key else '未启用 / disabled'}"
    )

    try:
        # 导入 FastAPI 应用 / Import FastAPI app
        from core_engine.server import create_app
        import uvicorn

        app = create_app(auth_key=auth_key)
        echo_success(f"服务已启动 / Service started: http://{host}:{port}")

        uvicorn.run(app, host=host, port=port, log_level="info")

    except ImportError:
        echo_error(
            "FastAPI 应用导入失败 / Failed to import FastAPI app. "
            "请确认 core_engine 已安装 / Please ensure core_engine is installed"
        )
        raise typer.Exit(code=1)
    except KeyboardInterrupt:
        echo_info("[yellow]服务已停止 / Service stopped[/yellow]")
