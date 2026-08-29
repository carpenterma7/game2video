"""
core_engine.services.tts.voices - 语音列表管理 / Voice List Management

中文：管理各引擎的语音列表，提供按语言过滤的便捷查询。
English: Manages voice lists for all engines, provides convenient language-filtered queries.

用法 / Usage:
    from core_engine.services.tts.voices import get_voices_for_engine, get_default_voice

    # 获取引擎的语音列表 / Get voices for an engine
    voices = await get_voices_for_engine("edge_tts", lang="zh")

    # 获取默认语音 / Get default voice
    voice = get_default_voice("zh")
"""

import logging

from ...core.config import get_config
from .manager import get_tts_engine
from .engine import VoiceInfo

logger = logging.getLogger(__name__)

# 内置默认语音映射 / Built-in default voice mapping
_DEFAULT_VOICES: dict[str, str] = {
    "zh": "zh-CN-XiaoxiaoNeural",   # 中文晓晓 / Chinese Xiaoxiao
    "en": "en-US-JennyNeural",       # 英文 Jenny / English Jenny
}


def get_default_voice(lang: str | None = None) -> str:
    """获取默认语音 / Get default voice for language

    中文：优先读取 config 中的 voice 设置；未配置时回退到内置默认语音。
    English: Reads voice from config first; falls back to built-in default if unset.

    Args:
        lang: 语言代码（zh/en）/ Language code

    Returns:
        语音名 / Voice name
    """
    cfg = get_config()
    if lang is None or lang == "zh":
        return cfg.tts.voice_zh if cfg.tts.voice_zh else _DEFAULT_VOICES["zh"]
    if lang == "en":
        return cfg.tts.voice_en if cfg.tts.voice_en else _DEFAULT_VOICES["en"]
    return _DEFAULT_VOICES.get(lang, _DEFAULT_VOICES["zh"])


async def get_voices_for_engine(
    engine_name: str | None = None,
    lang: str | None = None,
) -> list[VoiceInfo]:
    """获取指定引擎的语音列表 / Get voices for a specific engine

    中文：获取引擎的语音列表，可按语言过滤。
    English: Gets voice list for an engine, optionally filtered by language.

    Args:
        engine_name: 引擎名（None 用配置默认）/ Engine name (None for config default)
        lang: 语言代码（None 返回全部）/ Language code (None for all)

    Returns:
        语音信息列表 / List of VoiceInfo
    """
    engine = get_tts_engine(engine_name)
    try:
        return await engine.list_voices(lang)
    except Exception as e:
        logger.warning(f"获取语音列表失败 / Failed to get voices for {engine_name}: {e}")
        return []


def get_voice_for_scene(scene_id: str, lang: str = "zh") -> str:
    """获取场景的语音 / Get voice for a specific scene

    中文：优先从 config.tts.scene_voices 获取按场景配置的语音，
         未配置时回退到语言默认语音。
    English: Gets per-scene voice from config.tts.scene_voices first,
             falls back to language default voice.

    Args:
        scene_id: 场景 ID / Scene ID
        lang: 语言代码 / Language code

    Returns:
        语音名 / Voice name
    """
    cfg = get_config()
    scene_voice = cfg.tts.scene_voices.get(scene_id)
    if scene_voice:
        return scene_voice
    return get_default_voice(lang)


def voices_to_dict(voices: list[VoiceInfo]) -> list[dict]:
    """将 VoiceInfo 列表转为字典列表 / Convert VoiceInfo list to dict list

    中文：供 API 返回使用。
    English: For API response.
    """
    return [
        {
            "name": v.name,
            "display_name": v.display_name,
            "lang": v.lang,
            "gender": v.gender,
            "engine": v.engine,
            "preview_url": v.preview_url,
        }
        for v in voices
    ]
