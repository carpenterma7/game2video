"""
core_engine.api.tts - TTS 管理 API / TTS Management API

中文：提供 TTS 引擎管理、语音列表、预览、测试等 API 端点。
     支持旁白上传、编辑、重新生成（Phase 4）。
English: Provides TTS engine management, voice listing, preview, testing API endpoints.
         Supports narration upload, edit, regeneration (Phase 4).

端点 / Endpoints:
    GET  /tts/engines           — 列出所有 TTS 引擎 / List all TTS engines
    GET  /tts/voices/{engine}   — 列出引擎的语音 / List voices for an engine
    POST /tts/preview           — TTS 预览 / TTS preview
    POST /tts/test              — 测试 TTS 引擎 / Test TTS engine
    POST /narration/upload      — 上传旁白脚本 / Upload narration script (Phase 4)
    POST /narration/edit        — 编辑旁白文本 / Edit narration text (Phase 4)
    POST /narration/regenerate  — 重新生成旁白 / Regenerate narration (Phase 4)
"""

import base64
import json
import logging
import tempfile
from pathlib import Path

from fastapi import APIRouter, HTTPException, Request, UploadFile, File, Query
from pydantic import BaseModel, Field

from ..core.config import get_config
from ..core.paths import get_tts_models_dir
from ..db import repositories as repo
from ..schemas.content_graph import ContentGraph
from .middleware import error_response
from ..services.download_runner import create_download_task
from ..services.tts import (
    get_tts_engine,
    list_engines,
    get_voices_for_engine,
    voices_to_dict,
    parse_script_file,
    clear_cache as clear_tts_cache,
    generate_scene_narration,
)

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/tts", tags=["tts"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class TTSPreviewRequest(BaseModel):
    """TTS 预览请求 / TTS preview request"""
    text: str = Field(..., description="待合成文本 / Text to synthesize")
    engine: str | None = Field(None, description="引擎名（None 用配置默认）/ Engine name")
    voice: str | None = Field(None, description="语音名 / Voice name")
    rate: str = Field("+0%", description="语速 / Rate")
    pitch: str = Field("+0Hz", description="音调 / Pitch")
    volume: str = Field("+0%", description="音量 / Volume")


class TTSTestRequest(BaseModel):
    """TTS 引擎测试请求 / TTS engine test request"""
    engine: str = Field(..., description="引擎名 / Engine name")


class NarrationEditRequest(BaseModel):
    """旁白编辑请求 / Narration edit request"""
    project_id: str = Field(..., description="项目 ID / Project ID")
    scene_id: str = Field(..., description="场景 ID / Scene ID")
    narration: str = Field(..., description="新的旁白文本 / New narration text")


class NarrationRegenerateRequest(BaseModel):
    """旁白重新生成请求 / Narration regenerate request"""
    project_id: str = Field(..., description="项目 ID / Project ID")
    scene_id: str = Field(..., description="场景 ID / Scene ID")
    prompt: str = Field("", description="额外提示词 / Additional prompt")


# ============================================================================
# 引擎管理端点 / Engine Management Endpoints
# ============================================================================

@router.get("/engines", summary="列出可用 TTS 引擎 / List available TTS engines")
async def get_engines(request: Request) -> dict:
    """返回所有 TTS 引擎及其可用状态 / Return all TTS engines and their availability

    中文：返回所有注册的 TTS 引擎，包括本地/云端、可用状态、是否需要配置。
    English: Returns all registered TTS engines, including local/cloud,
             availability, and configuration needs.
    """
    engines = list_engines()
    return {
        "engines": engines,
        "total": len(engines),
        "current": get_config().tts.engine or "edge_tts",
    }


