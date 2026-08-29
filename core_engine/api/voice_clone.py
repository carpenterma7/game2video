"""
core_engine.api.voice_clone - 语音克隆接口 / Voice Cloning API

中文：提供零样本语音克隆能力：
     1. 上传参考音频创建克隆音色
     2. 列出/删除克隆音色
     3. 使用克隆音色合成语音
     4. 检测可用的克隆后端

English: Provides zero-shot voice cloning:
         1. Upload reference audio to create cloned voice
         2. List/delete cloned voices
         3. Synthesize with cloned voice
         4. Detect available cloning backend

接口 / Endpoints:
    GET   /api/voice-clone/status          检测克隆后端状态 / Detect cloning backend
    GET   /api/voice-clone/voices           列出克隆音色 / List cloned voices
    POST  /api/voice-clone/voices           上传参考音频 / Upload reference audio
    GET   /api/voice-clone/voices/{id}      获取克隆音色详情 / Get voice details
    DELETE /api/voice-clone/voices/{id}     删除克隆音色 / Delete cloned voice
    POST  /api/voice-clone/synthesize       使用克隆音色合成 / Synthesize with clone
"""

import logging
from pathlib import Path
from typing import Any

from fastapi import APIRouter, HTTPException, Request, UploadFile, File, Form
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field

from ..core.paths import PROJECT_ROOT
from ..services import voice_clone
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/voice-clone", tags=["voice-clone"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class SynthesizeRequest(BaseModel):
    """克隆合成请求 / Clone synthesis request"""
    voice_id: str = Field(..., description="克隆音色 ID / Cloned voice ID")
    text: str = Field(..., description="待合成文本 / Text to synthesize")
    output_path: str | None = Field(None, description="输出路径，None 自动生成 / Output path")


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.get("/status", summary="克隆后端状态 / Cloning backend status")
async def get_clone_status(request: Request) -> dict[str, Any]:
    """检测可用的克隆后端 / Detect available cloning backend

    中文：检测 CosyVoice 2 / XTTS 等克隆后端是否已安装，返回设备与模型路径。
    English: Detects whether CosyVoice 2 / XTTS backend is installed, returns device & model path.
    """
    status = voice_clone.detect_cloning_backend()
    # 附加克隆音色数量 / Append cloned voice count
    voices = voice_clone.list_cloned_voices()
    status["voices_count"] = len(voices)
    return status


@router.get("/voices", summary="列出克隆音色 / List cloned voices")
async def list_voices(request: Request) -> dict[str, Any]:
    """列出所有克隆音色 / List all cloned voices"""
    voices = voice_clone.list_cloned_voices()
    return {
        "voices": voices,
        "total": len(voices),
    }


@router.post("/voices", summary="上传参考音频 / Upload reference audio")
async def upload_voice(
    request: Request,
    file: UploadFile = File(..., description="参考音频文件（5-30s wav/mp3）/ Reference audio"),
    voice_name: str = Form(..., description="音色名称 / Voice name"),
    description: str = Form("", description="描述 / Description"),
) -> dict[str, Any]:
    """上传参考音频创建克隆音色 / Upload reference audio to create cloned voice

    中文：接受音频文件（wav/mp3/flac/ogg/m4a），保存为克隆音色。
         要求：5-30 秒，单说话人，清晰无背景噪声。

    English: Accepts audio file (wav/mp3/flac/ogg/m4a), saves as cloned voice.
             Requirements: 5-30s, single speaker, clean no background noise.
    """
    # 临时保存上传文件 / Save uploaded file temporarily
    if not file.filename:
        raise HTTPException(
            status_code=400,
            detail=error_response("NO_FILENAME", "缺少文件名 / Missing filename"),
        )

    suffix = Path(file.filename).suffix.lower()
    if suffix not in voice_clone.SUPPORTED_AUDIO_FORMATS:
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "UNSUPPORTED_FORMAT",
                f"不支持的格式 / Unsupported format: {suffix}. "
                f"支持 / Supported: {', '.join(voice_clone.SUPPORTED_AUDIO_FORMATS)}",
            ),
        )

    # 保存到临时目录 / Save to temp dir
    import tempfile
    import uuid
    temp_dir = Path(tempfile.gettempdir()) / "g2v_voice_uploads"
    temp_dir.mkdir(parents=True, exist_ok=True)
    temp_path = temp_dir / f"{uuid.uuid4().hex}{suffix}"

    try:
        content = await file.read()
        temp_path.write_bytes(content)
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=error_response("SAVE_FAILED", f"保存文件失败 / Failed to save: {e}"),
        )

    # 创建克隆音色 / Create cloned voice
    try:
        result = voice_clone.upload_reference_audio(
            source_path=temp_path,
            voice_name=voice_name,
            description=description,
        )
        return {"success": True, "voice": result}
    except (ValueError, FileNotFoundError) as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_AUDIO", str(e)),
        )
    except Exception as e:
        logger.exception(f"上传参考音频失败 / Upload failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("UPLOAD_FAILED", f"上传失败 / Upload failed: {e}"),
        )
    finally:
        # 清理临时文件 / Cleanup temp file
        if temp_path.exists():
            try:
                temp_path.unlink()
            except OSError:
                pass


@router.get("/voices/{voice_id}", summary="获取克隆音色详情 / Get cloned voice details")
async def get_voice(voice_id: str, request: Request) -> dict[str, Any]:
    """获取单个克隆音色详情 / Get single cloned voice details"""
    voice = voice_clone.get_cloned_voice(voice_id)
    if not voice:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"克隆音色不存在 / Voice not found: {voice_id}"),
        )
    return voice


@router.delete("/voices/{voice_id}", summary="删除克隆音色 / Delete cloned voice")
async def delete_voice(voice_id: str, request: Request) -> dict[str, Any]:
    """删除克隆音色 / Delete cloned voice"""
    success = voice_clone.delete_cloned_voice(voice_id)
    if not success:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"克隆音色不存在 / Voice not found: {voice_id}"),
        )
    return {"success": True, "voice_id": voice_id}


@router.post("/synthesize", summary="使用克隆音色合成 / Synthesize with cloned voice")
async def synthesize(
    body: SynthesizeRequest,
    request: Request,
) -> dict[str, Any]:
    """使用克隆音色合成语音 / Synthesize with cloned voice

    中文：根据 voice_id 查找参考音频，调用 CosyVoice 2 进行零样本克隆合成。
         首次调用会加载模型（约 30-60 秒），后续调用复用缓存。
    English: Looks up reference audio by voice_id, calls CosyVoice 2 for zero-shot cloning.
    """
    # 输出路径 / Output path
    if body.output_path:
        output_path = body.output_path
    else:
        import uuid
        from ..core.paths import get_outputs_dir
        output_dir = get_outputs_dir() / "voice_clone"
        output_dir.mkdir(parents=True, exist_ok=True)
        output_path = str(output_dir / f"{uuid.uuid4().hex}.wav")

    try:
        result = await voice_clone.synthesize_with_cloned_voice(
            voice_id=body.voice_id,
            text=body.text,
            output_path=output_path,
        )
        return {"success": True, **result}
    except (ValueError, FileNotFoundError) as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("CLONE_FAILED", str(e)),
        )
    except Exception as e:
        logger.exception(f"克隆合成失败 / Clone synthesis failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("CLONE_FAILED", f"克隆失败 / Clone failed: {e}"),
        )
