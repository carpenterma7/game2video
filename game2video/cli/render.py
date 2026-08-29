"""
game2video.cli.render - render 命令 / render commands

渲染任务管理：查询状态、列出、取消、下载。
Render task management: status, list, cancel, download.

用法 / Usage:
    g2v render status <id>
    g2v render list --status done
    g2v render cancel <id>
    g2v render download <id> --type video -o ./video.mp4
"""

import asyncio
import json as _json
from typing import Optional

import typer

from .utils import (
    create_client, echo, echo_success, echo_error, echo_info, echo_progress, print_table,
)


# ============================================================================
# render status —— 查询状态 / Query status
# ============================================================================

def render_status(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render task ID"),
):
    """查询渲染任务状态 / Query render task status"""
    client = create_client()
    try:
        status = asyncio.run(client.render_status(render_id))
        echo(
            status,
            message=(
                f"[bold]渲染任务 / Render: {status.id}[/bold]\n"
                f"  状态 / Status:   [cyan]{status.status}[/cyan]\n"
                f"  进度 / Progress: {status.progress*100:.0f}%\n"
                f"  阶段 / Stage:    {status.stage or '-'}\n"
                f"  视频 / Video:    {status.video_path or '未生成 / N/A'}\n"
                f"  游戏 / Game:     {status.game_path or '未生成 / N/A'}\n"
                f"  成本 / Cost:     ¥{status.cost_cny or 0:.4f}\n"
                f"  错误 / Error:    {status.error or '无 / none'}\n"
                f"  创建 / Created:  {status.created_at}\n"
                f"  完成 / Done:     {status.completed_at or '进行中 / in progress'}"
            ),
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# render list —— 列出任务 / List tasks
# ============================================================================

def render_list(
    status: Optional[str] = typer.Option(
        None, "--status",
        help="按状态过滤 done|failed|running / Filter by status",
    ),
    project_id: Optional[str] = typer.Option(
        None, "--project-id", "-p",
        help="按项目 ID 过滤 / Filter by project ID",
    ),
    limit: int = typer.Option(20, "--limit", help="最多列出数量 / Max count"),
):
    """列出渲染任务 / List render tasks"""
    client = create_client()
    try:
        renders = asyncio.run(
            client.list_renders(project_id=project_id, status=status, limit=limit)
        )
        if not renders:
            echo([], message="[yellow]暂无渲染任务 / No renders[/yellow]")
            return
        rows = [
            [
                r.id, r.status, f"{(r.progress or 0)*100:.0f}%", r.stage or "-",
                r.video_path or "-", f"¥{r.cost_cny or 0:.4f}", r.created_at,
            ]
            for r in renders
        ]
        print_table(
            "Renders",
            ["ID", "Status", "Progress", "Stage", "Video", "Cost", "Created"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# render cancel —— 取消任务 / Cancel task
# ============================================================================

def render_cancel(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render task ID"),
):
    """取消渲染任务 / Cancel render task"""
    client = create_client()
    try:
        ok = asyncio.run(client.render_cancel(render_id))
        if ok:
            echo_success(f"已取消 / Cancelled: {render_id}")
        else:
            echo_error(f"取消失败 / Cancel failed: {render_id}")
            raise typer.Exit(code=1)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# render download —— 下载结果 / Download result
# ============================================================================

def render_download(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render task ID"),
    type: str = typer.Option("video", "--type", help="下载类型 video|game / Download type"),
    output: str = typer.Option(..., "-o", "--output", help="输出路径 / Output path"),
):
    """下载渲染结果 / Download render result

    示例 / Examples:
        g2v render download abc123 --type video -o ./video.mp4
        g2v render download abc123 --type game -o ./game/
    """
    import shutil
    from pathlib import Path

    client = create_client()
    try:
        local_path = asyncio.run(
            client.download_render(render_id, output_type=type)
        )
        # SDK 把产物放在自己的 downloads 目录，这里再复制到用户指定路径
        # SDK places artifacts in its downloads dir; copy to user-specified path
        src = Path(local_path)
        dest = Path(output)
        if not src.exists():
            echo_error(f"下载产物不存在 / Artifact not found: {local_path}")
            raise typer.Exit(code=1)
        if src.is_dir():
            dest.mkdir(parents=True, exist_ok=True)
            shutil.copytree(src, dest, dirs_exist_ok=True)
        else:
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dest)
        echo_success(f"已下载 / Downloaded: {render_id} -> {dest}")
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# render events —— 订阅进度 / Subscribe to progress
# ============================================================================

def render_events(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render task ID"),
):
    """订阅渲染任务的 SSE 进度 / Subscribe to render SSE progress

    中文：远程模式订阅 SSE 端点；嵌入式模式每 2 秒轮询一次 render_status。
    English: Remote mode subscribes to SSE; embedded mode polls render_status every 2s.
    """
    client = create_client()
    try:
        asyncio.run(_subscribe_events(client, render_id))
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# render result —— 查看结果 / View result
# ============================================================================

def render_result(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render task ID"),
):
    """查看渲染结果（token/成本/content_graph）/ View render result"""
    client = create_client()
    try:
        data = asyncio.run(client.get_render_result(render_id))
        # content_graph 摘要 / content_graph summary
        graph = data.get("content_graph") or {}
        if isinstance(graph, dict):
            keys = list(graph.keys())[:5]
            graph_summary = ", ".join(keys) if keys else "(空 / empty)"
        else:
            graph_summary = str(graph)[:100]

        echo(
            data,
            message=(
                f"[bold]渲染结果 / Render Result: {render_id}[/bold]\n"
                f"  项目 / Project:      {data.get('project_id') or '-'}\n"
                f"  状态 / Status:       [cyan]{data.get('status', '-')}[/cyan]\n"
                f"  视频 / Video:        {data.get('video_path') or '未生成 / N/A'}\n"
                f"  游戏 / Game:         {data.get('game_path') or '未生成 / N/A'}\n"
                f"  播放链接 / Play URL: {data.get('play_url') or '-'}\n"
                f"  成本 / Cost:         ¥{(data.get('cost_cny') or 0):.4f}\n"
                f"  Token(入) / In:      {data.get('token_input', 0)}\n"
                f"  Token(出) / Out:     {data.get('token_output', 0)}\n"
                f"  内容图谱 / Graph:    {graph_summary}"
            ),
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# 内部辅助函数 / Internal Helpers
# ============================================================================

async def _subscribe_events(client, render_id: str) -> None:
    """订阅渲染进度，按客户端类型分发 / Subscribe, dispatch by client type"""
    from .client import RemoteClient  # type: ignore[attr-defined]

    if isinstance(client, RemoteClient):
        # 远程：订阅 SSE 端点 / Remote: subscribe to SSE endpoint
        async with client._http.stream(  # noqa: SLF001
            "GET", f"/api/renders/{render_id}/events"
        ) as response:
            response.raise_for_status()
            event_data = ""
            event_type = ""
            async for line in response.aiter_lines():
                if line.startswith("event: "):
                    event_type = line[7:].strip()
                elif line.startswith("data: "):
                    event_data = line[6:]
                elif line == "" and event_data:
                    try:
                        data = _json.loads(event_data)
                    except (ValueError, TypeError):
                        data = {"raw": event_data}
                    stage = data.get("stage") or event_type or "progress"
                    progress = data.get("progress", 0.0)
                    message = data.get("message", "")
                    echo_progress(stage, progress, message)
                    if stage in ("done", "failed"):
                        return
                    event_data = ""
                    event_type = ""
                elif line == "":
                    event_data = ""
                    event_type = ""
        return

    # 嵌入式：轮询 render_status 每 2 秒 / Embedded: poll render_status every 2s
    echo_info("[cyan]订阅渲染进度（轮询模式）/ Subscribing (polling)...[/cyan]")
    while True:
        status = await client.render_status(render_id)
        echo_progress(
            status.stage or status.status,
            status.progress or 0.0,
            status.error or "",
        )
        if status.status in ("done", "failed"):
            return
        await asyncio.sleep(2)
