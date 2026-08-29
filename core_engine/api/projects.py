"""
core_engine.api.projects - 项目 CRUD 接口 / Project CRUD API

中文：提供项目的创建、查询、更新、删除 REST 接口。
     项目是用户需求（prompt）的容器，一个项目可有多次渲染。
English: Provides REST endpoints for project create/read/update/delete.
         A project is a container for a user prompt; one project can have multiple renders.

接口 / Endpoints:
    POST   /api/projects          创建项目 / Create project
    GET    /api/projects          分页列出项目 / List projects (paginated)
    GET    /api/projects/{id}     获取项目详情 / Get project detail
    PATCH  /api/projects/{id}     更新项目 / Update project
    DELETE /api/projects/{id}     删除项目 / Delete project
    GET    /api/projects/{id}/renders  列出项目的渲染任务 / List renders of a project
"""

import json
import logging
import uuid
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request

from ..db import repositories as repo
from .middleware import error_response, get_lang

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/projects", tags=["projects"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

from pydantic import BaseModel, Field


class CreateProjectRequest(BaseModel):
    """创建项目请求 / Create project request

    中文：创建项目时可携带故事线、维度、LLM 角色映射等 Studio 工作台字段。
    English: Can carry Studio fields like storyline, dimension, LLM roles when creating.

    Attributes:
        name: 项目名称 / Project name
        prompt: 用户需求描述 / User requirement prompt
        template_id: 模板 ID（可选）/ Template ID (optional)
        story: 故事线文本（可选）/ Storyline text (optional)
        dimension: 维度 "2d"/"3d"，默认 "3d" / Dimension, default "3d"
        llm_roles: 项目级 LLM 角色映射 / Project-level LLM role mapping
        skill_config: 技能配置 / Skill config
        asset_config: 资产生成配置 / Asset generation config
    """
    name: str = Field(..., min_length=1, max_length=200)
    prompt: str = Field(..., min_length=1)
    template_id: str | None = None
    # Studio 工作台新字段 / Studio new fields
    story: str | None = None
    dimension: str = "3d"
    llm_roles: dict[str, str] | None = None
    skill_config: dict[str, Any] | None = None
    asset_config: dict[str, Any] | None = None
    story_options: dict[str, Any] | None = None


class UpdateProjectRequest(BaseModel):
    """更新项目请求 / Update project request

    所有字段可选，仅更新提供的字段 / All fields optional, only updates provided ones.

    Attributes:
        name: 项目名称 / Project name
        status: 项目状态 / Project status
        content_graph: 内容图谱 JSON 字符串（旁白编辑器写回）/ Content graph JSON string
        prompt: 用户需求描述 / User requirement prompt
        template_id: 模板 ID / Template ID
        story: 故事线文本 / Storyline text
        dimension: 维度 "2d"/"3d" / Dimension
        llm_roles: 项目级 LLM 角色映射 / Project-level LLM role mapping
        skill_config: 技能配置 / Skill config
        asset_config: 资产生成配置 / Asset generation config
        generated_code: 预生成代码 JSON 字符串 / Pre-generated code JSON string
        story_options: 故事生成选项（场景数/时长/风格等）/ Story generation options
    """
    name: str | None = None
    status: str | None = None
    content_graph: str | None = None
    # Studio 工作台新字段 / Studio new fields
    prompt: str | None = None
    template_id: str | None = None
    story: str | None = None
    dimension: str | None = None
    llm_roles: dict[str, str] | None = None
    skill_config: dict[str, Any] | None = None
    asset_config: dict[str, Any] | None = None
    generated_code: str | None = None
    story_options: dict[str, Any] | None = None


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.post("", status_code=201, summary="创建项目 / Create project")
async def create_project(req: CreateProjectRequest, request: Request) -> dict[str, Any]:
    """创建一个新项目 / Create a new project

    中文：根据用户需求创建项目记录，返回项目 ID 与元数据。
    English: Creates a project record from user requirement, returns ID and metadata.
    """
    lang = get_lang(request)
    project_id = str(uuid.uuid4())

    try:
        project = await repo.create_project(
            project_id=project_id,
            name=req.name,
            prompt=req.prompt,
            template_id=req.template_id,
            story=req.story,
            dimension=req.dimension,
            llm_roles=json.dumps(req.llm_roles, ensure_ascii=False) if req.llm_roles else None,
            skill_config=json.dumps(req.skill_config, ensure_ascii=False) if req.skill_config else None,
            asset_config=json.dumps(req.asset_config, ensure_ascii=False) if req.asset_config else None,
            story_options=json.dumps(req.story_options, ensure_ascii=False) if req.story_options else None,
        )
        logger.info(f"项目已创建 / Project created: {project_id} ({req.name})")
        return project
    except Exception as e:
        logger.error(f"创建项目失败 / Create project failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("INTERNAL_ERROR", str(e)),
        )


@router.get("", summary="分页列出项目 / List projects")
async def list_projects(
    request: Request,
    page: int = Query(1, ge=1, description="页码 / Page number"),
    page_size: int = Query(20, ge=1, le=100, description="每页数量 / Page size"),
) -> dict[str, Any]:
    """分页查询项目列表 / Paginated project list

    中文：按创建时间倒序返回项目列表，含分页信息。
    English: Returns projects sorted by creation time desc, with pagination info.
    """
    try:
        items, total = await repo.list_projects(page=page, page_size=page_size)
        return {
            "items": items,
            "total": total,
            "page": page,
            "page_size": page_size,
        }
    except Exception as e:
        logger.error(f"列出项目失败 / List projects failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("INTERNAL_ERROR", str(e)),
        )


