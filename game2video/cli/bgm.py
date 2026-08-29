"""
game2video.cli.bgm - bgm 命令组 / bgm commands

BGM 库管理：列出、查看详情、导入、删除。
BGM library management: list, show details, import, delete.

用法 / Usage:
    g2v bgm list
    g2v bgm list --source custom --category ambient
    g2v bgm info <bgm_id>
    g2v bgm import ./music.mp3 -n "Theme" --category ambient
    g2v bgm delete <bgm_id>
"""

import asyncio
from typing import Optional

import typer

from .utils import (
    create_client,
    echo,
    echo_error,
    echo_info,
    echo_success,
    print_table,
    confirm,
)


# ============================================================================
# bgm list —— 列出 BGM / List BGM tracks
# ============================================================================

def bgm_list(
    source: str = typer.Option(
        "all", "--source",
        help="来源过滤 all|builtin|custom / Source filter",
    ),
    category: Optional[str] = typer.Option(
        None, "--category",
        help="分类过滤（如 ambient、cinematic）/ Category filter",
    ),
):
    """列出 BGM / List BGM tracks

    显示表格：ID、名称、分类、来源、时长。
    Shows table: ID, Name, Category, Source, Duration.

    示例 / Examples:
        g2v bgm list
        g2v bgm list --source custom
        g2v bgm list --category ambient
    """
    client = create_client()
    try:
        tracks = asyncio.run(client.list_bgm(source, category))
        if not tracks:
            echo([], message="[yellow]暂无 BGM / No BGM tracks[/yellow]")
            return

        rows = [
            [
                t.get("id", ""),
                t.get("name", ""),
                t.get("category", "") or "-",
                t.get("source", "") or "-",
                t.get("duration", "") or "-",
            ]
            for t in tracks
        ]
        print_table("BGM Tracks", ["ID", "Name", "Category", "Source", "Duration"], rows)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# bgm info —— 查看 BGM 详情 / Show BGM details
# ============================================================================

def bgm_info(
    bgm_id: str = typer.Argument(..., help="BGM ID / BGM ID"),
):
    """查看 BGM 详情 / Show BGM details

    遍历全部 BGM 列表找到匹配的条目。
    Searches the full BGM list to find the matching entry.
    """
    client = create_client()
    try:
        tracks = asyncio.run(client.list_bgm())
        target = next((t for t in tracks if t.get("id") == bgm_id), None)
        if not target:
            echo_error(f"未找到 BGM / BGM not found: {bgm_id}")
            raise typer.Exit(code=1)

        echo(target, message=f"[bold]BGM 详情 / BGM Details:[/bold] {bgm_id}")
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# bgm import —— 导入自定义 BGM / Import custom BGM
# ============================================================================

def bgm_import(
    file: str = typer.Argument(..., help="音频文件路径 / Audio file path"),
    name: str = typer.Option(..., "--name", "-n", help="BGM 名称 / BGM name"),
    category: str = typer.Option(
        "", "--category",
        help="分类（如 ambient、cinematic）/ Category",
    ),
):
    """导入自定义 BGM / Import custom BGM

    将本地音频文件复制到 BGM 库中。
    Copies a local audio file into the BGM library.

    示例 / Example:
        g2v bgm import ./theme.mp3 -n "My Theme" --category cinematic
    """
    client = create_client()
    try:
        result = asyncio.run(client.import_bgm(file, name, category))
        if not result:
            echo_error("导入失败 / Import failed")
            raise typer.Exit(code=1)

        bgm_id = result.get("id", "")
        echo_success(f"已导入 / Imported: {name} (id={bgm_id})")
        echo(result)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# bgm delete —— 删除 BGM / Delete BGM
# ============================================================================

def bgm_delete(
    bgm_id: str = typer.Argument(..., help="BGM ID / BGM ID"),
    yes: bool = typer.Option(False, "--yes", "-y", help="跳过确认 / Skip confirmation"),
):
    """删除 BGM / Delete BGM

    仅自定义 BGM 可删除；内置 BGM 删除会被后端拒绝。
    Only custom BGM can be deleted; built-in BGM deletion will be rejected.

    示例 / Example:
        g2v bgm delete <bgm_id>
        g2v bgm delete <bgm_id> -y
    """
    if not yes:
        if not confirm(f"确认删除 BGM {bgm_id}？/ Confirm delete BGM {bgm_id}?"):
            echo_info("[yellow]已取消 / Cancelled[/yellow]")
            raise typer.Exit(code=0)

    client = create_client()
    try:
        ok = asyncio.run(client.delete_bgm(bgm_id))
        if ok:
            echo_success(f"已删除 / Deleted: {bgm_id}")
        else:
            echo_error(f"删除失败 / Delete failed: {bgm_id}")
            raise typer.Exit(code=1)
    finally:
        asyncio.run(client.aclose())
