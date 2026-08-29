"""
core_engine.db.repositories - 数据访问层 / Data Access Layer

为 projects / renders / cost_logs / llm_calls 表提供 CRUD 操作。
Provides CRUD operations for projects / renders / cost_logs / llm_calls tables.

设计要点 / Design notes:
    - 全部异步，与 aiosqlite 集成 / Fully async, integrates with aiosqlite
    - 返回 dict 而非 ORM 对象，轻量无依赖 / Returns dicts, lightweight
    - log_llm_call 作为 CostTrackingProxy 的回调，自动记账
      log_llm_call serves as CostTrackingProxy callback, auto-records cost
    - 分页查询统一用 limit/offset / Pagination via limit/offset
"""

import json
import logging
from typing import Any

from .database import execute, fetchone, fetchall, get_db

logger = logging.getLogger(__name__)


# ============================================================================
# Projects / 项目
# ============================================================================

async def create_project(
    project_id: str,
    name: str,
    prompt: str,
    template_id: str | None = None,
    story: str | None = None,
    dimension: str | None = None,
    llm_roles: str | None = None,
    skill_config: str | None = None,
    asset_config: str | None = None,
    story_options: str | None = None,
) -> dict[str, Any]:
    """创建项目 / Create a project

    中文：创建项目记录，支持创作工作台新增字段（故事线、维度、LLM 角色、技能配置、资产配置、故事选项）。
    English: Creates a project record, supporting new Studio fields
             (story, dimension, llm_roles, skill_config, asset_config, story_options).

    Args:
        project_id: 项目 UUID / Project UUID
        name: 项目名称 / Project name
        prompt: 用户需求 / User prompt
        template_id: 模板 ID / Template ID
        story: 故事线（文本/markdown/JSON 字符串）/ Storyline (text/markdown/JSON string)
        dimension: 维度 "2d"/"3d" / Dimension
        llm_roles: 多 LLM 角色映射 JSON 字符串 / Multi-LLM roles mapping JSON string
        skill_config: 技能配置 JSON 字符串 / Skill config JSON string
        asset_config: 资产生成配置 JSON 字符串 / Asset generation config JSON string
        story_options: 故事生成选项 JSON 字符串 / Story generation options JSON string

    Returns:
        创建的项目 dict / Created project dict
    """
    await execute(
        "INSERT INTO projects (id, name, prompt, template_id, status, story, dimension, llm_roles, skill_config, asset_config, story_options) "
        "VALUES (?, ?, ?, ?, 'draft', ?, ?, ?, ?, ?, ?)",
        (project_id, name, prompt, template_id, story, dimension, llm_roles, skill_config, asset_config, story_options),
    )
    return await get_project(project_id)  # type: ignore[return-value]


async def get_project(project_id: str) -> dict[str, Any] | None:
    """获取项目详情 / Get project by ID"""
    return await fetchone("SELECT * FROM projects WHERE id = ?", (project_id,))


