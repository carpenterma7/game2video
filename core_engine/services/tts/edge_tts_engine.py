"""
core_engine.services.tts.edge_tts_engine - Edge-TTS 引擎适配器 / Edge-TTS Engine Adapter

中文：迁移自原 tts.py 的 edge-tts 逻辑，包装为 TTSEngine 接口实现。
     Edge-TTS 是免费微软在线 TTS，无需 API Key，多语言支持。
English: Migrated from original tts.py, wraps edge-tts as TTSEngine implementation.
         Edge-TTS is a free Microsoft online TTS, no API key required, multilingual.

技术要点 / Technical notes:
    - edge-tts 输出 MP3 / Outputs MP3
    - 网络调用设 30 秒超时 / Network call has 30s timeout
    - 超时用 truncate_audio 截断 / Truncates with truncate_audio if exceeds target
    - list_voices 调用 edge_tts.list_voices() / Uses edge_tts.list_voices()
"""

import asyncio
import logging
from pathlib import Path

from ..postprocess import get_media_duration, truncate_audio
from .engine import TTSEngine, TTSResult, VoiceInfo

logger = logging.getLogger(__name__)

# edge-tts 网络调用超时（秒）/ edge-tts network call timeout (seconds)
TTS_NETWORK_TIMEOUT = 30

# 默认语音 / Default voices
_DEFAULT_VOICES: dict[str, str] = {
    "zh": "zh-CN-XiaoxiaoNeural",   # 中文晓晓 / Chinese Xiaoxiao
    "en": "en-US-JennyNeural",       # 英文 Jenny / English Jenny
}


