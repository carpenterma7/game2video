"""
core_engine.api.distribution - 分发接口（剪映导出 + 平台发布）/ Distribution API

中文：提供视频分发能力：
     1. 导出剪映/CapCut 草稿（让用户在剪映中精修）
     2. 一键发布到短视频平台（引导式发布 + B 站 API 上传）

English: Provides video distribution capabilities:
         1. Export JianYing/CapCut draft for further editing
         2. Publish to short-video platforms (guided or API upload)

接口 / Endpoints:
    POST /api/distribution/jianying/export    导出剪映草稿 / Export JianYing draft
    GET  /api/distribution/platforms           列出支持的平台 / List supported platforms
    POST /api/distribution/publish             构建发布 URL（引导式）/ Build publish URL
    POST /api/distribution/check-compliance    检查视频是否符合平台规格 / Check compliance
"""

import logging
from pathlib import Path
from typing import Any

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, Field

from ..core.paths import get_outputs_dir
from ..db import repositories as repo
from ..services import jianying_exporter, platform_publisher
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/distribution", tags=["distribution"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class JianyingExportRequest(BaseModel):
    """剪映草稿导出请求 / JianYing draft export request"""
    render_id: str = Field(..., description="渲染任务 ID / Render task ID")
    title: str | None = Field(None, description="草稿标题 / Draft title")
    include_audio: bool = Field(True, description="是否包含配音轨道 / Include audio track")
    include_subtitle: bool = Field(True, description="是否包含字幕轨道 / Include text track")


class PublishRequest(BaseModel):
    """平台发布请求 / Platform publish request"""
    platform: str = Field(..., description="平台 ID（douyin/bilibili/youtube/tiktok/wechat/xiaohongshu）")
    render_id: str = Field(..., description="渲染任务 ID / Render task ID")
    title: str | None = Field(None, description="视频标题 / Video title")
    description: str | None = Field(None, description="视频描述 / Video description")
    tags: list[str] | None = Field(None, description="标签列表 / Tag list")


class ComplianceCheckRequest(BaseModel):
    """合规检查请求 / Compliance check request"""
    platform: str = Field(..., description="平台 ID / Platform ID")
    render_id: str = Field(..., description="渲染任务 ID / Render task ID")


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.post("/jianying/export", summary="导出剪映草稿 / Export JianYing draft")
async def export_jianying_draft(
    body: JianyingExportRequest,
    request: Request,
) -> dict[str, Any]:
    """导出为剪映/CapCut 草稿格式 / Export to JianYing/CapCut draft format

    中文：生成 draft_content.json + draft_meta_info.json，用户可在剪映中打开继续编辑。
         草稿包含视频轨道、音频轨道（配音）、字幕轨道（按场景的旁白文本）。

    English: Generates draft_content.json + draft_meta_info.json for further editing in JianYing.
             Draft includes video track, audio track (narration), text track (per-scene narration).
    """
    # 获取渲染结果 / Get render result
    render = await repo.get_render(body.render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {body.render_id}"),
        )

    video_path = render.get("video_path")
    if not video_path or not Path(video_path).exists():
        raise HTTPException(
            status_code=400,
            detail=error_response("NO_VIDEO", "渲染结果无视频文件 / No video file in render result"),
        )

    # 获取 Content Graph / Get Content Graph
    project = await repo.get_project(render.get("project_id", ""))
    graph_data = None
    if project and project.get("content_graph"):
        import json
        try:
            graph_data = json.loads(project["content_graph"])
        except (json.JSONDecodeError, TypeError):
            pass

    if not graph_data:
        # 降级：无 graph 则用最小占位 / Fallback: use minimal placeholder
        from ..schemas.content_graph import ContentGraph, Scene, CameraSpec
        graph = ContentGraph(
            title=body.title or f"game2video-{body.render_id[:8]}",
            scenes=[Scene(id="s1", name="Main", duration=15.0, camera=CameraSpec(mode="orbit"))],
            total_duration=15.0,
        )
    else:
        from ..schemas.content_graph import ContentGraph
        graph = ContentGraph.model_validate(graph_data)

    # 输出目录 / Output dir
    output_dir = get_outputs_dir() / body.render_id / "jianying_draft"
    output_dir.mkdir(parents=True, exist_ok=True)

    # 解析音频/字幕路径 / Resolve audio/subtitle paths
    audio_path = None
    subtitle_path = None
    render_output_dir = get_outputs_dir() / body.render_id
    if body.include_audio:
        for audio_name in ("mixed_audio.mp3", "narration.mp3", "audio.mp3"):
            candidate = render_output_dir / audio_name
            if candidate.exists():
                audio_path = str(candidate)
                break
    if body.include_subtitle:
        for sub_name in ("subtitles.ass", "subtitles.srt"):
            candidate = render_output_dir / sub_name
            if candidate.exists():
                subtitle_path = str(candidate)
                break

    try:
        result = jianying_exporter.export_to_jianying_draft(
            render_id=body.render_id,
            video_path=video_path,
            graph=graph,
            output_dir=output_dir,
            title=body.title,
            audio_path=audio_path if body.include_audio else None,
            subtitle_path=subtitle_path if body.include_subtitle else None,
        )
        return {"success": True, **result}
    except Exception as e:
        logger.exception(f"剪映草稿导出失败 / JianYing export failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("EXPORT_FAILED", f"导出失败 / Export failed: {e}"),
        )


