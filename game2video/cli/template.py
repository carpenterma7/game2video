"""
game2video.cli.template - template 命令 / template commands

场景模板管理：列出、查看、验证。
Scene template management: list, show, validate.

用法 / Usage:
    g2v template list
    g2v template list --category education
    g2v template show education/solar_system
    g2v template validate ./my_template/
"""

import asyncio
from typing import Optional

import typer

from .utils import create_client, echo, echo_error, print_table


# ============================================================================
# template list —— 列出模板 / List templates
# ============================================================================

def template_list(
    category: Optional[str] = typer.Option(
        None, "--category",
        help="按分类过滤 education|dataviz|marketing|... / Filter by category",
    ),
):
    """列出所有模板 / List all templates"""
    client = create_client()
    try:
        templates = asyncio.run(client.list_templates(category))
        if not templates:
            echo([], message="[yellow]暂无模板 / No templates[/yellow]")
            return

        rows = [
            [t.id, t.name, t.category, f"{t.default_duration}s", t.description[:40]]
            for t in templates
        ]
        print_table("Templates", ["ID", "Name", "Category", "Duration", "Description"], rows)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# template show —— 查看模板详情 / Show template details
# ============================================================================

def template_show(
    template_id: str = typer.Argument(..., help="模板 ID / Template ID"),
):
    """查看模板详情 / Show template details"""
    # TODO: 实现 / Implement
    echo(
        {"template_id": template_id},
        message=f"[yellow]模板详情待实现 / Template show not yet implemented (id={template_id})[/yellow]",
    )


# ============================================================================
# template validate —— 验证模板 / Validate template
# ============================================================================

def template_validate(
    path: str = typer.Argument(..., help="模板目录路径 / Template directory path"),
):
    """验证自定义模板（开发者用）/ Validate custom template (for developers)"""
    # TODO: 实现模板验证 / Implement template validation
    echo_error(f"模板验证待实现 / Template validate not yet implemented (path={path})")
    raise typer.Exit(code=1)
