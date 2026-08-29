"""
game2video.cli.distribution - distribution 命令组 / distribution commands

分发：导出剪映草稿、列出发布平台、构建发布 URL。
Distribution: export JianYing draft, list publishing platforms, build publish URL.

用法 / Usage:
    g2v distribution jianying <render_id> --title "我的视频"
    g2v distribution platforms
    g2v distribution publish --platform douyin --render <render_id> --title "标题"
"""

import asyncio
from typing import Optional

import typer

from .utils import create_client, echo, echo_error, echo_success, print_table


# ============================================================================
# distribution jianying —— 导出剪映草稿 / Export JianYing draft
# ============================================================================

def distribution_jianying(
    render_id: str = typer.Argument(..., help="渲染任务 ID / Render ID"),
    title: Optional[str] = typer.Option(
        None, "--title",
        help="草稿标题，默认用渲染任务标题 / Draft title, default from render",
    ),
    output: str = typer.Option(
        "./jianying_draft", "-o", "--output",
        help="输出目录（提示用，实际由后端决定）/ Output dir (hint, actual path from backend)",
    ),
):
    """导出剪映草稿 / Export JianYing draft

    将渲染结果导出为剪映可导入的草稿目录。
    Exports the render result as a JianYing-importable draft directory.

    示例 / Example:
        g2v distribution jianying <render_id> --title "我的视频"
    """
    client = create_client()
    try:
        result = asyncio.run(client.export_jianying_draft(render_id, title))
        if not result:
            echo_error("剪映草稿导出失败 / JianYing draft export failed")
            raise typer.Exit(code=1)

        draft_path = result.get("draft_dir") or result.get("output_dir") or output
        echo_success(f"已导出 / Exported: {draft_path}")
        echo(result)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# distribution platforms —— 列出发布平台 / List publishing platforms
# ============================================================================

def distribution_platforms():
    """列出发布平台 / List publishing platforms

    显示表格：平台 ID、名称、是否需要上传、URL 模板。
    Shows table: Platform ID, Name, Upload Required, URL Template.
    """
    client = create_client()
    try:
        platforms = asyncio.run(client.list_publish_platforms())
        if not platforms:
            echo([], message="[yellow]暂无发布平台 / No publishing platforms[/yellow]")
            return

        rows = [
            [
                p.get("id", ""),
                p.get("name", ""),
                "✓" if p.get("require_upload") else "✗",
                (p.get("url_template", "") or "-")[:40],
            ]
            for p in platforms
        ]
        print_table(
            "Publishing Platforms",
            ["ID", "Name", "Require Upload", "URL Template"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# distribution publish —— 构建发布 URL / Build publish URL
# ============================================================================

def distribution_publish(
    platform: str = typer.Option(..., "--platform", help="平台 ID / Platform ID"),
    render_id: str = typer.Option(..., "--render", help="渲染任务 ID / Render ID"),
    title: Optional[str] = typer.Option(None, "--title", help="标题 / Title"),
    description: Optional[str] = typer.Option(
        None, "--description", help="描述 / Description",
    ),
    tags: Optional[str] = typer.Option(
        None, "--tags",
        help="标签（逗号分隔）/ Tags (comma-separated)",
    ),
):
    """构建发布 URL / Build publish URL

    根据平台规则生成发布链接，需用户在浏览器中手动打开完成发布。
    Generates a publish URL based on platform rules.
    Open it in a browser to finish publishing manually.

    示例 / Example:
        g2v distribution publish --platform douyin --render <id> \\
            --title "标题" --tags "教育,科普"
    """
    tag_list: list[str] = []
    if tags:
        tag_list = [t.strip() for t in tags.split(",") if t.strip()]

    client = create_client()
    try:
        result = asyncio.run(
            client.build_publish_url(
                platform=platform,
                render_id=render_id,
                title=title,
                description=description,
                tags=tag_list or None,
            )
        )
        if not result:
            echo_error("构建发布 URL 失败 / Failed to build publish URL")
            raise typer.Exit(code=1)

        url = result.get("url") or result.get("publish_url") or ""
        echo_success(f"已构建 / Built URL: {url}")
        echo(
            result,
            message=(
                "[dim]请在浏览器中打开上述 URL 完成发布。"
                "Open the URL above in a browser to finish publishing.[/dim]"
            ),
        )
    finally:
        asyncio.run(client.aclose())
