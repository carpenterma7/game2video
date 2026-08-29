"""
core_engine.services.game_exporter - 游戏导出与托管 / Game Export & Hosting

中文：导出 Web 游戏包（WebAssembly），并提供 COOP/COEP 中间件供应用内试玩。
     导出产物：index.html + index.wasm + index.js + index.pck
English: Exports Web game package (WebAssembly), provides COOP/COEP middleware
         for in-app gameplay. Output: index.html + index.wasm + index.js + index.pck

技术要点 / Technical notes:
    - 项目须含 export_presets.cfg，定义 Web preset，渲染器用 Compatibility
      Project needs export_presets.cfg with Web preset, Compatibility renderer
    - COOP/COEP 头是 SharedArrayBuffer 必需（Godot Web 导出需要）
      COOP/COEP headers required for SharedArrayBuffer (Godot Web export needs it)
"""

import logging
from pathlib import Path
from typing import Any

from .godot_runner import GodotRunner

logger = logging.getLogger(__name__)


# ============================================================================
# COOP/COEP 中间件 / COOP/COEP Middleware
# ============================================================================

try:
    from starlette.middleware.base import BaseHTTPMiddleware
    from starlette.requests import Request
    from starlette.responses import Response

    class CoopCoepMiddleware(BaseHTTPMiddleware):
        """COOP/COEP 响应头中间件 / COOP/COEP response headers middleware

        中文：为所有响应添加 COOP/COEP/CORP 头，使 SharedArrayBuffer 可用
             （Godot Web 导出的游戏需要 SharedArrayBuffer）。
        English: Adds COOP/COEP/CORP headers to all responses, enabling
                 SharedArrayBuffer (required by Godot Web exports).

        添加的头 / Headers added:
            - Cross-Origin-Embedder-Policy: require-corp
            - Cross-Origin-Opener-Policy: same-origin
            - Cross-Origin-Resource-Policy: cross-origin
        """

        async def dispatch(self, request: Request, call_next) -> Response:
            resp = await call_next(request)
            resp.headers["Cross-Origin-Embedder-Policy"] = "require-corp"
            resp.headers["Cross-Origin-Opener-Policy"] = "same-origin"
            resp.headers["Cross-Origin-Resource-Policy"] = "cross-origin"
            return resp

except ImportError:  # starlette 未安装时的回退 / Fallback when starlette missing
    CoopCoepMiddleware = None  # type: ignore[assignment,misc]


# ============================================================================
# GameExporter / 游戏导出器
# ============================================================================

class GameExporter:
    """游戏导出器 / Game Exporter

    中文：通过 GodotRunner 调用 Godot 导出 Web 游戏包。
    English: Exports Web game package via GodotRunner.

    Usage:
        exporter = GameExporter(runner)
        result = await exporter.export_web(project_path, output_dir)
        # result = {output_dir, files}
    """

    def __init__(self, runner: GodotRunner | None = None):
        """初始化 / Initialize

        Args:
            runner: GodotRunner 实例，None 用全局单例 / GodotRunner, None for global
        """
        from .godot_runner import get_godot_runner
        self.runner = runner or get_godot_runner()

    async def export_web(self, project_path: str, output_dir: str) -> dict[str, Any]:
        """导出 Web 游戏，输出 index.html + wasm + pck / Export Web game

        中文：调用 `godot --export-release Web {output/index.html}`。
             项目须含 export_presets.cfg 定义 Web preset。
        English: Calls `godot --export-release Web {output/index.html}`.
                 Project needs export_presets.cfg with Web preset.

        Args:
            project_path: Godot 项目目录 / Godot project directory
            output_dir: 输出目录 / Output directory

        Returns:
            {output_dir, files}

        Raises:
            RuntimeError: 导出失败 / Export failed
        """
        Path(output_dir).mkdir(parents=True, exist_ok=True)
        index_path = str(Path(output_dir) / "index.html")

        cmd = ["--export-release", "Web", index_path]
        logger.info(f"开始导出 Web 游戏 / Starting Web export: {project_path} → {output_dir}")

        result = await self.runner.run_command(project_path, cmd)
        if result["returncode"] != 0:
            raise RuntimeError(
                f"Web 游戏导出失败 / Web game export failed: {result['stderr'][:500]}"
            )

        # 列出导出产物 / List exported files
        files = [str(f) for f in Path(output_dir).glob("*") if f.is_file()]
        logger.info(f"导出完成 / Export done: {len(files)} 个文件 / files in {output_dir}")
        return {
            "output_dir": output_dir,
            "files": files,
        }

    async def export_web_to_outputs(
        self,
        project_path: str,
        render_id: str,
    ) -> dict[str, Any]:
        """导出 Web 游戏到标准输出目录 / Export Web game to standard outputs dir

        中文：导出到 {outputs}/{render_id}/game/，生成 play_url。
        English: Exports to {outputs}/{render_id}/game/, generates play_url.

        Args:
            project_path: Godot 项目目录 / Godot project directory
            render_id: 渲染任务 ID（用于命名输出目录）/ Render ID

        Returns:
            {output_dir, files, play_url}
        """
        from ..core.paths import get_outputs_dir
        output_dir = str(get_outputs_dir() / render_id / "game")
        result = await self.export_web(project_path, output_dir)
        # play_url 供前端 iframe 加载，与路由 /play/{render_id}/index.html 对齐
        # play_url for frontend iframe, aligned with route /play/{render_id}/index.html
        result["play_url"] = f"/play/{render_id}/index.html"
        return result