@router.get("/voices/{engine}", summary="列出引擎的语音 / List voices for an engine")
async def get_voices(
    engine: str,
    lang: str | None = None,
    request: Request = None,
) -> dict:
    """返回指定引擎的可用语音列表 / Return available voices for an engine

    中文：返回指定引擎的语音列表，可按语言过滤。
    English: Returns voice list for specified engine, optionally filtered by language.

    Args:
        engine: 引擎名 / Engine name
        lang: 语言代码（zh/en，None 返回全部）/ Language code
    """
    try:
        voices = await get_voices_for_engine(engine, lang)
        return {
            "voices": voices_to_dict(voices),
            "total": len(voices),
            "engine": engine,
        }
    except Exception as e:
        logger.error(f"获取语音列表失败 / Failed to get voices: {e}")
        raise HTTPException(
            status_code=500,
            detail={
                "code": "TTS_VOICES_ERROR",
                "message": f"获取语音列表失败 / Failed to get voices: {e}",
            },
        )


@router.post("/preview", summary="TTS 预览 / TTS preview")
async def tts_preview(req: TTSPreviewRequest, request: Request) -> dict:
    """生成 TTS 预览音频 / Generate TTS preview audio

    中文：合成短文本音频，返回 base64 编码的音频数据。
    English: Synthesizes short text audio, returns base64-encoded audio data.
    """
    # 清除缓存以应用最新配置 / Clear cache to apply latest config
    clear_tts_cache()

    engine = get_tts_engine(req.engine)
    if not engine.is_available:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "TTS_ENGINE_UNAVAILABLE",
                "message": f"TTS 引擎不可用 / TTS engine unavailable: {req.engine or 'default'}",
            },
        )

    # 生成到临时文件 / Generate to temp file
    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tmp:
        tmp_path = tmp.name

    try:
        result = await engine.synthesize(
            text=req.text,
            output_path=tmp_path,
            voice=req.voice,
            rate=req.rate,
            pitch=req.pitch,
            volume=req.volume,
        )

        # 读取并编码为 base64 / Read and encode as base64
        audio_data = Path(tmp_path).read_bytes()
        audio_b64 = base64.b64encode(audio_data).decode("utf-8")

        return {
            "audio_base64": audio_b64,
            "duration": result.duration,
            "engine": result.engine,
            "voice": result.voice,
        }
    except Exception as e:
        logger.error(f"TTS 预览失败 / TTS preview failed: {e}")
        raise HTTPException(
            status_code=500,
            detail={
                "code": "TTS_PREVIEW_ERROR",
                "message": f"TTS 预览失败 / TTS preview failed: {e}",
            },
        )
    finally:
        # 清理临时文件 / Cleanup temp file
        try:
            Path(tmp_path).unlink(missing_ok=True)
        except Exception:
            pass


@router.post("/test", summary="测试 TTS 引擎 / Test TTS engine")
async def test_engine(req: TTSTestRequest, request: Request) -> dict:
    """测试 TTS 引擎是否正常工作 / Test if TTS engine works

    中文：尝试用指定引擎合成一段短文本，验证引擎是否可用。
    English: Tries synthesizing a short text with specified engine to verify availability.
    """
    clear_tts_cache()
    engine = get_tts_engine(req.engine)

    if not engine.is_available:
        return {
            "success": False,
            "message": f"引擎不可用 / Engine unavailable: {req.engine}（依赖未安装或配置缺失 / deps not installed or config missing）",
            "engine": req.engine,
        }

    # 尝试合成短文本 / Try synthesizing short text
    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tmp:
        tmp_path = tmp.name

    try:
        result = await engine.synthesize(
            text="测试 / Test",
            output_path=tmp_path,
        )
        return {
            "success": True,
            "message": f"引擎测试成功 / Engine test successful: {req.engine}",
            "engine": req.engine,
        }
    except Exception as e:
        return {
            "success": False,
            "message": f"引擎测试失败 / Engine test failed: {e}",
            "engine": req.engine,
        }
    finally:
        try:
            Path(tmp_path).unlink(missing_ok=True)
        except Exception:
            pass


# ============================================================================
# 旁白管理端点（Phase 4）/ Narration Management Endpoints (Phase 4)
# ============================================================================

