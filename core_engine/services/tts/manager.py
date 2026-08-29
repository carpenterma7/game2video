"""
core_engine.services.tts.manager - TTS 引擎管理器 / TTS Engine Manager

中文：TTS 引擎的工厂、缓存、切换管理。根据 config 创建对应引擎实例。
     支持运行时切换引擎，自动回退到 edge_tts。
English: TTS engine factory, cache, and switching management. Creates engine
         instances based on config. Supports runtime switching with auto-fallback
         to edge_tts.

职责 / Responsibilities:
    1. 维护引擎注册表 / Maintain engine registry
    2. 根据 config 创建引擎实例（带缓存）/ Create engine instances (cached)
    3. 引擎不可用时自动回退到 edge_tts / Auto-fallback to edge_tts
    4. 列出所有引擎及其状态 / List all engines and status

用法 / Usage:
    from core_engine.services.tts import get_tts_engine, list_engines

    # 获取当前配置的引擎 / Get current configured engine
    engine = get_tts_engine()

    # 获取指定引擎 / Get specific engine
    engine = get_tts_engine("cosyvoice")

    # 列出所有引擎 / List all engines
    engines = list_engines()
"""

import logging
from typing import Callable

from ...core.config import get_config
from ...core.paths import get_tts_models_dir
from .engine import TTSEngine
from .edge_tts_engine import EdgeTTSEngine
from .cosyvoice_engine import CosyVoiceEngine
from .sherpa_engine import SherpaONNXEngine
from .cloud_engine import CloudTTSEngine

logger = logging.getLogger(__name__)


# ============================================================================
# 引擎工厂注册表 / Engine Factory Registry
# ============================================================================

# 引擎工厂函数注册表 / Engine factory function registry
# 每个工厂接收 config 并返回 TTSEngine 实例 / Each factory takes config and returns TTSEngine
_EngineFactory = Callable[[], TTSEngine]
_ENGINE_FACTORIES: dict[str, _EngineFactory] = {
    "edge_tts": lambda: EdgeTTSEngine(
        voice_zh=get_config().tts.voice_zh,
        voice_en=get_config().tts.voice_en,
    ),
    "cosyvoice": lambda: CosyVoiceEngine(
        # config 为空时自动用默认下载目录 / Auto-resolve to default download dir when config empty
        model_path=get_config().tts.cosyvoice_model_path or str(get_tts_models_dir() / "cosyvoice"),
        device=get_config().tts.cosyvoice_device,
        voice=get_config().tts.cosyvoice_voice,
    ),
    "sherpa_onnx": lambda: _make_sherpa_engine(),
    "azure": lambda: CloudTTSEngine(
        provider="azure",
        api_key=get_config().tts.cloud_api_key,
        region=get_config().tts.cloud_region,
    ),
    "polly": lambda: CloudTTSEngine(
        provider="polly",
        api_key=get_config().tts.cloud_api_key,
        region=get_config().tts.cloud_region,
    ),
    "elevenlabs": lambda: CloudTTSEngine(
        provider="elevenlabs",
        api_key=get_config().tts.cloud_api_key,
    ),
    "openai_tts": lambda: CloudTTSEngine(
        provider="openai_tts",
        api_key=get_config().tts.cloud_api_key,
    ),
    "google_tts": lambda: CloudTTSEngine(
        provider="google_tts",
        api_key=get_config().tts.cloud_api_key,
    ),
    "watson": lambda: CloudTTSEngine(
        provider="watson",
        api_key=get_config().tts.cloud_api_key,
    ),
    "playht": lambda: CloudTTSEngine(
        provider="playht",
        api_key=get_config().tts.cloud_api_key,
    ),
}

# 引擎缓存 / Engine cache
_engine_cache: dict[str, TTSEngine] = {}


