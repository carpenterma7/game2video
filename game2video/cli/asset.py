"""
game2video.cli.asset - asset 命令 / asset commands

资产库管理：搜索、列出、详情。
Asset library management: search, list, info.

用法 / Usage:
    g2v asset search "planet"
    g2v asset list --type character
    g2v asset info <asset_id>
"""

import asyncio
from typing import Optional

import typer

from .utils import create_client, echo, print_table


# ============================================================================
# asset search —— 搜索资产 / Search assets
# ============================================================================

def asset_search(
    query: str = typer.Argument(..., help="搜索关键词 / Search query"),
    type: Optional[str] = typer.Option(
        None, "--type",
        help="资产类型 character|environment|prop|audio / Asset type",
    ),
):
    """搜索资产 / Search assets"""
    client = create_client()
    try:
        assets = asyncio.run(client.search_assets(query, type))
        if not assets:
            echo([], message=f"[yellow]未找到匹配资产 / No assets found: '{query}'[/yellow]")
            return

        rows = [[a.id, a.type, a.format, ", ".join(a.tags), a.license] for a in assets]
        print_table("Assets", ["ID", "Type", "Format", "Tags", "License"], rows)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# asset list —— 列出资产 / List assets
# ============================================================================

def asset_list(
    type: Optional[str] = typer.Option(
        None, "--type",
        help="资产类型 / Asset type",
    ),
    limit: int = typer.Option(50, "--limit", help="最多列出数量 / Max count"),
):
    """列出资产（按类型）/ List assets (by type)"""
    client = create_client()
    try:
        # 用空查询列出全部 / List all with empty query
        assets = asyncio.run(client.search_assets("", type))
        assets = assets[:limit]
        if not assets:
            echo([], message="[yellow]暂无资产 / No assets[/yellow]")
            return

        rows = [[a.id, a.type, a.format, a.license] for a in assets]
        print_table("Assets", ["ID", "Type", "Format", "License"], rows)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# asset info —— 资产详情 / Asset info
# ============================================================================

def asset_info(
    asset_id: str = typer.Argument(..., help="资产 ID / Asset ID"),
):
    """查看资产详情 / Show asset info"""
    # TODO: 实现 / Implement
    echo({"asset_id": asset_id}, message=f"[yellow]资产详情待实现 / Asset info not yet implemented (id={asset_id})[/yellow]")
