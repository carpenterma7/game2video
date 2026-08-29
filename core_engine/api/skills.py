"""
core_engine.api.skills - Skill 管理接口 / Skill Management API

中文：提供 Skill 的查询、创建、更新、删除接口。Skill 是封装 Godot 动作 API 的
     结构化工具，供 LLM 调用。内置 30 个 skill，支持用户自定义 skill CRUD。
English: Provides endpoints for querying, creating, updating, deleting Skills.
         Skills wrap Godot action APIs as structured tools for LLM. 30 builtin
         skills, with custom skill CRUD support.

接口 / Endpoints:
    GET    /api/skills              列出全部 skill（含内置+自定义）/ List all skills
    GET    /api/skills/categories   列出分类 / List categories
    GET    /api/skills/{name}       获取 skill 详情 / Get skill detail
    POST   /api/skills              创建自定义 skill / Create custom skill
    PATCH  /api/skills/{name}       更新自定义 skill / Update custom skill
    DELETE /api/skills/{name}       删除自定义 skill / Delete custom skill
"""

import logging
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel, Field

from ..services.skill_registry import get_skill_registry
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/skills", tags=["skills"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class CreateSkillRequest(BaseModel):
    """创建自定义 Skill 请求 / Create custom skill request

    Attributes:
        name: skill 名称（小写下划线）/ Skill name (lowercase snake_case)
        description: 功能描述 / Description
        category: 分类（scene/character/camera/effect/interaction/timing/text/other）
        parameters: JSON Schema 参数 / JSON Schema parameters
        gdscript_example: GDScript 示例代码 / Example GDScript code
    """
    name: str = Field(..., min_length=1, max_length=100)
    description: str = Field(..., min_length=1)
    category: str = "other"
    parameters: dict | None = None
    gdscript_example: str = ""


class UpdateSkillRequest(BaseModel):
    """更新自定义 Skill 请求 / Update custom skill request"""
    description: str | None = None
    category: str | None = None
    parameters: dict | None = None
    gdscript_example: str | None = None


# ============================================================================
# 辅助函数 / Helpers
# ============================================================================

def _annotate_skill(skill: dict[str, Any]) -> dict[str, Any]:
    """为 skill 添加 is_custom 标记 / Annotate skill with is_custom flag"""
    registry = get_skill_registry()
    skill = dict(skill)
    skill["is_custom"] = registry.is_custom(skill["name"])
    return skill


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.get("", summary="列出全部 Skill / List all skills")
async def list_skills(
    request: Request,
    category: str | None = Query(None, description="分类过滤 / Category filter"),
) -> dict[str, Any]:
    """列出所有 Skill（含内置+自定义）/ List all skills (builtin + custom)

    中文：返回 skill 列表，按分类分组。可选 category 参数过滤。
    English: Returns skill list, grouped by category. Optional category filter.
    """
    registry = get_skill_registry()
    skills = registry.list_skills(category=category)
    skills = [_annotate_skill(s) for s in skills]

    # 按分类分组 / Group by category
    by_category: dict[str, list] = {}
    for s in skills:
        cat = s.get("category", "other")
        by_category.setdefault(cat, []).append(s)

    return {
        "skills": skills,
        "total": len(skills),
        "by_category": by_category,
    }


@router.get("/categories", summary="列出分类 / List categories")
async def list_categories(request: Request) -> dict[str, Any]:
    """列出所有 Skill 分类 / List all skill categories"""
    registry = get_skill_registry()
    categories = registry.list_categories()
    return {"categories": categories, "total": len(categories)}


@router.get("/{name}", summary="获取 Skill 详情 / Get skill detail")
async def get_skill(name: str, request: Request) -> dict[str, Any]:
    """获取单个 Skill 详情 / Get a single skill detail"""
    registry = get_skill_registry()
    skill = registry.get_skill(name)
    if not skill:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"Skill 不存在 / Skill not found: {name}"),
        )
    return _annotate_skill(skill)


@router.post("", status_code=201, summary="创建自定义 Skill / Create custom skill")
async def create_skill(req: CreateSkillRequest, request: Request) -> dict[str, Any]:
    """创建自定义 Skill / Create a custom skill

    中文：创建自定义 skill，写入 core_engine/skills/custom_{name}.json，热重载。
    English: Creates a custom skill, writes to custom_{name}.json, hot-reloads.
    """
    registry = get_skill_registry()
    try:
        skill = registry.add_custom_skill({
            "name": req.name,
            "description": req.description,
            "category": req.category,
            "parameters": req.parameters,
            "gdscript_example": req.gdscript_example,
        })
        logger.info(f"Skill 已创建 / Skill created: {req.name}")
        return _annotate_skill(skill)
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_SKILL", str(e)),
        )


@router.patch("/{name}", summary="更新自定义 Skill / Update custom skill")
async def update_skill(
    name: str,
    req: UpdateSkillRequest,
    request: Request,
) -> dict[str, Any]:
    """更新自定义 Skill / Update a custom skill

    中文：仅允许更新 custom_ 前缀的 skill。字段全可选。
    English: Only allows updating custom_ prefixed skills. All fields optional.
    """
    registry = get_skill_registry()
    # 构造更新 dict（仅非 None 字段）/ Build updates dict (non-None only)
    updates: dict[str, Any] = {}
    if req.description is not None:
        updates["description"] = req.description
    if req.category is not None:
        updates["category"] = req.category
    if req.parameters is not None:
        updates["parameters"] = req.parameters
    if req.gdscript_example is not None:
        updates["gdscript_example"] = req.gdscript_example

    try:
        skill = registry.update_custom_skill(name, updates)
        logger.info(f"Skill 已更新 / Skill updated: {name}")
        return _annotate_skill(skill)
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_SKILL", str(e)),
        )


@router.delete("/{name}", summary="删除自定义 Skill / Delete custom skill")
async def delete_skill(name: str, request: Request) -> dict[str, Any]:
    """删除自定义 Skill / Delete a custom skill

    中文：仅允许删除 custom_ 前缀的 skill，内置 skill 不可删。
    English: Only allows deleting custom_ prefixed skills; builtin skills cannot be deleted.
    """
    registry = get_skill_registry()
    try:
        registry.delete_custom_skill(name)
        logger.info(f"Skill 已删除 / Skill deleted: {name}")
        return {"deleted": True, "name": name}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_SKILL", str(e)),
        )
