"""
core_engine.api.bgm - BGM 背景音乐管理接口 / BGM Management API

中文：提供 BGM 背景音乐的列表、导入、删除、文件流接口。
     内置 BGM 不可删除，自定义 BGM 可导入和删除。
English: Provides BGM list, import, delete, and file streaming endpoints.
         Built-in BGM cannot be deleted; custom BGM can be imported and deleted.

接口 / Endpoints:
    GET    /api/bgm                列出 BGM / List BGM
    GET    /api/bgm/categories     列出分类 / List categories
    GET    /api/bgm/{bgm_id}       获取 BGM 详情 / Get BGM detail
    GET    /api/bgm/{bgm_id}/file  流式获取 BGM 音频文件 / Stream BGM audio file
    POST   /api/bgm/custom         导入自定义 BGM / Import custom BGM
    POST   /api/bgm/upload         上传 BGM 文件 / Upload BGM file (multipart)
    DELETE /api/bgm/{bgm_id}       删除自定义 BGM / Delete custom BGM
"""

import logging
import os
import tempfile
from pathlib import Path
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request, UploadFile, File, Form
from fastapi.responses import FileResponse

from ..services.bgm_manager import get_bgm_manager, SUPPORTED_AUDIO_FORMATS
from .middleware import error_response, get_lang

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/bgm", tags=["bgm"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

from pydantic import BaseModel, Field


class ImportBgmRequest(BaseModel):
    """导入自定义 BGM 请求 / Import custom BGM request

    Attributes:
        source_path: 源文件路径 / Source file path
        name: 显示名称（可选）/ Display name (optional)
        category: 分类 / Category
        description: 描述 / Description
    """
    source_path: str = Field(..., description="源文件路径 / Source file path")
    name: str | None = Field(None, description="显示名称 / Display name")
    category: str = Field("general", description="分类 / Category")
    description: str = Field("", description="描述 / Description")


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.get("", summary="列出 BGM / List BGM")
async def list_bgm(
    request: Request,
    source: str = Query("all", description="来源：all/builtin/custom / Source filter"),
    category: str | None = Query(None, description="分类过滤 / Category filter"),
) -> dict[str, Any]:
    """列出 BGM / List BGM

    中文：返回 BGM 列表，可按来源和分类筛选。
    English: Returns BGM list, filterable by source and category.
    """
    mgr = get_bgm_manager()
    items = mgr.list_bgm(source=source, category=category)
    return {
        "items": items,
        "total": len(items),
        "source": source,
        "category": category,
    }


@router.get("/categories", summary="列出 BGM 分类 / List BGM categories")
async def list_bgm_categories(request: Request) -> dict[str, Any]:
    """列出所有 BGM 分类 / List all BGM categories

    中文：返回 BGM 库中出现的所有分类。
    English: Returns all categories present in the BGM library.
    """
    mgr = get_bgm_manager()
    cats = mgr.get_categories()
    return {"categories": cats}


@router.get("/{bgm_id}", summary="获取 BGM 详情 / Get BGM detail")
async def get_bgm(bgm_id: str, request: Request) -> dict[str, Any]:
    """获取 BGM 详情 / Get BGM by ID

    中文：返回指定 BGM 的完整元数据。
    English: Returns full metadata of the specified BGM.
    """
    mgr = get_bgm_manager()
    bgm = mgr.get_bgm_by_id(bgm_id)
    if not bgm:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"BGM 不存在 / BGM not found: {bgm_id}"),
        )
    return bgm


@router.get("/{bgm_id}/file", summary="流式获取 BGM 音频 / Stream BGM audio file")
async def get_bgm_file(bgm_id: str, request: Request):
    """流式获取 BGM 音频文件 / Stream BGM audio file

    中文：返回 BGM 音频文件，供前端 <audio> 标签预览播放。
    English: Returns BGM audio file for frontend <audio> preview playback.
    """
    mgr = get_bgm_manager()
    path = mgr.get_bgm_path(bgm_id)
    if not path:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"BGM 文件不存在 / BGM file not found: {bgm_id}"),
        )
    # 根据扩展名设置 media_type / Set media_type based on extension
    ext = Path(path).suffix.lower()
    media_type_map = {
        ".mp3": "audio/mpeg",
        ".wav": "audio/wav",
        ".ogg": "audio/ogg",
        ".m4a": "audio/mp4",
        ".aac": "audio/aac",
        ".flac": "audio/flac",
        ".opus": "audio/opus",
    }
    media_type = media_type_map.get(ext, "audio/mpeg")
    return FileResponse(path, media_type=media_type, filename=Path(path).name)


