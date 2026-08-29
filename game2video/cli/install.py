"""
game2video.cli.install - install 命令组 / install commands

资源下载：运行时（Godot/FFmpeg）、BGM 库、资产源列表。
零素材架构：素材均为代码（GDScript/Shader），无文件资产下载。
Resource downloads: runtime (Godot/FFmpeg), BGM library, asset sources.
Zero-material architecture: all assets are code (GDScript/Shader); no file downloads.

用法 / Usage:
    g2v install runtime
    g2v install runtime --target godot --force
    g2v install bgm --category cinematic
    g2v install sources
"""

import asyncio

import typer

from .utils import create_client, echo, echo_success, echo_error, print_table


# ============================================================================
# install runtime —— 下载运行时 / Download runtime
# ============================================================================

def install_runtime(
    target: str = typer.Option(
        "all", "--target",
        help="下载目标 godot|ffmpeg|all / Download target",
    ),
    force: bool = typer.Option(
        False, "--force",
        help="强制重新下载（即使已存在）/ Force re-download",
    ),
):
    """下载运行时（Godot/FFmpeg）/ Download runtime

    创建后台下载任务，返回 task_id。
    Creates a background download task, returns the task_id.

    示例 / Examples:
        g2v install runtime
        g2v install runtime --target godot
        g2v install runtime --target ffmpeg --force
    """
    client = create_client()
    try:
        task_id = asyncio.run(client.download_runtime(target, force))
        if not task_id:
            echo_error("创建下载任务失败 / Failed to create download task")
            raise typer.Exit(code=1)

        echo_success(f"已创建下载任务 / Download task created: {task_id}")
        echo(
            {"task_id": task_id, "target": target, "force": force},
            message=(
                "[dim]提示 / Tip: 使用 `g2v install status` 或后台日志查看进度。"
                "Use `g2v install status` or logs to track progress.[/dim]"
            ),
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# install bgm —— 下载 BGM 库 / Download BGM library
# ============================================================================

def install_bgm(
    source: str = typer.Option(
        "all", "--source",
        help="BGM 源 / BGM source",
    ),
    category: str = typer.Option(
        "all", "--category",
        help="风格过滤（如 ambient、cinematic）/ Style filter",
    ),
    dry_run: bool = typer.Option(
        False, "--dry-run",
        help="预览将要下载的内容 / Dry run",
    ),
):
    """下载 BGM 库 / Download BGM library

    示例 / Examples:
        g2v install bgm
        g2v install bgm --category cinematic
        g2v install bgm --dry-run
    """
    client = create_client()
    try:
        task_id = asyncio.run(client.download_bgm_library(source, category, dry_run))
        if not task_id:
            echo_error("创建 BGM 下载任务失败 / Failed to create BGM download task")
            raise typer.Exit(code=1)

        label = "预览任务 / Preview task" if dry_run else "下载任务 / Download task"
        echo_success(f"已创建{label} / {label} created: {task_id}")
        echo(
            {
                "task_id": task_id,
                "source": source,
                "category": category,
                "dry_run": dry_run,
            },
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# install sources —— 列出可下载的资产源 / List downloadable asset sources
# ============================================================================

def install_sources():
    """列出可下载的资产源 / List downloadable asset sources

    输出两个表格：素材源 与 BGM 源。
    Outputs two tables: asset sources and BGM sources.
    """
    client = create_client()
    try:
        data = asyncio.run(client.list_asset_sources())
        assets = data.get("assets", []) or []
        bgm = data.get("bgm", []) or []

        if assets:
            rows = [
                [
                    a.get("id", "") or a.get("name", ""),
                    a.get("name", "") or a.get("id", ""),
                    a.get("type", "") or "-",
                    a.get("license", "") or "-",
                ]
                for a in assets
            ]
            print_table("Asset Sources", ["ID", "Name", "Type", "License"], rows)
        else:
            echo([], message="[yellow]暂无素材源 / No asset sources[/yellow]")

        if bgm:
            rows = [
                [
                    b.get("id", "") or b.get("name", ""),
                    b.get("name", "") or b.get("id", ""),
                    b.get("category", "") or "-",
                    b.get("license", "") or "-",
                ]
                for b in bgm
            ]
            print_table("BGM Sources", ["ID", "Name", "Category", "License"], rows)
        else:
            echo([], message="[yellow]暂无 BGM 源 / No BGM sources[/yellow]")
    finally:
        asyncio.run(client.aclose())
