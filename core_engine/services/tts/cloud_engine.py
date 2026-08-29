"""
core_engine.services.tts.cloud_engine - 云端 TTS 引擎适配器 / Cloud TTS Engine Adapter

中文：通过 py3-tts-wrapper 统一对接云端 TTS 服务商（Azure/Polly/ElevenLabs/OpenAI 等）。
     py3-tts-wrapper 是 TTS 领域的 LiteLLM 等价物，支持 14+ TTS 引擎。
English: Unified cloud TTS adapter via py3-tts-wrapper (Azure/Polly/ElevenLabs/OpenAI etc.).
         py3-tts-wrapper is the LiteLLM equivalent for TTS, supporting 14+ engines.

支持的云端服务商 / Supported cloud providers:
    - azure: Microsoft Azure Cognitive Services
    - polly: AWS Polly
    - elevenlabs: ElevenLabs
    - openai_tts: OpenAI TTS
    - google_tts: Google Cloud TTS
    - watson: IBM Watson
    - playht: Play.HT
    - witai: Wit.Ai
"""

import asyncio
import logging
import os
from pathlib import Path

from ..postprocess import get_media_duration
from .engine import TTSEngine, TTSResult, VoiceInfo

logger = logging.getLogger(__name__)

# py3-tts-wrapper provider 映射 / Provider mapping
_PROVIDER_MAP = {
    "azure": "azure",
    "polly": "polly",
    "elevenlabs": "elevenlabs",
    "openai_tts": "openai",
    "google_tts": "google",
    "watson": "watson",
    "playht": "playht",
    "witai": "witai",
}

# 云端引擎显示名 / Cloud engine display names
_DISPLAY_NAMES = {
    "azure": "Microsoft Azure TTS",
    "polly": "AWS Polly",
    "elevenlabs": "ElevenLabs",
    "openai_tts": "OpenAI TTS",
    "google_tts": "Google Cloud TTS",
    "watson": "IBM Watson TTS",
    "playht": "Play.HT TTS",
    "witai": "Wit.Ai TTS",
}

_DESCRIPTIONS = {
    "azure": "微软 Azure 语音服务，高质量多语言 / Microsoft Azure Speech, high-quality multilingual",
    "polly": "AWS Polly 语音合成 / AWS Polly speech synthesis",
    "elevenlabs": "ElevenLabs 超逼真语音 / ElevenLabs ultra-realistic voices",
    "openai_tts": "OpenAI TTS 语音合成 / OpenAI TTS speech synthesis",
    "google_tts": "Google Cloud 语音合成 / Google Cloud speech synthesis",
    "watson": "IBM Watson 语音合成 / IBM Watson speech synthesis",
    "playht": "Play.HT 实时语音合成 / Play.HT real-time speech synthesis",
    "witai": "Wit.Ai 语音合成 / Wit.Ai speech synthesis",
}


