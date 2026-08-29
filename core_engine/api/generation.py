"""
core_engine.api.generation - 资产生成接口 / Asset Generation API

中文：提供手动图片生成与资产需求预览接口。
     资产需求预览调用 PromptPipeline（Pass 1）分析故事线，返回所需资产清单，
     不实际生成资产，供前端在生成前确认。
English: Provides manual image generation and asset requirement preview endpoints.
         The preview endpoint calls PromptPipeline (Pass 1) to analyze the storyline and
         returns the required asset list without actually generating assets, for frontend
         confirmation before generation.

接口 / Endpoints:
    POST /api/generation/image                手动图片生成 / Manual image generation
    POST /api/generation/preview-requirements 资产需求预览（Pass 1，不生成）/ Requirement preview (Pass 1, no generation)
"""

import logging
from typing import Any

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, Field

from ..services.prompt_pipeline import get_prompt_pipeline
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/generation", tags=["generation"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class GenerateImageRequest(BaseModel):
    """手动图片生成请求 / Manual image generation request

    Attributes:
        prompt: 图片生成提示词 / Image generation prompt
        name: 资产名称（用于文件名与 asset_id）/ Asset name (filename & asset_id)
        size: 图片尺寸，默认 1024x1024 / Image size, default 1024x1024
    """
    prompt: str = Field(..., min_length=1)
    name: str = Field(..., min_length=1)
    size: str = "1024x1024"


class PreviewRequirementsRequest(BaseModel):
    """资产需求预览请求 / Asset requirement preview request

    Attributes:
        story: 故事线文本 / Storyline text
        template_id: 模板 ID（可选）/ Template ID (optional)
        dimension: 维度 "2d"/"3d"，默认 "3d" / Dimension, default "3d"
    """
    story: str = Field(..., min_length=1)
    template_id: str | None = None
    dimension: str = "3d"


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.post("/image", summary="手动图片生成 / Manual image generation")
async def generate_image(req: GenerateImageRequest, request: Request) -> dict[str, Any]:
    """手动触发图片生成 / Manually trigger image generation

    中文：调用 image 角色的 LLM Provider 生成图片，保存为 PNG 并登记到 manifest。
         需先在设置中配置 image 角色的 Provider（含 API Key 与图片生成模型）。
    English: Calls the image role's LLM provider to generate an image, saves as PNG
             and registers in manifest. Requires configuring the image role's provider
             (API key + image generation model) in settings first.
    """
    from ..services.generation import get_generation_provider

    provider = get_generation_provider("image")
    if not provider:
        raise HTTPException(
            status_code=500,
            detail=error_response("PROVIDER_NOT_FOUND", "图片生成 Provider 未注册 / Image provider not registered"),
        )
    if not provider.is_configured():
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "PROVIDER_NOT_CONFIGURED",
                "图片生成未配置 / Image generation not configured. "
                "请在设置中为 image 角色配置含图片生成能力的 Provider / "
                "Please configure an image-capable provider for the image role in settings",
            ),
        )
    try:
        result = await provider.generate(prompt=req.prompt, name=req.name, size=req.size)
        logger.info(f"图片生成成功 / Image generated: {result.get('asset_id')}")
        return result
    except Exception as e:
        logger.error(f"图片生成失败 / Image generation failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("GENERATION_FAILED", str(e)),
        )


@router.post("/preview-requirements", summary="资产需求预览 / Asset requirement preview")
async def preview_requirements(req: PreviewRequirementsRequest, request: Request) -> dict[str, Any]:
    """预览资产需求（Pass 1，不实际生成）/ Preview asset requirements (Pass 1, no generation)

    中文：调用 PromptPipeline 分析故事线，返回所需资产清单与 @Name 解析表。
         不实际生成资产，供前端在生成前确认。若 Pass 1 失败返回空清单 + 错误信息。
    English: Calls PromptPipeline to analyze the storyline, returns the required asset
             list and @Name resolution table. Does NOT generate assets; for frontend
             confirmation before generation. Returns empty list + error if Pass 1 fails.
    """
    try:
        pipeline = get_prompt_pipeline()
        p1 = await pipeline.build(
            story=req.story,
            project=None,
            template_id=req.template_id,
            dimension=req.dimension,
        )
        return {
            "requirements": p1.get("asset_requirements", []),
            "asset_refs": p1.get("asset_refs", {}),
            "scenes_breakdown": p1.get("scenes_breakdown", []),
        }
    except Exception as e:
        logger.warning(f"资产需求预览失败 / Requirement preview failed: {e}")
        # 不报错，返回空清单 + 错误信息 / No error, return empty list + error message
        return {
            "requirements": [],
            "asset_refs": {},
            "scenes_breakdown": [],
            "error": str(e),
        }