async def update_project(
    project_id: str,
    *,
    name: str | None = None,
    content_graph: str | None = None,
    code_path: str | None = None,
    status: str | None = None,
    story: str | None = None,
    dimension: str | None = None,
    llm_roles: str | None = None,
    skill_config: str | None = None,
    asset_config: str | None = None,
    prompt: str | None = None,
    template_id: str | None = None,
    generated_code: str | None = None,
    story_options: str | None = None,
) -> bool:
    """更新项目字段 / Update project fields

    中文：仅更新提供的字段，未提供的字段保持不变。新增创作工作台字段。
         generated_code 存储 {content_graph, files} JSON 字符串，由"生成驱动代码"面板产出。
         story_options 存储故事生成选项 JSON（场景数、时长、风格等）。
    English: Only updates provided fields, others unchanged. Added Studio fields.
             generated_code stores {content_graph, files} JSON string, produced by
             the "Generate Driver Code" panel.
             story_options stores story generation options JSON (scene count, duration, style, etc.).

    Args:
        project_id: 项目 ID / Project ID
        name/content_graph/code_path/status: 原有字段 / Original fields
        story/dimension/llm_roles/skill_config/asset_config: 创作工作台新字段 / Studio new fields
        prompt/template_id: 需求与模板 / Prompt and template
        generated_code: 预生成代码 JSON 字符串 / Pre-generated code JSON string
        story_options: 故事生成选项 JSON 字符串 / Story generation options JSON string

    Returns:
        是否更新成功（行数>0）/ Whether updated (rows > 0)
    """
    sets: list[str] = []
    params: list[Any] = []
    if name is not None:
        sets.append("name = ?")
        params.append(name)
    if content_graph is not None:
        sets.append("content_graph = ?")
        params.append(content_graph)
    if code_path is not None:
        sets.append("code_path = ?")
        params.append(code_path)
    if status is not None:
        sets.append("status = ?")
        params.append(status)
    if story is not None:
        sets.append("story = ?")
        params.append(story)
    if dimension is not None:
        sets.append("dimension = ?")
        params.append(dimension)
    if llm_roles is not None:
        sets.append("llm_roles = ?")
        params.append(llm_roles)
    if skill_config is not None:
        sets.append("skill_config = ?")
        params.append(skill_config)
    if asset_config is not None:
        sets.append("asset_config = ?")
        params.append(asset_config)
    if prompt is not None:
        sets.append("prompt = ?")
        params.append(prompt)
    if template_id is not None:
        sets.append("template_id = ?")
        params.append(template_id)
    if generated_code is not None:
        sets.append("generated_code = ?")
        params.append(generated_code)
    if story_options is not None:
        sets.append("story_options = ?")
        params.append(story_options)
    if not sets:
        return False
    sets.append("updated_at = datetime('now')")
    params.append(project_id)
    sql = f"UPDATE projects SET {', '.join(sets)} WHERE id = ?"
    rows = await execute(sql, tuple(params))
    return rows > 0


async def list_projects(
    page: int = 1,
    page_size: int = 20,
) -> tuple[list[dict[str, Any]], int]:
    """分页查询项目列表 / Paginated project list

    Args:
        page: 页码（从1开始）/ Page number (1-based)
        page_size: 每页数量 / Page size

    Returns:
        (项目列表, 总数) / (project list, total count)
    """
    offset = (page - 1) * page_size
    items = await fetchall(
        "SELECT * FROM projects ORDER BY created_at DESC LIMIT ? OFFSET ?",
        (page_size, offset),
    )
    total_row = await fetchone("SELECT COUNT(*) AS c FROM projects")
    total = total_row["c"] if total_row else 0
    return items, total


async def delete_project(project_id: str) -> bool:
    """删除项目（级联删除渲染任务）/ Delete project (cascades to renders)

    Args:
        project_id: 项目 ID / Project ID

    Returns:
        是否删除成功 / Whether deleted
    """
    rows = await execute("DELETE FROM projects WHERE id = ?", (project_id,))
    return rows > 0


async def copy_project(
    source_project_id: str,
    new_project_id: str,
    new_name: str,
) -> dict[str, Any] | None:
    """复制项目（仅配置，不复制渲染任务与生成结果）/ Copy project (config only, no renders/results)

    中文：复制源项目的所有配置字段（name/prompt/template_id/story/dimension/
         llm_roles/skill_config/asset_config/story_options），不复制 content_graph/code_path/
         generated_code/renders（这些是执行结果）。
    English: Copies all config fields from source project (name/prompt/template_id/
             story/dimension/llm_roles/skill_config/asset_config/story_options), excluding
             content_graph/code_path/generated_code/renders (execution results).

    Args:
        source_project_id: 源项目 ID / Source project ID
        new_project_id: 新项目 UUID / New project UUID
        new_name: 新项目名称 / New project name

    Returns:
        新创建的项目 dict，源项目不存在则返回 None / New project dict, None if source not found
    """
    source = await get_project(source_project_id)
    if not source:
        return None
    await execute(
        "INSERT INTO projects (id, name, prompt, template_id, status, story, dimension, "
        "llm_roles, skill_config, asset_config, story_options) "
        "VALUES (?, ?, ?, ?, 'draft', ?, ?, ?, ?, ?, ?)",
        (
            new_project_id,
            new_name,
            source.get("prompt", ""),
            source.get("template_id"),
            source.get("story"),
            source.get("dimension", "3d"),
            source.get("llm_roles"),
            source.get("skill_config"),
            source.get("asset_config"),
            source.get("story_options"),
        ),
    )
    return await get_project(new_project_id)