class CloudTTSEngine(TTSEngine):
    """云端 TTS 引擎 / Cloud TTS Engine

    中文：通过 py3-tts-wrapper 统一对接多个云端 TTS 服务商。
         需要配置 API Key 和 Region（部分服务商）。
    English: Unified cloud TTS via py3-tts-wrapper for multiple providers.
             Requires API key and region configuration (for some providers).
    """

    def __init__(
        self,
        provider: str = "azure",
        api_key: str = "",
        region: str = "",
        voice: str = "",
    ):
        """初始化云端 TTS 引擎 / Initialize cloud TTS engine

        Args:
            provider: 云端服务商（azure/polly/elevenlabs/openai_tts 等）/ Cloud provider
            api_key: API Key / API key
            region: 区域（Azure 需要）/ Region (required for Azure)
            voice: 默认语音 / Default voice
        """
        self._provider = provider
        self._api_key = api_key
        self._region = region
        self._voice = voice
        self._tts_client = None  # 懒加载 / Lazy load

    @property
    def engine_name(self) -> str:
        return self._provider

    @property
    def is_local(self) -> bool:
        return False

    @property
    def is_available(self) -> bool:
        """检查 py3-tts-wrapper 是否可导入且已配置 API Key / Check availability"""
        if not self._api_key:
            return False
        try:
            import tts_wrapper  # noqa: F401
            return True
        except ImportError:
            return False

    @property
    def display_name(self) -> str:
        return _DISPLAY_NAMES.get(self._provider, self._provider)

    @property
    def description(self) -> str:
        return _DESCRIPTIONS.get(self._provider, "")

    @property
    def needs_config(self) -> bool:
        return True

    def _ensure_client_loaded(self):
        """懒加载 TTS 客户端 / Lazy load TTS client

        中文：首次调用时创建 py3-tts-wrapper 客户端。
        English: Creates py3-tts-wrapper client on first call.
        """
        if self._tts_client is not None:
            return

        from tts_wrapper import TTS

        provider_name = _PROVIDER_MAP.get(self._provider, self._provider)
        logger.info(f"加载云端 TTS 引擎 / Loading cloud TTS engine: {provider_name}")

        # 根据服务商创建客户端 / Create client based on provider
        creds = {"api_key": self._api_key}
        if self._provider == "azure" and self._region:
            creds["region"] = self._region

        self._tts_client = TTS(provider=provider_name, credentials=creds)
        logger.info(f"云端 TTS 引擎加载完成 / Cloud TTS engine loaded: {provider_name}")

    def _synthesize_sync(
        self,
        text: str,
        output_path: str,
        voice: str | None,
        rate: str,
        pitch: str,
        volume: str,
    ) -> str:
        """同步合成（在线程池中调用）/ Sync synthesis (in thread pool)"""
        self._ensure_client_loaded()

        # 设置语音 / Set voice
        if voice:
            try:
                self._tts_client.set_voice(voice)
            except Exception as e:
                logger.warning(f"设置语音失败 / Failed to set voice {voice}: {e}")

        # 合成音频 / Synthesize audio
        audio_bytes = self._tts_client.synth(text)

        # 保存到文件 / Save to file
        with open(output_path, "wb") as f:
            f.write(audio_bytes)

        return output_path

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
        """合成语音 / Synthesize speech

        中文：在线程池中运行云端 TTS 合成，避免阻塞事件循环。
        English: Runs cloud TTS synthesis in thread pool to avoid blocking event loop.
        """
        loop = asyncio.get_running_loop()
        await loop.run_in_executor(
            None,
            self._synthesize_sync,
            text,
            output_path,
            voice,
            rate,
            pitch,
            volume,
        )

        duration = await get_media_duration(output_path)

        logger.info(
            f"云端 TTS 生成 / Cloud TTS generated: {output_path} "
            f"({duration:.1f}s, provider={self._provider})"
        )
        return TTSResult(
            path=output_path,
            duration=duration,
            engine=self.engine_name,
            voice=voice or self._voice or "default",
        )

    async def list_voices(self, lang: str | None = None) -> list[VoiceInfo]:
        """列出可用语音 / List available voices

        中文：调用 py3-tts-wrapper 的 get_voices() 获取语音列表。
        English: Calls py3-tts-wrapper's get_voices() for voice list.
        """
        try:
            self._ensure_client_loaded()
            voices_data = self._tts_client.get_voices()
        except Exception as e:
            logger.warning(f"获取云端语音列表失败 / Failed to list voices: {e}")
            return []

        result: list[VoiceInfo] = []
        for v in voices_data:
            voice_lang = v.get("language", "") or v.get("lang", "")
            if lang and not voice_lang.startswith(lang):
                continue
            result.append(VoiceInfo(
                name=v.get("id", "") or v.get("name", ""),
                display_name=v.get("name", ""),
                lang=voice_lang,
                gender=v.get("gender", "neutral").lower(),
                engine=self.engine_name,
            ))

        return result
