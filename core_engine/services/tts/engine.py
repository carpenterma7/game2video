"""
core_engine.services.tts.engine - TTS 引擎抽象基类 / TTS Engine Abstract Base

中文：定义所有 TTS 引擎（Edge-TTS/CosyVoice/Sherpa-ONNX/云端）的统一接口。
     包含 TTSResult 和 VoiceInfo 数据类，以及 TTSEngine 抽象基类。
English: Defines the unified interface for all TTS engines (Edge-TTS/CosyVoice/
         Sherpa-ONNX/cloud). Contains TTSResult and VoiceInfo data classes,
         and the TTSEngine abstract base class.

接口说明 / Interface notes:
    - synthesize(): 单段文本转语音 / Single text to speech
    - list_voices(): 列出可用语音 / List available voices
    - engine_name: 引擎唯一标识 / Engine unique identifier
    - is_local: 是否本地引擎（离线可用）/ Is local engine (offline capable)
    - is_available: 引擎是否可用（依赖已安装）/ Is engine available (deps installed)
"""

import logging
from abc import ABC, abstractmethod
from dataclasses import dataclass

logger = logging.getLogger(__name__)


# ============================================================================
# 数据类 / Data Classes
# ============================================================================

@dataclass
class TTSResult:
    """TTS 合成结果 / TTS synthesis result

    中文：单段 TTS 合成后的结果，包含输出路径、时长、引擎名、语音名。
    English: Result of single TTS synthesis, includes output path, duration,
             engine name, voice name.

    Attributes:
        path: 输出音频文件路径 / Output audio file path
        duration: 音频时长（秒）/ Audio duration (seconds)
        engine: 引擎名 / Engine name
        voice: 语音名 / Voice name
        sample_rate: 采样率 / Sample rate (Hz)
    """
    path: str
    duration: float
    engine: str
    voice: str
    sample_rate: int = 44100


@dataclass
class VoiceInfo:
    """语音信息 / Voice information

    中文：描述一个可用的语音，包含名称、显示名、语言、性别等。
    English: Describes an available voice, includes name, display name,
             language, gender, etc.

    Attributes:
        name: 语音唯一标识（传给 synthesize 的 voice 参数）/ Voice unique identifier
        display_name: 显示名 / Display name
        lang: 语言代码 / Language code (e.g. "zh-CN", "en-US")
        gender: 性别 / Gender ("male"/"female"/"neutral")
        engine: 所属引擎 / Engine name
        preview_url: 预览音频 URL（可选）/ Preview audio URL (optional)
    """
    name: str
    display_name: str
    lang: str
    gender: str
    engine: str
    preview_url: str | None = None


# ============================================================================
# 抽象基类 / Abstract Base Class
# ============================================================================

class TTSEngine(ABC):
    """TTS 引擎统一接口 / Unified TTS Engine Interface

    中文：所有 TTS 引擎（Edge-TTS/CosyVoice/Sherpa-ONNX/Azure/Polly 等）均实现此接口。
         通过 manager.get_tts_engine() 获取具体实现实例。
    English: All TTS engines implement this interface. Obtain instances via
             manager.get_tts_engine().
    """

    @abstractmethod
    async def synthesize(
        self,
        text: str,
        output_path: str,
        voice: str | None = None,
        rate: str = "+0%",
        pitch: str = "+0Hz",
        volume: str = "+0%",
        ssml: str | None = None,
    ) -> TTSResult:
        """单段文本转语音 / Single text to speech

        中文：将文本合成为音频文件，返回 TTSResult。
        English: Synthesizes text into an audio file, returns TTSResult.

        Args:
            text: 待合成文本 / Text to synthesize
            output_path: 输出音频路径 / Output audio path
            voice: 语音名（None 用引擎默认）/ Voice name (None for engine default)
            rate: 语速，如 "+10%" / Rate, e.g. "+10%" faster
            pitch: 音调，如 "+0Hz" / Pitch, e.g. "+0Hz"
            volume: 音量，如 "+0%" / Volume, e.g. "+0%"
            ssml: SSML 文档（可选，启用 SSML 时使用）/ SSML document (optional)

        Returns:
            TTSResult 合成结果 / Synthesis result
        """
        ...

    @abstractmethod
    async def list_voices(self, lang: str | None = None) -> list[VoiceInfo]:
        """列出可用语音 / List available voices

        中文：返回引擎支持的语音列表，可按语言过滤。
        English: Returns list of supported voices, optionally filtered by language.

        Args:
            lang: 语言代码（None 返回全部）/ Language code (None for all)

        Returns:
            语音信息列表 / List of VoiceInfo
        """
        ...

    @property
    @abstractmethod
    def engine_name(self) -> str:
        """引擎唯一标识 / Engine unique identifier (e.g. "edge_tts", "cosyvoice")"""
        ...

    @property
    @abstractmethod
    def is_local(self) -> bool:
        """是否本地引擎（离线可用）/ Is local engine (offline capable)"""
        ...

    @property
    @abstractmethod
    def is_available(self) -> bool:
        """引擎是否可用（依赖已安装、配置已完成）/ Is engine available (deps installed)"""
        ...

    @property
    def display_name(self) -> str:
        """引擎显示名 / Engine display name（子类可覆盖 / overridable）"""
        return self.engine_name

    @property
    def description(self) -> str:
        """引擎描述 / Engine description（子类可覆盖 / overridable）"""
        return ""

    @property
    def needs_config(self) -> bool:
        """是否需要额外配置（如 API Key）/ Needs additional config (e.g. API key)

        中文：本地引擎通常返回 False，云端引擎返回 True。
        English: Local engines typically return False, cloud engines return True.
        """
        return not self.is_local

    def to_dict(self) -> dict:
        """转换为字典（供 API 返回）/ Convert to dict for API response

        中文：返回引擎的摘要信息，用于 GET /tts/engines 端点。
        English: Returns engine summary for GET /tts/engines endpoint.
        """
        return {
            "name": self.engine_name,
            "display_name": self.display_name,
            "is_local": self.is_local,
            "is_available": self.is_available,
            "needs_config": self.needs_config,
            "description": self.description,
        }
