"""
core_engine.services.tts - TTS 语音合成包 / Text-to-Speech Package

中文：多引擎 TTS 架构，支持 Edge-TTS（免费在线）、CosyVoice（本地高质量）、
     Sherpa-ONNX（轻量离线）、云端 TTS（Azure/Polly/ElevenLabs/OpenAI 等）。
     通过统一 TTSEngine 接口管理所有引擎。
English: Multi-engine TTS architecture, supports Edge-TTS (free online),
         CosyVoice (local high-quality), Sherpa-ONNX (lightweight offline),
         cloud TTS (Azure/Polly/ElevenLabs/OpenAI etc.).
         All engines managed via unified TTSEngine interface.

子模块 / Submodules:
    - engine:          TTSEngine 抽象基类 + TTSResult/VoiceInfo 数据类 / Abstract base
    - manager:         引擎管理器（工厂+缓存+切换）/ Engine manager
    - edge_tts_engine: Edge-TTS 适配器（免费在线）/ Edge-TTS adapter
    - cosyvoice_engine: CosyVoice 适配器（本地高质量）/ CosyVoice adapter
    - sherpa_engine:   Sherpa-ONNX 适配器（轻量离线）/ Sherpa-ONNX adapter
    - cloud_engine:    云端 TTS 适配器（py3-tts-wrapper）/ Cloud TTS adapter
    - voices:          语音列表管理 / Voice list management
    - narration:       旁白生成（多场景配音）/ Narration generation

用法 / Usage:
    from core_engine.services.tts import get_tts_engine, generate_narration, list_engines

    # 获取引擎 / Get engine
    engine = get_tts_engine("edge_tts")
    result = await engine.synthesize("你好", "/tmp/test.mp3")

    # 生成旁白 / Generate narration
    narration = await generate_narration(graph, output_dir, lang="zh")

    # 列出引擎 / List engines
    engines = list_engines()
"""

from .engine import TTSEngine, TTSResult, VoiceInfo
from .manager import (
    get_tts_engine,
    list_engines,
    clear_cache,
    get_available_engines,
)
from .voices import (
    get_default_voice,
    get_voices_for_engine,
    get_voice_for_scene,
    voices_to_dict,
)
from .narration import (
    generate_narration,
    build_ssml,
    estimate_rate,
    parse_script_file,
)
from .narration_generator import generate_scene_narration

__all__ = [
    # 引擎接口 / Engine interface
    "TTSEngine",
    "TTSResult",
    "VoiceInfo",
    # 管理器 / Manager
    "get_tts_engine",
    "list_engines",
    "clear_cache",
    "get_available_engines",
    # 语音 / Voices
    "get_default_voice",
    "get_voices_for_engine",
    "get_voice_for_scene",
    "voices_to_dict",
    # 旁白 / Narration
    "generate_narration",
    "build_ssml",
    "estimate_rate",
    "parse_script_file",
    # LLM 旁白生成 / LLM narration generation
    "generate_scene_narration",
]
