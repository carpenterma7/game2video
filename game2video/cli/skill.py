"""
game2video.cli.skill - skill 命令组 / skill commands

Skill 管理：列出、查看详情、删除。
Skill management: list, show details, delete.

用法 / Usage:
    g2v skill list
    g2v skill list --category narration
    g2v skill info <name>
    g2v skill delete <name>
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
# skill list —— 列出 Skills / List skills
# ============================================================================

def skill_list(
    category: Optional[str] = typer.Option(
        None, "--category",
        help="按分类过滤 / Filter by category",
    ),
):
    """列出 Skills / List skills

    显示表格：名称、分类、描述、是否自定义。
    Shows table: Name, Category, Description, Custom.

    示例 / Examples:
        g2v skill list
        g2v skill list --category narration
    """
    client = create_client()
    try:
        skills = asyncio.run(client.list_skills(category))
        if not skills:
            echo([], message="[yellow]暂无 Skills / No skills[/yellow]")
            return

        rows = [
            [
                s.get("name", ""),
                s.get("category", "") or "-",
                (s.get("description", "") or "")[:40],
                "✓" if s.get("is_custom") else "✗",
            ]
            for s in skills
        ]
        print_table(
            "Skills",
            ["Name", "Category", "Description", "Custom"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# skill info —— 查看 Skill 详情 / Show skill details
# ============================================================================

def skill_info(
    name: str = typer.Argument(..., help="Skill 名称 / Skill name"),
):
    """查看 Skill 详情 / Show skill details

    从全部 Skill 列表中查找匹配项。
    Searches the full skill list for a matching entry.
    """
    client = create_client()
    try:
        skills = asyncio.run(client.list_skills())
        target = next((s for s in skills if s.get("name") == name), None)
        if not target:
            echo_error(f"未找到 Skill / Skill not found: {name}")
            raise typer.Exit(code=1)

        echo(target, message=f"[bold]Skill 详情 / Skill Details:[/bold] {name}")
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# skill delete —— 删除自定义 Skill / Delete custom skill
# ============================================================================

def skill_delete(
    name: str = typer.Argument(..., help="Skill 名称 / Skill name"),
    yes: bool = typer.Option(False, "--yes", "-y", help="跳过确认 / Skip confirmation"),
):
    """删除自定义 Skill / Delete custom skill

    仅自定义 Skill 可删除；内置 Skill 删除会被后端拒绝。
    Only custom skills can be deleted; built-in skill deletion will be rejected.

    示例 / Example:
        g2v skill delete <name>
        g2v skill delete <name> -y
    """
    if not yes:
        if not confirm(f"确认删除 Skill {name}？/ Confirm delete skill {name}?"):
            echo_info("[yellow]已取消 / Cancelled[/yellow]")
            raise typer.Exit(code=0)

    client = create_client()
    try:
        ok = asyncio.run(client.delete_skill(name))
        if ok:
            echo_success(f"已删除 / Deleted: {name}")
        else:
            echo_error(f"删除失败 / Delete failed: {name}")
            raise typer.Exit(code=1)
    finally:
        asyncio.run(client.aclose())