async def _load_project_graph(project_id: str) -> tuple[dict, ContentGraph]:
    """加载项目并解析 ContentGraph / Load project and parse ContentGraph

    中文：从数据库加载项目，校验 content_graph 非空，解析为 ContentGraph 对象。
         供 /narration/edit、/narration/regenerate、/narration/upload 复用。
    English: Loads project from DB, validates content_graph is non-empty,
             parses into ContentGraph object. Shared by narration endpoints.

    Args:
        project_id: 项目 ID / Project ID

    Returns:
        (项目 dict, ContentGraph 对象) / (project dict, ContentGraph object)

    Raises:
        HTTPException: 项目不存在(404) 或 无内容图谱(400)
                       Project not found(404) or no content graph(400)
    """
    project = await repo.get_project(project_id)
    if not project:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {project_id}"),
        )

    raw_graph = project.get("content_graph")
    if not raw_graph:
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "NO_CONTENT_GRAPH",
                "项目尚无内容图谱，请先生成内容 / No content graph yet, please generate first",
            ),
        )

    try:
        graph = ContentGraph.model_validate(json.loads(raw_graph))
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=error_response(
                "CONTENT_GRAPH_PARSE_ERROR",
                f"内容图谱解析失败 / Content graph parse failed: {e}",
            ),
        )

    return project, graph


@router.post("/narration/upload", summary="上传旁白脚本 / Upload narration script")
async def upload_narration(
    project_id: str,
    file: UploadFile = File(...),
    apply: bool = Query(False, description="是否应用到场景旁白 / Apply to scene narrations"),
    num_scenes: int | None = Query(None, description="场景数量对齐 / Scene count for alignment"),
    request: Request = None,
) -> dict:
    """上传自定义旁白脚本 / Upload custom narration script

    中文：接收 .txt 或 .srt 文件，按场景分段。apply=True 时写入各场景 narration 并保存。
    English: Receives .txt or .srt file, segments by scene. When apply=True,
             writes segments to scene narrations and saves to DB.
    """
    # 读取文件内容 / Read file content
    content = await file.read()
    suffix = Path(file.filename or "").suffix.lower()

    # 保存到临时文件 / Save to temp file
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
        tmp.write(content)
        tmp_path = tmp.name

    try:
        # 解析脚本 / Parse script
        segments = parse_script_file(tmp_path, num_scenes)

        # apply=True：写入场景旁白并保存 / apply=True: write to scenes and save
        if apply:
            project, graph = await _load_project_graph(project_id)
            # 按顺序把 segments 写入各场景 narration / Write segments to scenes in order
            n = min(len(segments), len(graph.scenes))
            for i in range(n):
                if segments[i].strip():
                    graph.scenes[i].narration = segments[i].strip()

            await repo.update_project(
                project_id,
                content_graph=json.dumps(graph.model_dump(), ensure_ascii=False),
            )
            return {
                "success": True,
                "project_id": project_id,
                "segments": segments,
                "count": len(segments),
                "applied": True,
                "message": f"脚本已应用，共 {n} 段写入场景 / Script applied: {n} segments written to scenes",
            }

        # apply=False（默认）：仅返回 segments 供前端预览 / Preview only
        return {
            "success": True,
            "project_id": project_id,
            "segments": segments,
            "count": len(segments),
            "applied": False,
            "message": f"脚本解析成功，共 {len(segments)} 段 / Script parsed: {len(segments)} segments",
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"旁白脚本上传失败 / Narration upload failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("NARRATION_UPLOAD_ERROR", f"旁白脚本上传失败 / Narration upload failed: {e}"),
        )
    finally:
        try:
            Path(tmp_path).unlink(missing_ok=True)
        except Exception:
            pass


@router.post("/narration/edit", summary="编辑旁白文本 / Edit narration text")
async def edit_narration(req: NarrationEditRequest, request: Request) -> dict:
    """保存用户编辑的旁白文本 / Save user-edited narration text

    中文：更新项目 ContentGraph 中指定场景的 narration 字段并写库。
    English: Updates the narration field of a specific scene in project's ContentGraph and saves.
    """
    try:
        project, graph = await _load_project_graph(req.project_id)

        # 查找目标场景 / Find target scene
        target_scene = None
        for s in graph.scenes:
            if s.id == req.scene_id:
                target_scene = s
                break

        if target_scene is None:
            raise HTTPException(
                status_code=404,
                detail=error_response(
                    "SCENE_NOT_FOUND",
                    f"场景不存在 / Scene not found: {req.scene_id}",
                ),
            )

        # 更新旁白文本 / Update narration text
        target_scene.narration = req.narration

        # 保存回数据库 / Save back to DB
        await repo.update_project(
            req.project_id,
            content_graph=json.dumps(graph.model_dump(), ensure_ascii=False),
        )

        return {
            "success": True,
            "project_id": req.project_id,
            "scene_id": req.scene_id,
            "narration": req.narration,
            "message": f"场景 {req.scene_id} 旁白已更新 / Scene {req.scene_id} narration updated",
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"旁白编辑失败 / Narration edit failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("NARRATION_EDIT_ERROR", f"旁白编辑失败 / Narration edit failed: {e}"),
        )