@router.get("/{project_id}", summary="获取项目详情 / Get project detail")
async def get_project(project_id: str, request: Request) -> dict[str, Any]:
    """获取项目详情 / Get project detail

    中文：返回项目的完整元数据，含 prompt、模板、状态等。
    English: Returns full project metadata including prompt, template, status.
    """
    project = await repo.get_project(project_id)
    if not project:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )
    return project


@router.patch("/{project_id}", summary="更新项目 / Update project")
async def update_project(
    project_id: str,
    req: UpdateProjectRequest,
    request: Request,
) -> dict[str, Any]:
    """更新项目字段 / Update project fields

    中文：仅更新提供的字段（name/status），未提供的字段保持不变。
    English: Only updates provided fields (name/status), others unchanged.
    """
    # 先检查是否存在 / Check existence first
    existing = await repo.get_project(project_id)
    if not existing:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )

    # 构造更新参数（仅传非 None 字段，dict 字段需 json.dumps）
    # Build update kwargs (only non-None; dict fields need json.dumps)
    update_kwargs: dict[str, Any] = {}
    if req.name is not None:
        update_kwargs["name"] = req.name
    if req.status is not None:
        update_kwargs["status"] = req.status
    if req.content_graph is not None:
        update_kwargs["content_graph"] = req.content_graph
    if req.prompt is not None:
        update_kwargs["prompt"] = req.prompt
    if req.template_id is not None:
        update_kwargs["template_id"] = req.template_id
    if req.story is not None:
        update_kwargs["story"] = req.story
    if req.dimension is not None:
        update_kwargs["dimension"] = req.dimension
    if req.llm_roles is not None:
        update_kwargs["llm_roles"] = json.dumps(req.llm_roles, ensure_ascii=False)
    if req.skill_config is not None:
        update_kwargs["skill_config"] = json.dumps(req.skill_config, ensure_ascii=False)
    if req.asset_config is not None:
        update_kwargs["asset_config"] = json.dumps(req.asset_config, ensure_ascii=False)
    if req.generated_code is not None:
        update_kwargs["generated_code"] = req.generated_code
    if req.story_options is not None:
        update_kwargs["story_options"] = json.dumps(req.story_options, ensure_ascii=False)

    updated = await repo.update_project(project_id, **update_kwargs)
    if not updated:
        raise HTTPException(
            status_code=500,
            detail=error_response("INTERNAL_ERROR", "更新失败 / Update failed"),
        )

    # 返回更新后的项目 / Return updated project
    return await repo.get_project(project_id)


@router.delete("/{project_id}", summary="删除项目 / Delete project")
async def delete_project(project_id: str, request: Request) -> dict[str, Any]:
    """删除项目（级联删除渲染任务）/ Delete project (cascades to renders)

    中文：删除项目记录，关联的渲染任务也会被级联删除。
    English: Deletes project record; associated renders are also cascade-deleted.
    """
    existing = await repo.get_project(project_id)
    if not existing:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )

    await repo.delete_project(project_id)
    logger.info(f"项目已删除 / Project deleted: {project_id}")
    return {"deleted": True, "id": project_id}


@router.post("/{project_id}/copy", status_code=201, summary="复制项目 / Copy project")
async def copy_project(project_id: str, request: Request) -> dict[str, Any]:
    """复制项目（仅配置）/ Copy project (config only)

    中文：复制源项目的所有配置字段（prompt/story/dimension/llm_roles/skill_config/
         asset_config/template_id），不复制渲染任务和生成结果。
         新项目名称根据语言添加"副本"或"(copy)"后缀。
    English: Copies all config fields from source project (prompt/story/dimension/
             llm_roles/skill_config/asset_config/template_id), excluding renders and results.
             New name gets "副本" or "(copy)" suffix based on language.
    """
    lang = get_lang(request)
    # 检查源项目是否存在 / Check source project exists
    source = await repo.get_project(project_id)
    if not source:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )

    # 生成新名称 / Generate new name
    source_name = source.get("name", "")
    suffix = " 副本" if lang.startswith("zh") else " (copy)"
    new_name = f"{source_name}{suffix}"

    # 创建副本 / Create copy
    new_project_id = str(uuid.uuid4())
    new_project = await repo.copy_project(project_id, new_project_id, new_name)
    if not new_project:
        raise HTTPException(
            status_code=500,
            detail=error_response("INTERNAL_ERROR", "复制项目失败 / Copy project failed"),
        )

    logger.info(f"项目已复制 / Project copied: {project_id} → {new_project_id} ({new_name})")
    return new_project


@router.get("/{project_id}/renders", summary="列出项目的渲染任务 / List renders of a project")
async def list_project_renders(
    project_id: str,
    request: Request,
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
) -> dict[str, Any]:
    """列出指定项目的所有渲染任务 / List all renders of a project

    中文：按创建时间倒序返回该项目下的渲染任务列表。
    English: Returns renders under the project, sorted by creation time desc.
    """
    existing = await repo.get_project(project_id)
    if not existing:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )

    items, total = await repo.list_renders(project_id=project_id, page=page, page_size=page_size)
    return {
        "items": items,
        "total": total,
        "page": page,
        "page_size": page_size,
    }