# ============================================================================
# Renders / 渲染任务
# ============================================================================

async def create_render(
    render_id: str,
    project_id: str,
    output_modes: str,
    resolution: str = "1080p",
    fps: int = 30,
) -> dict[str, Any]:
    """创建渲染任务 / Create a render task

    Args:
        render_id: 渲染 UUID / Render UUID
        project_id: 关联项目 ID / Associated project ID
        output_modes: 输出模式（"video,game"）/ Output modes
        resolution: 分辨率 / Resolution
        fps: 帧率 / FPS

    Returns:
        创建的渲染任务 dict / Created render dict
    """
    await execute(
        "INSERT INTO renders (id, project_id, output_modes, resolution, fps, status) "
        "VALUES (?, ?, ?, ?, ?, 'queued')",
        (render_id, project_id, output_modes, resolution, fps),
    )
    return await get_render(render_id)  # type: ignore[return-value]


async def get_render(render_id: str) -> dict[str, Any] | None:
    """获取渲染任务 / Get render by ID"""
    return await fetchone("SELECT * FROM renders WHERE id = ?", (render_id,))


async def update_render(
    render_id: str,
    *,
    status: str | None = None,
    stage: str | None = None,
    progress: float | None = None,
    video_path: str | None = None,
    game_path: str | None = None,
    play_url: str | None = None,
    cost_cny: float | None = None,
    token_input: int | None = None,
    token_output: int | None = None,
    error_log: str | None = None,
    repair_attempts: int | None = None,
    completed_at: str | None = None,
) -> bool:
    """更新渲染任务字段 / Update render fields

    任何字段为 None 则跳过。Any field None is skipped.
    """
    fields = {
        "status": status, "stage": stage, "progress": progress,
        "video_path": video_path, "game_path": game_path, "play_url": play_url,
        "cost_cny": cost_cny, "token_input": token_input, "token_output": token_output,
        "error_log": error_log, "repair_attempts": repair_attempts,
        "completed_at": completed_at,
    }
    sets: list[str] = []
    params: list[Any] = []
    for k, v in fields.items():
        if v is not None:
            sets.append(f"{k} = ?")
            params.append(v)
    if not sets:
        return False
    params.append(render_id)
    sql = f"UPDATE renders SET {', '.join(sets)} WHERE id = ?"
    rows = await execute(sql, tuple(params))
    return rows > 0


async def list_renders(
    project_id: str | None = None,
    status: str | None = None,
    page: int = 1,
    page_size: int = 20,
) -> tuple[list[dict[str, Any]], int]:
    """分页查询渲染任务 / Paginated render list

    Args:
        project_id: 可选项目过滤 / Optional project filter
        status: 可选状态过滤 / Optional status filter
        page/page_size: 分页 / Pagination

    Returns:
        (渲染列表, 总数) / (render list, total)
    """
    where: list[str] = []
    params: list[Any] = []
    if project_id:
        where.append("project_id = ?")
        params.append(project_id)
    if status:
        where.append("status = ?")
        params.append(status)
    where_clause = ("WHERE " + " AND ".join(where)) if where else ""

    offset = (page - 1) * page_size
    items = await fetchall(
        f"SELECT * FROM renders {where_clause} ORDER BY created_at DESC LIMIT ? OFFSET ?",
        tuple(params + [page_size, offset]),
    )
    total_row = await fetchone(f"SELECT COUNT(*) AS c FROM renders {where_clause}", tuple(params))
    total = total_row["c"] if total_row else 0
    return items, total


# ============================================================================
# LLM 调用日志 / LLM Call Logs
# ============================================================================

