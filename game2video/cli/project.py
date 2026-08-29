"""
game2video.cli.project - project 命令 / project commands

项目管理：列出、查看、删除、导出。
Project management: list, show, delete, export.

用法 / Usage:
    g2v project list
    g2v project show <id>
    g2v project delete <id>
    g2v project export <id> -o ./project.zip
"""

import asyncio

import typer

from .utils import (
    create_client, echo, echo_error, echo_info, echo_success, print_table, confirm,
)


# ============================================================================
# project list —— 列出项目 / List projects
# ============================================================================

def project_list(
    limit: int = typer.Option(20, "--limit", help="最多列出数量 / Max count"),
):
    """列出项目 / List projects"""
    client = create_client()
    try:
        projects = asyncio.run(client.list_projects(limit))
        if not projects:
            echo([], message="[yellow]暂无项目 / No projects[/yellow]")
            return

        rows = [
            [p.id, p.name, p.template_id or "-", p.status, p.created_at, p.render_count]
            for p in projects
        ]
        print_table("Projects", ["ID", "Name", "Template", "Status", "Created", "Renders"], rows)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# project show —— 查看详情 / Show details
# ============================================================================

def project_show(
    project_id: str = typer.Argument(..., help="项目 ID / Project ID"),
):
    """查看项目详情 / Show project details"""
    client = create_client()
    try:
        p = asyncio.run(client.get_project(project_id))
        echo(
            p,
            message=(
                f"[bold]项目 / Project: {p.id}[/bold]\n"
                f"  名称 / Name:       {p.name}\n"
                f"  模板 / Template:   {p.template_id or '-'}\n"
                f"  状态 / Status:     [cyan]{p.status}[/cyan]\n"
                f"  渲染数 / Renders:  {p.render_count}\n"
                f"  创建 / Created:    {p.created_at}\n"
                f"  需求 / Prompt:\n    {p.prompt}"
            ),
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# project delete —— 删除项目 / Delete project
# ============================================================================

def project_delete(
    project_id: str = typer.Argument(..., help="项目 ID / Project ID"),
    yes: bool = typer.Option(False, "--yes", "-y", help="跳过确认 / Skip confirmation"),
):
    """删除项目 / Delete project"""
    if not yes:
        if not confirm(f"确认删除项目 {project_id}？/ Confirm delete project {project_id}?"):
            echo_info("[yellow]已取消 / Cancelled[/yellow]")
            raise typer.Exit(code=0)

    client = create_client()
    try:
        ok = asyncio.run(client.delete_project(project_id))
        if ok:
            echo_success(f"已删除 / Deleted: {project_id}")
        else:
            echo_error(f"删除失败 / Delete failed: {project_id}")
            raise typer.Exit(code=1)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# project export —— 导出项目 / Export project
# ============================================================================

def project_export(
    project_id: str = typer.Argument(..., help="项目 ID / Project ID"),
    output: str = typer.Option(
        "./project_export", "-o", "--output",
        help="输出目录（导出 prompt/story/generated_code）/ Output directory",
    ),
):
    """导出项目（prompt/story/generated_code）/ Export project artifacts"""
    client = create_client()
    try:
        asyncio.run(_export_project(client, project_id, output))
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# project create —— 创建项目 / Create project
# ============================================================================

def project_create(
    name: str = typer.Option(..., "--name", "-n", help="项目名称 / Project name"),
    prompt: str = typer.Option(..., "--prompt", "-p", help="需求描述 / Prompt"),
    template: str = typer.Option(None, "--template", "-t", help="模板 ID / Template ID"),
    story: str = typer.Option(None, "--story", help="故事线 / Storyline"),
    dimension: str = typer.Option("3d", "--dimension", help="维度 2d|3d / Dimension"),
):
    """创建新项目 / Create a new project

    示例 / Examples:
        g2v project create -n "太阳系" -p "生成太阳系科普视频" -t education/solar_system
        g2v project create -n "故事" -p "..." --dimension 2d
    """
    client = create_client()
    try:
        new_id = asyncio.run(
            _create_project(client, name, prompt, template, story, dimension)
        )
        echo_success(f"已创建项目 / Created project: {new_id}")
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# 内部辅助函数 / Internal Helpers
# ============================================================================

async def _export_project(client, project_id: str, output: str) -> None:
    """导出项目 prompt/story/generated_code 到目录 / Export project artifacts to dir

    中文：SDK 的 get_project 不返回 generated_code 等扩展字段，故按客户端类型
         分发到原始数据源（嵌入式走 repo，远程走 HTTP）。
    English: SDK get_project omits extended fields like generated_code; dispatch
             by client type to raw data source (repo for embedded, HTTP for remote).
    """
    import json as _json
    from pathlib import Path

    # 1. 校验项目存在 / Validate project exists
    project = await client.get_project(project_id)
    # 2. 拉取原始完整数据（含 generated_code）/ Fetch raw full data
    raw = await _fetch_raw_project(client, project_id)

    out_dir = Path(output)
    out_dir.mkdir(parents=True, exist_ok=True)

    # 3. 写出 prompt / story / generated_code
    (out_dir / "prompt.txt").write_text(
        raw.get("prompt") or project.prompt, encoding="utf-8"
    )
    if raw.get("story"):
        (out_dir / "story.md").write_text(raw["story"], encoding="utf-8")

    generated = raw.get("generated_code")
    if generated:
        # generated_code 通常是 {"content_graph":..., "files":{fname:content}} 的 JSON 字符串
        # Usually a JSON string of {content_graph, files:{fname:content}}
        try:
            parsed = _json.loads(generated) if isinstance(generated, str) else generated
            (out_dir / "generated_code.json").write_text(
                _json.dumps(parsed, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            files = parsed.get("files", {}) if isinstance(parsed, dict) else {}
            if files:
                code_dir = out_dir / "code"
                code_dir.mkdir(parents=True, exist_ok=True)
                for fname, content in files.items():
                    # 防止路径穿越 / Prevent path traversal
                    safe = str(fname).replace("/", "_").replace("\\", "_")
                    (code_dir / safe).write_text(str(content), encoding="utf-8")
        except (ValueError, TypeError):
            # 非 JSON，按原始文本保存 / Not JSON, save as raw text
            (out_dir / "generated_code.txt").write_text(
                generated if isinstance(generated, str) else str(generated),
                encoding="utf-8",
            )

    echo_success(f"已导出项目 / Exported: {project_id} -> {out_dir}")


async def _fetch_raw_project(client, project_id: str) -> dict:
    """获取项目完整原始字典（含 generated_code）/ Fetch raw project dict"""
    from .client import RemoteClient  # type: ignore[attr-defined]

    if isinstance(client, RemoteClient):
        # 远程：直接 GET API 获取完整字段 / Remote: GET API for full fields
        r = await client._http.get(f"/api/projects/{project_id}")  # noqa: SLF001
        r.raise_for_status()
        return r.json()

    # 嵌入式：直接走 repo / Embedded: use repo directly
    from core_engine.db import repositories as repo
    p = await repo.get_project(project_id)
    return p or {}


async def _create_project(
    client,
    name: str,
    prompt: str,
    template: str | None,
    story: str | None,
    dimension: str,
) -> str:
    """创建项目，根据客户端类型分发 / Create project, dispatch by client type"""
    import uuid

    from .client import RemoteClient  # type: ignore[attr-defined]

    project_id = str(uuid.uuid4())

    if isinstance(client, RemoteClient):
        # 远程：POST /api/projects / Remote: POST /api/projects
        payload: dict = {
            "id": project_id,
            "name": name,
            "prompt": prompt,
            "template_id": template,
            "story": story,
            "dimension": dimension,
        }
        r = await client._http.post("/api/projects", json=payload)  # noqa: SLF001
        r.raise_for_status()
        data = r.json()
        return data.get("id", project_id)

    # 嵌入式：直接走 repo / Embedded: use repo directly
    from core_engine.db import repositories as repo
    new_proj = await repo.create_project(
        project_id=project_id,
        name=name,
        prompt=prompt,
        template_id=template,
        story=story,
        dimension=dimension,
    )
    return (new_proj or {}).get("id", project_id)