@router.post("/narration/regenerate", summary="重新生成旁白 / Regenerate narration")
async def regenerate_narration(req: NarrationRegenerateRequest, request: Request) -> dict:
    """调用 LLM 重新生成指定场景的旁白 / Call LLM to regenerate narration for a scene

    中文：使用 LLM 为指定场景生成新的旁白文本。不写库，返回文本供前端预览，
         用户确认后通过 /narration/edit 保存（符合「可编辑」设计）。
    English: Uses LLM to generate new narration text for a specified scene.
             Does NOT save to DB; returns text for frontend preview. User confirms
             then saves via /narration/edit (editable design).
    """
    try:
        project, graph = await _load_project_graph(req.project_id)

        # 查找目标场景 / Find target scene
        target_scene = None
        for s in graph.scenes:
            if s.id == req.scene_id:
                target_scene = s
                break

        if target_scene is None:
            raise HTTPException(
                status_code=404,
                detail=error_response(
                    "SCENE_NOT_FOUND",
                    f"场景不存在 / Scene not found: {req.scene_id}",
                ),
            )

        # 获取当前 LLM Provider / Get current LLM provider
        from ..llm.manager import get_provider
        llm = get_provider()

        # 调用 LLM 生成旁白（不写库）/ Call LLM to generate narration (no DB write)
        narration = await generate_scene_narration(
            scene=target_scene,
            project_prompt=project.get("prompt", ""),
            extra_prompt=req.prompt,
            llm=llm,
        )

        return {
            "success": True,
            "project_id": req.project_id,
            "scene_id": req.scene_id,
            "narration": narration,
            "message": f"场景 {req.scene_id} 旁白已生成 / Scene {req.scene_id} narration generated",
        }
    except HTTPException:
        raise
    except Exception as e:
        # LLM 调用失败时返回 success=False（HTTP 200），前端据 success 判断
        # Return success=False (HTTP 200) on LLM failure; frontend checks success
        logger.error(f"旁白重新生成失败 / Narration regenerate failed: {e}")
        return {
            "success": False,
            "project_id": req.project_id,
            "scene_id": req.scene_id,
            "narration": "",
            "message": f"旁白重新生成失败 / Narration regenerate failed: {e}",
        }


# ============================================================================
# TTS 模型下载管理（Phase 5）/ TTS Model Download Management (Phase 5)
# ============================================================================

# Sherpa 模型清单（与 scripts/download_tts_models.py 一致）
# Sherpa model catalog (consistent with scripts/download_tts_models.py)
_SHERPA_VOICE_IDS = ["zh", "en"]


class TTSModelDownloadRequest(BaseModel):
    """TTS 模型下载请求 / TTS model download request"""
    engine: str = Field(..., description="引擎名: sherpa|cosyvoice / Engine name")
    voice_id: str | None = Field(None, description="Sherpa 语音 ID (zh/en)，cosyvoice 忽略 / Sherpa voice ID")
    force: bool = Field(False, description="强制重新下载 / Force re-download")


def _dir_size_mb(path: Path) -> float:
    """计算目录大小（MB）/ Compute directory size in MB"""
    if not path.exists():
        return 0.0
    total = 0
    for f in path.rglob("*"):
        if f.is_file():
            try:
                total += f.stat().st_size
            except OSError:
                pass
    return round(total / (1024 * 1024), 1)