async def log_llm_call(
    render_id: str,
    provider: str,
    model: str,
    input_tokens: int,
    output_tokens: int,
    cost_cny: float,
    duration_ms: int,
) -> None:
    """记录一次 LLM 调用 / Log an LLM call

    中文：作为 CostTrackingProxy 的回调函数，每次 LLM 调用后自动记账到数据库。
         插入 llm_calls 记录与累加 renders 成本在同一事务内提交，保证原子性，
         避免并发写入或中途失败导致记账丢失/不一致。
    English: Serves as CostTrackingProxy callback, auto-records each LLM call to DB.
             The llm_calls insert and the renders cost accumulation are committed in a
             single transaction for atomicity, preventing lost/inconsistent records under
             concurrent writes or mid-way failures.

    Args:
        render_id: 关联渲染任务 ID（空字符串=游离调用）/ Associated render ID
        provider: Provider 名称（glm/deepseek/claude/ollama）/ Provider name
        model: 模型名 / Model name
        input_tokens: 输入 token 数 / Input token count
        output_tokens: 输出 token 数 / Output token count
        cost_cny: 成本（元）/ Cost in CNY
        duration_ms: 耗时（毫秒）/ Duration in ms
    """
    rid = render_id if render_id else None
    db = await get_db()
    try:
        await db.execute(
            "INSERT INTO llm_calls "
            "(render_id, provider, model, input_tokens, output_tokens, cost_cny, duration_ms, success) "
            "VALUES (?, ?, ?, ?, ?, ?, ?, 1)",
            (rid, provider, model, input_tokens, output_tokens, cost_cny, duration_ms),
        )
        # 若关联渲染任务，累加成本到 renders 表 / Accumulate cost to renders table if associated
        if rid:
            await db.execute(
                "UPDATE renders SET cost_cny = COALESCE(cost_cny, 0) + ?, "
                "token_input = COALESCE(token_input, 0) + ?, "
                "token_output = COALESCE(token_output, 0) + ? "
                "WHERE id = ?",
                (cost_cny, input_tokens, output_tokens, rid),
            )
        # 单次提交保证两条语句原子性 / Single commit makes both statements atomic
        await db.commit()
    except Exception:
        # 任一语句失败则整体回滚，避免出现孤儿 llm_calls 记录
        # Roll back the whole transaction on any failure to avoid orphan llm_calls rows
        await db.rollback()
        raise


async def get_llm_calls(render_id: str) -> list[dict[str, Any]]:
    """获取渲染任务的所有 LLM 调用记录 / Get all LLM calls for a render"""
    return await fetchall(
        "SELECT * FROM llm_calls WHERE render_id = ? ORDER BY created_at ASC",
        (render_id,),
    )


# ============================================================================
# 成本日志 / Cost Logs
# ============================================================================

async def log_cost(
    render_id: str,
    component: str,
    cost_cny: float,
    detail: dict[str, Any] | None = None,
) -> None:
    """记录组件成本 / Log a component cost

    Args:
        render_id: 渲染任务 ID / Render ID
        component: 组件（llm/render/tts）/ Component (llm/render/tts)
        cost_cny: 成本 / Cost
        detail: 详情 dict（序列化为 JSON）/ Detail dict (serialized to JSON)
    """
    detail_str = json.dumps(detail, ensure_ascii=False) if detail else None
    rid = render_id if render_id else None
    await execute(
        "INSERT INTO cost_logs (render_id, component, cost_cny, detail) VALUES (?, ?, ?, ?)",
        (rid, component, cost_cny, detail_str),
    )


async def get_cost_summary() -> dict[str, Any]:
    """获取成本统计摘要 / Get cost summary

    Returns:
        {total_cost, total_input_tokens, total_output_tokens, total_calls}
    """
    row = await fetchone(
        "SELECT "
        "COALESCE(SUM(cost_cny), 0) AS total_cost, "
        "COALESCE(SUM(input_tokens), 0) AS total_input, "
        "COALESCE(SUM(output_tokens), 0) AS total_output, "
        "COUNT(*) AS total_calls "
        "FROM llm_calls"
    )
    return {
        "total_cost": row["total_cost"] if row else 0.0,
        "total_input_tokens": row["total_input"] if row else 0,
        "total_output_tokens": row["total_output"] if row else 0,
        "total_calls": row["total_calls"] if row else 0,
    }
