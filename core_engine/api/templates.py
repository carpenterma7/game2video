"""
core_engine.api.templates - 场景模板接口 / Scene Template API

中文：提供场景模板的列表与详情查询接口。
     模板是预制的 Godot 项目骨架，LLM 在其上填充内容。
English: Provides list and detail endpoints for scene templates.
         Templates are pre-made Godot project skeletons that LLM fills with content.

接口 / Endpoints:
    GET /api/templates          列出所有模板 / List all templates
    GET /api/templates/categories  列出模板分类 / List template categories
    GET /api/templates/{id}     获取模板详情 / Get template detail
    GET /api/templates/{id}/readme  获取模板填充指南 / Get template README
"""

import logging
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request

from ..services.template_manager import get_template_manager
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/templates", tags=["templates"])


@router.get("", summary="列出所有模板 / List all templates")
async def list_templates(
    request: Request,
    category: str | None = Query(None, description="分类过滤 / Category filter"),
) -> dict[str, Any]:
    """列出所有场景模板 / List all scene templates

    中文：返回所有可用模板的元数据列表，支持按分类过滤。
    English: Returns metadata list of all available templates, optional category filter.
    """
    tm = get_template_manager()
    templates = tm.list_templates(category=category)
    # 过滤掉内部字段（_dir）/ Filter out internal fields
    clean = [
        {k: v for k, v in t.items() if not k.startswith("_")}
        for t in templates
    ]
    return {
        "items": clean,
        "total": len(clean),
        "category": category,
    }


@router.get("/categories", summary="列出模板分类 / List template categories")
async def list_categories(request: Request) -> dict[str, Any]:
    """列出所有模板分类 / List all template categories

    中文：返回所有模板的分类列表（education/dataviz/marketing/story 等）。
    English: Returns all template categories (education/dataviz/marketing/story etc.).
    """
    tm = get_template_manager()
    cats = tm.list_categories()
    return {"categories": cats}


@router.get("/{template_id}", summary="获取模板详情 / Get template detail")
async def get_template(template_id: str, request: Request) -> dict[str, Any]:
    """获取模板详情 / Get template detail

    中文：返回模板的完整元数据，含填充点定义。
    English: Returns full template metadata including fill point definitions.
    """
    tm = get_template_manager()
    tpl = tm.get(template_id)
    if not tpl:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"模板不存在 / Template not found: {template_id}"),
        )
    # 过滤内部字段 / Filter internal fields
    return {k: v for k, v in tpl.items() if not k.startswith("_")}


@router.get("/{template_id}/readme", summary="获取模板填充指南 / Get template README")
async def get_template_readme(template_id: str, request: Request) -> dict[str, Any]:
    """获取模板的 README（给 AI 的填充指南）/ Get template README (AI filling guide)

    中文：返回模板的 README.md 内容，描述如何填充 AI_FILL 标记。
    English: Returns template's README.md content, describing how to fill AI_FILL markers.
    """
    tm = get_template_manager()
    tpl = tm.get(template_id)
    if not tpl:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"模板不存在 / Template not found: {template_id}"),
        )
    readme = tm.get_readme(template_id)
    return {"template_id": template_id, "readme": readme}