@router.get("/models/status", summary="TTS 模型下载状态 / TTS model status")
async def tts_models_status(request: Request) -> dict:
    """返回各 TTS 引擎模型下载状态 / Return download status of TTS engine models

    中文：扫描 tts_models/ 目录，返回 Sherpa(各语音) 与 CosyVoice 的下载状态、路径、大小。
    English: Scans tts_models/ dir, returns download status, path, size for Sherpa voices & CosyVoice.
    """
    models_dir = get_tts_models_dir()
    sherpa_base = models_dir / "sherpa"
    cosyvoice_dir = models_dir / "cosyvoice"

    models: list[dict] = []

    # Sherpa 各语音模型状态 / Sherpa per-voice model status
    for voice_id in _SHERPA_VOICE_IDS:
        voice_dir = sherpa_base / voice_id
        # 查找 .onnx 与 tokens.txt / Look for .onnx and tokens.txt
        onnx_files = list(voice_dir.glob("*.onnx")) if voice_dir.is_dir() else []
        tokens = voice_dir / "tokens.txt"
        downloaded = bool(onnx_files) and tokens.is_file()
        models.append({
            "engine": "sherpa",
            "voice_id": voice_id,
            "downloaded": downloaded,
            "path": str(voice_dir) if voice_dir.exists() else None,
            "size_mb": _dir_size_mb(voice_dir) if voice_dir.exists() else 0.0,
        })

    # CosyVoice 模型状态 / CosyVoice model status
    cosy_downloaded = False
    if cosyvoice_dir.is_dir():
        cosy_downloaded = (
            any(cosyvoice_dir.glob("*.pt"))
            or any(cosyvoice_dir.glob("*.bin"))
            or any(cosyvoice_dir.glob("*.safetensors"))
        )
    models.append({
        "engine": "cosyvoice",
        "voice_id": None,
        "downloaded": cosy_downloaded,
        "path": str(cosyvoice_dir) if cosyvoice_dir.exists() else None,
        "size_mb": _dir_size_mb(cosyvoice_dir) if cosyvoice_dir.exists() else 0.0,
    })

    return {
        "models": models,
        "total": len(models),
        "models_dir": str(models_dir),
    }


@router.post("/models/download", summary="启动 TTS 模型下载 / Start TTS model download", status_code=202)
async def tts_models_download(req: TTSModelDownloadRequest, request: Request) -> dict:
    """启动 TTS 模型下载任务 / Start a TTS model download task

    中文：通过 download_runner 异步执行 download_tts_models.py 脚本，
         返回 task_id 供前端订阅 SSE 进度。复用现有 /resources/download/{task_id}/events。
    English: Runs download_tts_models.py async via download_runner, returns task_id
             for frontend SSE subscription. Reuses existing /resources/download/{task_id}/events.
    """
    # 校验引擎名 / Validate engine name
    if req.engine not in ("sherpa", "cosyvoice"):
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "INVALID_ENGINE",
                f"不支持的引擎 / Unsupported engine: {req.engine}（支持 sherpa|cosyvoice）",
            ),
        )

    # 构造脚本参数 / Build script args
    args: list[str] = ["--engine", req.engine]
    if req.force:
        args.append("--force")
    # Sherpa 需指定语言 / Sherpa needs language
    if req.engine == "sherpa":
        lang = req.voice_id or "all"
        if lang not in ("zh", "en", "all"):
            raise HTTPException(
                status_code=400,
                detail=error_response(
                    "INVALID_VOICE_ID",
                    f"无效语音 ID / Invalid voice_id: {req.voice_id}（支持 zh|en|all）",
                ),
            )
        args.extend(["--lang", lang])

    # 创建下载任务（复用 download_runner）/ Create download task (reuses download_runner)
    task_id = create_download_task("download_tts_models", args)
    # 下载后清空 TTS 引擎缓存，使新模型被识别 / Clear TTS cache so new model is picked up
    clear_tts_cache()

    return {
        "task_id": task_id,
        "events_url": f"/api/resources/download/{task_id}/events",
        "engine": req.engine,
        "voice_id": req.voice_id,
        "message": f"TTS 模型下载已启动 / TTS model download started: {req.engine}",
    }