def _make_sherpa_engine() -> SherpaONNXEngine:
    """根据已下载模型自动构造 Sherpa 引擎 / Build Sherpa engine from downloaded models

    中文：扫描 tts_models/sherpa/ 下各语音子目录，找到首个含 .onnx + tokens.txt
         的模型目录构造引擎。无模型时返回空引擎（is_available=False）。
    English: Scans tts_models/sherpa/ subdirs for the first with .onnx + tokens.txt,
             constructs the engine. Returns empty engine (is_available=False) if none.
    """
    base = get_tts_models_dir() / "sherpa"
    if not base.is_dir():
        return SherpaONNXEngine()  # 无模型目录，is_available=False / No model dir
    # 按子目录查找已下载模型 / Find downloaded model in subdirs
    for voice_dir in base.iterdir():
        if not voice_dir.is_dir():
            continue
        # 查找 .onnx 模型文件（名称可能与目录名不同）/ Find .onnx (name may differ from dir)
        onnx_files = list(voice_dir.glob("*.onnx"))
        tokens = voice_dir / "tokens.txt"
        if onnx_files and tokens.is_file():
            return SherpaONNXEngine(
                model_path=str(onnx_files[0]),
                tokens_path=str(tokens),
                voice=voice_dir.name,
            )
    return SherpaONNXEngine()  # 无有效模型，is_available=False / No valid model


# ============================================================================
# 公共接口 / Public API
# ============================================================================

def get_tts_engine(name: str | None = None) -> TTSEngine:
    """获取 TTS 引擎（带缓存和回退）/ Get TTS engine (cached with fallback)

    中文：根据 name 或 config 创建引擎实例。若引擎不可用，自动回退到 edge_tts。
    English: Creates engine instance based on name or config. Auto-fallbacks to
             edge_tts if engine is unavailable.

    Args:
        name: 引擎名（None 用 config 中的默认引擎）/ Engine name (None for config default)

    Returns:
        TTSEngine 实例 / TTSEngine instance
    """
    cfg = get_config()
    engine_name = name or cfg.tts.engine or "edge_tts"

    # 检查缓存 / Check cache
    if engine_name in _engine_cache:
        return _engine_cache[engine_name]

    # 工厂创建 / Factory create
    factory = _ENGINE_FACTORIES.get(engine_name)
    if factory is None:
        logger.warning(
            f"未知 TTS 引擎 / Unknown TTS engine: {engine_name}, "
            f"回退到 edge_tts / falling back to edge_tts"
        )
        engine_name = "edge_tts"
        factory = _ENGINE_FACTORIES["edge_tts"]

    engine = factory()

    # 检查可用性，不可用则回退 / Check availability, fallback if unavailable
    if not engine.is_available:
        logger.warning(
            f"TTS 引擎不可用 / TTS engine unavailable: {engine_name}, "
            f"回退到 edge_tts / falling back to edge_tts"
        )
        if engine_name != "edge_tts":
            # 尝试回退到 edge_tts / Try fallback to edge_tts
            fallback = EdgeTTSEngine(
                voice_zh=cfg.tts.voice_zh,
                voice_en=cfg.tts.voice_en,
            )
            if fallback.is_available:
                _engine_cache["edge_tts"] = fallback
                return fallback

    _engine_cache[engine_name] = engine
    return engine


def list_engines() -> list[dict]:
    """列出所有注册的引擎及其状态 / List all registered engines and status

    中文：返回所有引擎的摘要信息，包括可用状态、是否本地、是否需要配置。
    English: Returns summary of all engines, including availability, locality,
             and configuration needs.

    Returns:
        引擎信息列表 / List of engine info dicts
    """
    result: list[dict] = []
    for name, factory in _ENGINE_FACTORIES.items():
        try:
            # 检查缓存 / Check cache
            if name in _engine_cache:
                engine = _engine_cache[name]
            else:
                engine = factory()
            result.append(engine.to_dict())
        except Exception as e:
            logger.warning(f"获取引擎 {name} 信息失败 / Failed to get engine {name} info: {e}")
            result.append({
                "name": name,
                "display_name": name,
                "is_local": False,
                "is_available": False,
                "needs_config": True,
                "description": f"Error: {e}",
            })
    return result


def clear_cache() -> None:
    """清空引擎缓存 / Clear engine cache

    中文：切换 config 后调用此方法强制重新创建引擎实例。
    English: Call this after config change to force re-creation of engine instances.
    """
    _engine_cache.clear()
    logger.info("TTS 引擎缓存已清空 / TTS engine cache cleared")


def get_available_engines() -> list[str]:
    """获取所有可用引擎名 / Get all available engine names

    Returns:
        可用引擎名列表 / List of available engine names
    """
    result: list[str] = []
    for name, factory in _ENGINE_FACTORIES.items():
        try:
            if name in _engine_cache:
                engine = _engine_cache[name]
            else:
                engine = factory()
            if engine.is_available:
                result.append(name)
        except Exception:
            pass
    return result