@router.get("/platforms", summary="列出发布平台 / List publishing platforms")
async def list_platforms(request: Request) -> dict[str, Any]:
    """列出所有支持的发布平台 / List all supported publishing platforms

    中文：返回平台规格清单（分辨率/时长/大小限制/是否支持 API 上传）。
    English: Returns platform specs (resolution/duration/size limits/API support).
    """
    return {
        "platforms": platform_publisher.list_platforms(),
        "total": len(platform_publisher.PLATFORMS),
    }


@router.post("/publish", summary="构建发布 URL / Build publish URL")
async def build_publish_url(
    body: PublishRequest,
    request: Request,
) -> dict[str, Any]:
    """构建平台发布 URL（引导式发布）/ Build platform publish URL (guided publishing)

    中文：根据平台规格生成发布页 URL，尽可能预填标题/描述/标签。
         抖音/TikTok 不支持 URL 预填，返回纯 URL。
         B 站/YouTube 等支持 URL 参数预填。

    English: Generate platform publish URL with prefilled title/desc/tags where possible.
    """
    result = platform_publisher.build_publish_url(
        platform_id=body.platform,
        title=body.title,
        description=body.description,
        tags=body.tags,
    )

    if "error" in result:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_PLATFORM", result["error"]),
        )

    return {"success": True, **result}


@router.post("/check-compliance", summary="检查平台合规性 / Check platform compliance")
async def check_compliance(
    body: ComplianceCheckRequest,
    request: Request,
) -> dict[str, Any]:
    """检查视频是否符合平台规格 / Check if video complies with platform spec

    中文：检查时长、文件大小、分辨率是否符合指定平台的限制。
    English: Checks duration, file size, resolution against platform limits.
    """
    render = await repo.get_render(body.render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {body.render_id}"),
        )

    video_path = render.get("video_path")
    if not video_path or not Path(video_path).exists():
        raise HTTPException(
            status_code=400,
            detail=error_response("NO_VIDEO", "无视频文件 / No video file"),
        )

    # 获取视频信息 / Get video info
    file_size_mb = Path(video_path).stat().st_size / (1024 * 1024)
    # 中文：从 content_graph 获取总时长（若无则用 0）
    # English: Get duration from content_graph (fallback 0)
    duration_sec = 0.0
    project = await repo.get_project(render.get("project_id", ""))
    if project and project.get("content_graph"):
        import json
        try:
            graph_data = json.loads(project["content_graph"])
            duration_sec = graph_data.get("total_duration", 0.0)
        except (json.JSONDecodeError, TypeError):
            pass

    result = platform_publisher.check_video_compliance(
        video_path=video_path,
        platform_id=body.platform,
        duration_sec=duration_sec,
        file_size_mb=file_size_mb,
    )
    return result
