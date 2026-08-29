"""
core_engine.services.tts.cosyvoice_engine - CosyVoice 本地 TTS 引擎 / CosyVoice Local TTS Engine

中文：阿里开源高质量中文 TTS，支持语音克隆。Apache 2.0 可商用。
     模型约 2GB，GPU 加速推荐（CPU 可运行但较慢）。
     采用懒加载策略：首次调用 synthesize() 时才加载模型。
English: Alibaba open-source high-quality Chinese TTS, supports voice cloning.
         Apache 2.0 license. ~2GB model, GPU recommended (CPU works but slower).
         Lazy loading: model loaded on first synthesize() call.

安装 / Installation:
    pip install cosyvoice（或从 GitHub 安装 / or install from GitHub）
    模型下载 / Model download: scripts/download_tts_models.py
"""

import asyncio
import logging
import os
from pathlib import Path

from ..postprocess import get_media_duration
from .engine import TTSEngine, TTSResult, VoiceInfo

logger = logging.getLogger(__name__)

# CosyVoice 预置语音 / CosyVoice preset voices
_COSYVOICE_VOICES = [
    VoiceInfo(
        name="中文女声 / Chinese Female",
        display_name="中文女声 / Chinese Female",
        lang="zh-CN",
        gender="female",
        engine="cosyvoice",
    ),
    VoiceInfo(
        name="中文男声 / Chinese Male",
        display_name="中文男声 / Chinese Male",
        lang="zh-CN",
        gender="male",
        engine="cosyvoice",
    ),
    VoiceInfo(
        name="英文女声 / English Female",
        display_name="英文女声 / English Female",
        lang="en-US",
        gender="female",
        engine="cosyvoice",
    ),
]


class CosyVoiceEngine(TTSEngine):
    """CosyVoice 本地 TTS 引擎 / CosyVoice Local TTS Engine

    中文：高质量中文语音合成，支持语音克隆。模型懒加载，避免启动慢。
         导入失败或模型路径无效时 is_available 返回 False。
    English: High-quality Chinese TTS with voice cloning support. Lazy model
             loading to avoid slow startup. is_available returns False if
             import fails or model path is invalid.
    """

    def __init__(
        self,
        model_path: str = "",
        device: str = "auto",
        voice: str = "",
    ):
        """初始化 CosyVoice 引擎 / Initialize CosyVoice engine

        Args:
            model_path: 模型目录路径 / Model directory path
            device: 设备（auto/cuda/cpu）/ Device (auto/cuda/cpu)
            voice: 默认语音 ID / Default voice ID
        """
        self._model_path = model_path
        self._device = device
        self._voice = voice
        self._model = None  # 懒加载 / Lazy load

    @property
    def engine_name(self) -> str:
        return "cosyvoice"

    @property
    def is_local(self) -> bool:
        return True

    @property
    def is_available(self) -> bool:
        """检查 cosyvoice 是否可导入且模型路径有效 / Check availability

        中文：检查 cosyvoice 包是否可导入，以及 model_path 是否指向有效目录。
        English: Checks if cosyvoice package is importable and model_path is valid.
        """
        if not self._model_path:
            return False
        if not os.path.isdir(self._model_path):
            return False
        try:
            import cosyvoice  # noqa: F401
            return True
        except ImportError:
            return False

    @property
    def display_name(self) -> str:
        return "CosyVoice (本地高质量 / Local High-Quality)"

    @property
    def description(self) -> str:
        return "阿里开源高质量中文 TTS，支持语音克隆，GPU 推荐 / Alibaba open-source high-quality Chinese TTS, supports voice cloning, GPU recommended"

    @property
    def needs_config(self) -> bool:
        """需要配置模型路径 / Needs model path configuration"""
        return not self.is_available

    def _ensure_model_loaded(self):
        """懒加载模型 / Lazy load model

        中文：首次调用时加载 CosyVoice 模型。根据 device 选择 cuda/cpu。
        English: Loads CosyVoice model on first call. Selects cuda/cpu based on device.
        """
        if self._model is not None:
            return

        from cosyvoice.cli.cosyvoice import CosyVoice

        # 设备选择 / Device selection
        device = self._device
        if device == "auto":
            try:
                import torch
                device = "cuda" if torch.cuda.is_available() else "cpu"
            except ImportError:
                device = "cpu"

        logger.info(
            f"加载 CosyVoice 模型 / Loading CosyVoice model: {self._model_path} (device={device})"
        )
        self._model = CosyVoice(self._model_path)
        self._device = device
        logger.info("CosyVoice 模型加载完成 / CosyVoice model loaded")

    def _synthesize_sync(
        self,
        text: str,
        output_path: str,
        voice: str | None,
        rate: str,
    ) -> str:
        """同步合成（在线程池中调用）/ Sync synthesis (called in thread pool)

        中文：调用 CosyVoice 模型合成语音，输出 WAV 文件。
        English: Calls CosyVoice model to synthesize speech, outputs WAV file.
        """
        self._ensure_model_loaded()

        # CosyVoice 合成 / CosyVoice synthesis
        voice_id = voice or self._voice or "中文女声"
        results = self._model.inference_sft(text, voice_id)

        # 保存音频 / Save audio
        import torchaudio
        for i, result in enumerate(results):
            audio = result["tts_speech"]
            torchaudio.save(output_path, audio, 22050)
            break  # 只取第一个结果 / Take first result only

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

        中文：在线程池中运行 CosyVoice 合成，避免阻塞事件循环。
        English: Runs CosyVoice synthesis in thread pool to avoid blocking event loop.
        """
        loop = asyncio.get_running_loop()
        await loop.run_in_executor(
            None,
            self._synthesize_sync,
            text,
            output_path,
            voice,
            rate,
        )

        # 获取时长 / Get duration
        duration = await get_media_duration(output_path)

        logger.info(
            f"CosyVoice 生成 / CosyVoice generated: {output_path} "
            f"({duration:.1f}s, voice={voice or self._voice})"
        )
        return TTSResult(
            path=output_path,
            duration=duration,
            engine=self.engine_name,
            voice=voice or self._voice or "default",
        )

    async def list_voices(self, lang: str | None = None) -> list[VoiceInfo]:
        """列出可用语音 / List available voices

        中文：返回预置语音列表，按 lang 过滤。
        English: Returns preset voice list, filtered by lang.
        """
        if lang:
            if lang == "zh":
                return [v for v in _COSYVOICE_VOICES if v.lang.startswith("zh")]
            if lang == "en":
                return [v for v in _COSYVOICE_VOICES if v.lang.startswith("en")]
        return list(_COSYVOICE_VOICES)