class EdgeTTSEngine(TTSEngine):
    """Edge-TTS 引擎 / Edge-TTS Engine

    中文：免费微软在线 TTS，无需 API Key。支持中英文等多种语言。
         通过 edge_tts.Communicate() 合成语音，输出 MP3。
    English: Free Microsoft online TTS, no API key required. Supports Chinese,
             English and other languages. Synthesizes via edge_tts.Communicate().
    """

    def __init__(self, voice_zh: str = "", voice_en: str = ""):
        """初始化 Edge-TTS 引擎 / Initialize Edge-TTS engine

        Args:
            voice_zh: 默认中文语音（空则用内置默认）/ Default Chinese voice
            voice_en: 默认英文语音（空则用内置默认）/ Default English voice
        """
        self._voice_zh = voice_zh or _DEFAULT_VOICES["zh"]
        self._voice_en = voice_en or _DEFAULT_VOICES["en"]

    @property
    def engine_name(self) -> str:
        return "edge_tts"

    @property
    def is_local(self) -> bool:
        return False

    @property
    def is_available(self) -> bool:
        """检查 edge_tts 是否可导入 / Check if edge_tts is importable"""
        try:
            import edge_tts  # noqa: F401
            return True
        except ImportError:
            return False

    @property
    def display_name(self) -> str:
        return "Edge-TTS (免费在线 / Free Online)"

    @property
    def description(self) -> str:
        return "微软免费在线 TTS，无需 API Key，支持中英文等多语言 / Free Microsoft online TTS, no API key required"

    @property
    def needs_config(self) -> bool:
        return False

    def get_default_voice(self, lang: str | None = None) -> str:
        """获取默认语音 / Get default voice for language

        Args:
            lang: 语言代码（zh/en）/ Language code

        Returns:
            edge-tts 语音名 / edge-tts voice name
        """
        if lang is None or lang == "zh":
            return self._voice_zh
        if lang == "en":
            return self._voice_en
        return _DEFAULT_VOICES.get(lang, self._voice_zh)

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

        中文：调用 edge_tts.Communicate 生成 MP3，用 ffprobe 获取时长。
             若超过 max_duration 则用 ffmpeg 截断（通过外部调用处理）。
        English: Calls edge_tts.Communicate to generate MP3, uses ffprobe for duration.
                 Truncates with ffmpeg if exceeds max_duration (handled externally).
        """
        import edge_tts

        v = voice or self._voice_zh

        # 中文：Edge-TTS "No audio was received" 多为瞬时网络/限流问题，重试可显著
        #      提高成功率；每次重试新建 Communicate（对象不可复用），空输出文件
        #      同样视为失败重试。
        # English: Edge-TTS "No audio was received" is usually a transient network
        #          or rate-limit issue; retrying greatly improves success. Each
        #          attempt creates a fresh Communicate (not reusable), and empty
        #          output files are also treated as failures and retried.
        async def _do_save() -> None:
            # SSML 模式 / SSML mode
            if ssml:
                communicate = edge_tts.Communicate(ssml, v, rate=rate, pitch=pitch, volume=volume)
            else:
                communicate = edge_tts.Communicate(text, v, rate=rate, pitch=pitch, volume=volume)
            # 网络调用加超时 / Wrap network call with timeout
            await asyncio.wait_for(communicate.save(output_path), timeout=TTS_NETWORK_TIMEOUT)

        max_attempts = 3
        last_error: Exception | None = None
        for attempt in range(1, max_attempts + 1):
            try:
                await _do_save()
                if Path(output_path).exists() and Path(output_path).stat().st_size > 0:
                    break  # 成功 / Success
                last_error = RuntimeError("Edge-TTS 返回空音频 / Edge-TTS returned empty audio")
            except asyncio.TimeoutError:
                last_error = RuntimeError(
                    f"Edge-TTS 网络调用超时（{TTS_NETWORK_TIMEOUT}s）/ "
                    f"Edge-TTS network timed out ({TTS_NETWORK_TIMEOUT}s)"
                )
            except Exception as e:  # noqa: BLE001 - 统一记录后重试 / record & retry
                last_error = e
            if attempt < max_attempts:
                logger.warning(
                    f"Edge-TTS 第 {attempt}/{max_attempts} 次失败，重试 / "
                    f"Edge-TTS attempt {attempt}/{max_attempts} failed, retrying: {last_error}"
                )
                await asyncio.sleep(1.5 * attempt)
        else:
            raise RuntimeError(
                f"Edge-TTS 重试 {max_attempts} 次仍失败 / "
                f"Edge-TTS failed after {max_attempts} retries: {last_error}"
            )

        # 获取时长 / Get duration
        duration = await get_media_duration(output_path)

        logger.info(
            f"Edge-TTS 生成 / Edge-TTS generated: {output_path} "
            f"({duration:.1f}s, voice={v}, rate={rate})"
        )
        return TTSResult(
            path=output_path,
            duration=duration,
            engine=self.engine_name,
            voice=v,
        )

    async def list_voices(self, lang: str | None = None) -> list[VoiceInfo]:
        """列出可用语音 / List available voices

        中文：调用 edge_tts.list_voices() 获取在线语音列表。
             按 lang 过滤（zh → zh-CN/zh-TW/zh-HK，en → en-US/en-GB 等）。
        English: Calls edge_tts.list_voices() for online voice list.
                 Filters by lang (zh → zh-CN/zh-TW/zh-HK, en → en-US/en-GB, etc.).
        """
        import edge_tts

        try:
            voices_data = await edge_tts.list_voices()
        except Exception as e:
            logger.warning(f"获取 Edge-TTS 语音列表失败 / Failed to list voices: {e}")
            # 回退到默认语音 / Fallback to defaults
            return self._get_default_voices()

        result: list[VoiceInfo] = []
        for v in voices_data:
            voice_lang = v.get("Locale", "")
            # 语言过滤 / Language filter
            if lang:
                if lang == "zh" and not voice_lang.startswith("zh"):
                    continue
                if lang == "en" and not voice_lang.startswith("en"):
                    continue
                if lang not in ("zh", "en") and not voice_lang.startswith(lang):
                    continue

            short_name = v.get("ShortName", "")
            gender = v.get("Gender", "").lower()
            friendly = v.get("FriendlyName", short_name)

            result.append(VoiceInfo(
                name=short_name,
                display_name=friendly,
                lang=voice_lang,
                gender=gender,
                engine=self.engine_name,
            ))

        return result if result else self._get_default_voices()

    def _get_default_voices(self) -> list[VoiceInfo]:
        """返回默认语音列表（网络不可用时的回退）/ Return default voices (offline fallback)"""
        return [
            VoiceInfo(
                name=self._voice_zh,
                display_name=f"中文语音 / Chinese ({self._voice_zh})",
                lang="zh-CN",
                gender="female",
                engine=self.engine_name,
            ),
            VoiceInfo(
                name=self._voice_en,
                display_name=f"English ({self._voice_en})",
                lang="en-US",
                gender="female",
                engine=self.engine_name,
            ),
        ]