@router.post("/custom", summary="导入自定义 BGM / Import custom BGM")
async def import_custom_bgm(
    body: ImportBgmRequest,
    request: Request,
) -> dict[str, Any]:
    """导入自定义 BGM / Import custom BGM

    中文：将外部音频文件复制到自定义 BGM 目录。
         安全校验：源文件必须在 BGM 目录外，格式必须为支持的音频格式。
    English: Copies external audio file to custom BGM directory.
             Security: source must be outside BGM dirs, format must be supported.
    """
    mgr = get_bgm_manager()
    src = Path(body.source_path)
    if not src.is_file():
        raise HTTPException(
            status_code=404,
            detail=error_response(
                "NOT_FOUND",
                f"源文件不存在 / Source file not found: {body.source_path}",
            ),
        )
    try:
        entry = mgr.add_custom_bgm(
            source_path=body.source_path,
            name=body.name,
            category=body.category,
            description=body.description,
        )
        return {"bgm": entry, "success": True}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_SOURCE", str(e)),
        )
    except Exception as e:
        logger.exception(f"导入自定义 BGM 失败 / Import custom BGM failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("IMPORT_FAILED", f"导入失败 / Import failed: {e}"),
        )


@router.post("/upload", summary="上传 BGM 文件 / Upload BGM file")
async def upload_bgm_file(
    request: Request,
    file: UploadFile = File(..., description="BGM 音频文件 / BGM audio file"),
    name: str | None = Form(None, description="显示名称 / Display name"),
    category: str = Form("general", description="分类 / Category"),
    description: str = Form("", description="描述 / Description"),
) -> dict[str, Any]:
    """上传 BGM 文件 / Upload BGM file

    中文：接收前端上传的音频文件，保存到自定义 BGM 目录。
         支持 multipart/form-data 上传。
    English: Receives uploaded audio file, saves to custom BGM directory.
             Supports multipart/form-data upload.
    """
    # 验证文件格式 / Validate file format
    filename = file.filename or "uploaded_bgm.mp3"
    ext = Path(filename).suffix.lower()
    if ext not in SUPPORTED_AUDIO_FORMATS:
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "INVALID_FORMAT",
                f"不支持的音频格式 / Unsupported format: {ext}. "
                f"支持 / Supported: {', '.join(sorted(SUPPORTED_AUDIO_FORMATS))}",
            ),
        )

    # 保存到临时文件再导入 / Save to temp file then import
    mgr = get_bgm_manager()
    tmp_path: str | None = None
    try:
        # 创建临时文件 / Create temp file
        tmp_fd, tmp_path = tempfile.mkstemp(suffix=ext, prefix="bgm_upload_")
        os.close(tmp_fd)

        # 写入上传内容 / Write uploaded content
        content = await file.read()
        with open(tmp_path, "wb") as f:
            f.write(content)

        # 导入 / Import
        entry = mgr.add_custom_bgm(
            source_path=tmp_path,
            name=name or Path(filename).stem,
            category=category,
            description=description,
        )
        return {"bgm": entry, "success": True}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_SOURCE", str(e)),
        )
    except Exception as e:
        logger.exception(f"上传 BGM 失败 / Upload BGM failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("UPLOAD_FAILED", f"上传失败 / Upload failed: {e}"),
        )
    finally:
        # 清理临时文件 / Cleanup temp file
        if tmp_path and os.path.exists(tmp_path):
            try:
                os.unlink(tmp_path)
            except OSError:
                pass


@router.delete("/{bgm_id}", summary="删除自定义 BGM / Delete custom BGM")
async def delete_bgm(bgm_id: str, request: Request) -> dict[str, Any]:
    """删除自定义 BGM / Delete custom BGM

    中文：仅自定义 BGM 可删除，内置 BGM 不可删。
    English: Only custom BGM can be deleted; built-in BGM cannot.
    """
    mgr = get_bgm_manager()
    try:
        mgr.remove_bgm(bgm_id)
        return {"success": True, "bgm_id": bgm_id}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("DELETE_FAILED", str(e)),
        )
