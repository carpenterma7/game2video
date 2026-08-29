"""
core_engine.api.assets - 资产检索接口 / Asset Search API

中文：提供 CC0 资产清单的检索接口，供前端浏览可用资产。
English: Provides search endpoints for the CC0 asset manifest for frontend browsing.

接口 / Endpoints:
    GET /api/assets           关键词检索资产 / Search assets by keyword
    GET /api/assets/{id}      获取资产详情 / Get asset detail
    GET /api/assets/types     列出资产类型 / List asset types
"""

import logging
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request

from ..services.asset_manager import get_asset_manager
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/assets", tags=["assets"])


@router.get("", summary="检索资产 / Search assets")
async def search_assets(
    request: Request,
    q: str = Query("", description="检索关键词 / Search keywords"),
    type: str | None = Query(None, description="资产类型过滤 / Asset type filter"),
    limit: int = Query(20, ge=1, le=200, description="最多返回数量 / Max results"),
) -> dict[str, Any]:
    """关键词检索资产 / Search assets by keyword

    中文：支持中英文关键词检索，返回匹配的资产列表。
         若无关键词，返回所有资产（受 limit 限制）。
    English: Supports Chinese/English keyword search, returns matched assets.
             Without keywords, returns all assets (limited by `limit`).
    """
    am = get_asset_manager()
    results = am.search(q, asset_type=type, limit=limit)
    return {
        "items": results,
        "total": len(results),
        "query": q,
        "type": type,
    }


@router.get("/types", summary="列出资产类型 / List asset types")
async def list_asset_types(request: Request) -> dict[str, Any]:
    """列出所有资产类型 / List all asset types

    中文：返回资产清单中的所有类型（character/environment/prop/audio/texture/procedural）。
    English: Returns all asset types in the manifest.
    """
    am = get_asset_manager()
    all_assets = am.search("", limit=10000)
    types = sorted({a.get("type", "other") for a in all_assets})
    return {"types": types}


@router.get("/{asset_id}", summary="获取资产详情 / Get asset detail")
async def get_asset(asset_id: str, request: Request) -> dict[str, Any]:
    """获取资产详情 / Get asset detail by ID

    中文：返回指定资产的完整元数据。
    English: Returns full metadata of the specified asset.
    """
    am = get_asset_manager()
    asset = am.get(asset_id)
    if not asset:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"资产不存在 / Asset not found: {asset_id}"),
        )
    return asset
