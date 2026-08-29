"""
core_engine.services.tts.sherpa_engine - Sherpa-ONNX 轻量离线 TTS 引擎 / Sherpa-ONNX Lightweight Offline TTS

中文：基于 sherpa-onnx 的轻量离线 TTS 引擎，支持 Piper/Kokoro 模型。
     CPU 即可运行，适合作为离线兜底引擎。Apache 许可。
English: Lightweight offline TTS based on sherpa-onnx, supports Piper/Kokoro models.
         Runs on CPU, suitable as offline fallback. Apache license.

安装 / Installation:
    pip install sherpa-onnx
    模型下载 / Model download: scripts/download_tts_models.py
"""

import asyncio
import logging
import os
from pathlib import Path

from ..postprocess import get_media_duration
from .engine import TTSEngine, TTSResult, VoiceInfo

logger = logging.getLogger(__name__)

# Sherpa-ONNX 预置语音 / Preset voices
_SHERPA_VOICES = [
    VoiceInfo(
        name="zh-default",
        display_name="中文默认 / Chinese Default (Piper)",
        lang="zh-CN",
        gender="female",
        engine="sherpa_onnx",
    ),
    VoiceInfo(
        name="en-default",
        display_name="English Default (Piper)",
        lang="en-US",
        gender="female",
        engine="sherpa_onnx",
    ),
]


class SherpaONNXEngine(TTSEngine):
    """Sherpa-ONNX 轻量离线 TTS 引擎 / Sherpa-ONNX Lightweight Offline TTS Engine

    中文：使用 sherpa_onnx 包，支持 Piper/Kokoro 模型。
         CPU 即可运行，适合作为离线兜底。模型懒加载。
    English: Uses sherpa_onnx package, supports Piper/Kokoro models.
             Runs on CPU, suitable for offline fallback. Lazy model loading.
    """

    def __init__(
        self,
        model_path: str = "",
        tokens_path: str = "",
        voice: str = "",
    ):
        """初始化 Sherpa-ONNX 引擎 / Initialize Sherpa-ONNX engine

        Args:
            model_path: 模型文件路径（.onnx）/ Model file path (.onnx)
            tokens_path: tokens 文件路径 / Tokens file path
            voice: 默认语音 ID / Default voice ID
        """
        self._model_path = model_path
        self._tokens_path = tokens_path
        self._voice = voice
        self._generator = None  # 懒加载 / Lazy load

    @property
    def engine_name(self) -> str:
        return "sherpa_onnx"

    @property
    def is_local(self) -> bool:
        return True

    @property
    def is_available(self) -> bool:
        """检查 sherpa_onnx 是否可导入且模型路径有效 / Check availability"""
        if not self._model_path or not os.path.isfile(self._model_path):
            return False
        try:
            import sherpa_onnx  # noqa: F401
            return True
        except ImportError:
            return False

    @property
    def display_name(self) -> str:
        return "Sherpa-ONNX (轻量离线 / Lightweight Offline)"

    @property
    def description(self) -> str:
        return "轻量离线 TTS，支持 Piper/Kokoro 模型，CPU 可运行 / Lightweight offline TTS, supports Piper/Kokoro models, CPU capable"

    @property
    def needs_config(self) -> bool:
        return not self.is_available

    def _ensure_generator_loaded(self):
        """懒加载生成器 / Lazy load generator"""
        if self._generator is not None:
            return

        import sherpa_onnx

        logger.info(f"加载 Sherpa-ONNX 模型 / Loading Sherpa-ONNX model: {self._model_path}")
        self._generator = sherpa_onnx.OfflineTts(
            model=self._model_path,
            tokens=self._tokens_path,
            num_threads=1,
        )
        logger.info("Sherpa-ONNX 模型加载完成 / Sherpa-ONNX model loaded")

    def _synthesize_sync(
        self,
        text: str,
        output_path: str,
        voice: str | None,
        rate: str,
    ) -> str:
        """同步合成（在线程池中调用）/ Sync synthesis (in thread pool)"""
        self._ensure_generator_loaded()

        # 解析语速 / Parse rate
        speed = 1.0
        if rate.startswith("+") and rate.endswith("%"):
            pct = int(rate[1:-1])
            speed = 1.0 + pct / 100.0
        elif rate.startswith("-") and rate.endswith("%"):
            pct = int(rate[1:-1])
            speed = 1.0 - pct / 100.0

        audio = self._generator.generate(text, speed=speed)
        # 保存 WAV / Save WAV
        import wave
        with wave.open(output_path, "w") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)  # 16-bit
            wf.setframerate(audio.sample_rate)
            wf.writeframes(audio.samples)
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
        """合成语音 / Synthesize speech"""
        loop = asyncio.get_running_loop()
        await loop.run_in_executor(
            None,
            self._synthesize_sync,
            text,
            output_path,
            voice,
            rate,
        )

        duration = await get_media_duration(output_path)

        logger.info(
            f"Sherpa-ONNX 生成 / Sherpa-ONNX generated: {output_path} ({duration:.1f}s)"
        )
        return TTSResult(
            path=output_path,
            duration=duration,
            engine=self.engine_name,
            voice=voice or self._voice or "default",
        )

    async def list_voices(self, lang: str | None = None) -> list[VoiceInfo]:
        """列出可用语音 / List available voices"""
        if lang:
            if lang == "zh":
                return [v for v in _SHERPA_VOICES if v.lang.startswith("zh")]
            if lang == "en":
                return [v for v in _SHERPA_VOICES if v.lang.startswith("en")]
        return list(_SHERPA_VOICES)
