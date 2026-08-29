"""
core_engine.services.tts.narration - 旁白生成 / Narration Generation

中文：为 Content Graph 的所有场景生成 TTS 配音，拼接成完整音轨。
     迁移自原 tts.py 的 generate_narration()，改为使用多引擎架构。
English: Generates TTS narration for all scenes in Content Graph, concats into
         full audio track. Migrated from original tts.py's generate_narration(),
         now uses multi-engine architecture.

技术要点 / Technical notes:
    - 使用 get_tts_engine() 获取引擎（支持多引擎）/ Uses get_tts_engine()
    - 支持按场景选择不同语音 / Supports per-scene voice
    - 支持 SSML / Supports SSML
    - 语速自适应：根据文本字数与场景时长估算 rate / Adaptive rate
    - 多场景拼接用 postprocess.concat_audio_clips / Multi-scene concat
    - 超时截断用 postprocess.truncate_audio / Truncation
"""

import logging
from pathlib import Path
from typing import Any

from ...core.config import get_config
from ...schemas.content_graph import ContentGraph
from ..postprocess import concat_audio_clips, truncate_audio
from .manager import get_tts_engine
from .voices import get_default_voice, get_voice_for_scene

logger = logging.getLogger(__name__)


# ============================================================================
# SSML 构建 / SSML Builder
# ============================================================================

def build_ssml(
    text: str,
    voice: str,
    rate: str = "+0%",
    pitch: str = "+0Hz",
    volume: str = "+0%",
) -> str:
    """构建 SSML 文档 / Build SSML document

    中文：将文本和参数包装为 SSML 格式，供支持 SSML 的引擎使用。
    English: Wraps text and params into SSML format for SSML-capable engines.

    Args:
        text: 待合成文本 / Text to synthesize
        voice: 语音名 / Voice name
        rate: 语速 / Rate
        pitch: 音调 / Pitch
        volume: 音量 / Volume

    Returns:
        SSML 文档字符串 / SSML document string
    """
    return (
        f'<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
        f'xml:lang="zh-CN">'
        f'<voice name="{voice}">'
        f'<prosody rate="{rate}" pitch="{pitch}" volume="{volume}">'
        f'{text}'
        f'</prosody>'
        f'</voice>'
        f'</speak>'
    )


# ============================================================================
# 语速估算 / Rate Estimation
# ============================================================================

def estimate_rate(text: str, scene_duration: float, lang: str = "zh") -> str:
    """根据文本字数与场景时长估算语速 / Estimate rate from text length vs duration

    中文：中文约 4 字/秒为正常，>5 字/秒偏快需加速，<2 字/秒可放慢。
         英文约 2.5 词/秒为正常。
    English: Chinese ~4 chars/s is normal, >5 chars/s needs speedup, <2 can slow.
             English ~2.5 words/s is normal.

    Args:
        text: 旁白文本 / Narration text
        scene_duration: 场景时长（秒）/ Scene duration (seconds)
        lang: 语言 / Language

    Returns:
        语速字符串（如 "+15%"）/ Rate string
    """
    if scene_duration <= 0:
        return "+0%"

    if lang == "en":
        # 英文按词数计算 / English by word count
        word_count = len(text.split())
        target_rate = word_count / scene_duration
        if target_rate > 3.5:  # > 3.5 词/秒，加速 / Speedup
            return "+15%"
        elif target_rate < 1.5:
            return "-5%"
    else:
        # 中文按字数计算 / Chinese by char count
        char_count = len(text)
        target_rate = char_count / scene_duration
        if target_rate > 5:  # > 5 字/秒，加速 / Speedup
            return "+15%"
        elif target_rate < 2:
            return "+0%"

    return "+0%"


# ============================================================================
# 多场景配音 / Multi-Scene Narration
# ============================================================================

async def generate_narration(
    graph: ContentGraph,
    output_dir: str,
    lang: str = "zh",
    engine_name: str | None = None,
) -> dict[str, Any]:
    """为 Content Graph 的所有场景生成配音 / Generate narration for all scenes

    中文：遍历场景，为每段 narration 生成 TTS，根据文本字数与场景时长
         估算语速 rate，避免配音溢出。最后用 FFmpeg 按时间偏移拼接。
         支持多引擎、按场景语音、SSML。
    English: Iterates scenes, generates TTS for each narration, estimates rate
             from char count vs scene duration to avoid overflow. Concats via FFmpeg.
             Supports multi-engine, per-scene voice, SSML.

    Args:
        graph: Content Graph / Content Graph
        output_dir: 输出目录 / Output directory
        lang: 语言（zh/en）/ Language
        engine_name: 指定引擎名（None 用配置默认）/ Engine name (None for config default)

    Returns:
        {audio_path, segments: [{scene_id, start, end, duration}]}
    """
    engine = get_tts_engine(engine_name)
    cfg = get_config()
    Path(output_dir).mkdir(parents=True, exist_ok=True)

    segments: list[dict[str, Any]] = []
    clips: list[tuple[str, float, float]] = []  # (path, start, duration)
    current_time = 0.0

    for scene in graph.scenes:
        if not scene.narration:
            # 无旁白场景：仅推进时间 / No narration: just advance time
            segments.append({
                "scene_id": scene.id,
                "start": current_time,
                "end": current_time + scene.duration,
                "duration": 0,
            })
            current_time += scene.duration
            continue

        # 按场景选择语音 / Per-scene voice selection
        voice = get_voice_for_scene(scene.id, lang)

        # 语速自适应 / Adaptive rate
        rate = estimate_rate(scene.narration, scene.duration, lang)
        # 若 config 有全局 rate 设置，使用全局 / Use global rate if set
        if cfg.tts.rate and cfg.tts.rate != "+0%":
            rate = cfg.tts.rate

        # SSML 支持 / SSML support
        ssml = None
        if cfg.tts.enable_ssml:
            ssml = build_ssml(
                scene.narration, voice, rate,
                cfg.tts.pitch, cfg.tts.volume,
            )

        # 生成单段 TTS / Generate TTS
        clip_path = str(Path(output_dir) / f"tts_{scene.id}.mp3")
        try:
            result = await engine.synthesize(
                text=scene.narration,
                output_path=clip_path,
                voice=voice,
                rate=rate,
                pitch=cfg.tts.pitch,
                volume=cfg.tts.volume,
                ssml=ssml,
            )
            duration = result.duration

            # 超时截断 / Truncate if exceeds scene duration
            if duration > scene.duration > 0:
                truncated_path = str(Path(clip_path).with_suffix(".truncated.mp3"))
                try:
                    await truncate_audio(clip_path, truncated_path, scene.duration)
                    Path(truncated_path).replace(clip_path)
                    duration = scene.duration
                    logger.warning(
                        f"场景 {scene.id} 配音截断到 {scene.duration:.1f}s / "
                        f"Scene {scene.id} narration truncated to {scene.duration:.1f}s"
                    )
                except Exception as e:
                    logger.warning(f"配音截断失败，保留原音频 / Truncation failed: {e}")

        except Exception as e:
            logger.warning(f"场景 {scene.id} TTS 失败 / Scene {scene.id} TTS failed: {e}")
            duration = 0.0

        # 时长安全钳制 / Safety clamp
        if duration > scene.duration:
            duration = scene.duration

        segments.append({
            "scene_id": scene.id,
            "start": current_time,
            "end": current_time + duration,
            "duration": duration,
        })
        if duration > 0:
            clips.append((clip_path, current_time, duration))

        # 按场景时长推进（非配音时长）/ Advance by scene duration
        current_time += scene.duration

    # 拼接所有片段到完整音轨 / Concat all clips into full audio
    full_audio = str(Path(output_dir) / "narration.mp3")
    if clips:
        await concat_audio_clips(clips, full_audio, current_time)
    else:
        logger.info("无旁白片段，跳过配音拼接 / No narration clips, skip concat")

    return {"audio_path": full_audio, "segments": segments}


# ============================================================================
# 脚本解析（Phase 4）/ Script Parsing (Phase 4)
# ============================================================================

def parse_script_file(file_path: str, num_scenes: int | None = None) -> list[str]:
    """解析旁白脚本文件 / Parse narration script file

    中文：支持 .txt 和 .srt 格式，将脚本按场景分段。
         .txt: 按空行或 --- 分段
         .srt: 按时间轴分段
    English: Supports .txt and .srt formats, segments script by scene.
             .txt: split by blank lines or ---
             .srt: split by timeline

    Args:
        file_path: 脚本文件路径 / Script file path
        num_scenes: 场景数量（用于对齐）/ Number of scenes (for alignment)

    Returns:
        分段文本列表 / List of text segments
    """
    path = Path(file_path)
    if not path.exists():
        raise FileNotFoundError(f"脚本文件不存在 / Script file not found: {file_path}")

    suffix = path.suffix.lower()
    content = path.read_text(encoding="utf-8")

    if suffix == ".srt":
        segments = _parse_srt(content)
    else:
        # .txt 或其他：按空行或 --- 分段 / .txt: split by blank lines or ---
        segments = _parse_txt(content)

    # 若提供了场景数量，进行对齐 / Align if num_scenes provided
    if num_scenes and len(segments) != num_scenes:
        logger.warning(
            f"脚本段数 ({len(segments)}) 与场景数 ({num_scenes}) 不匹配 / "
            f"Script segments ({len(segments)}) != scenes ({num_scenes})"
        )
        # 若段数少于场景数，补充空字符串 / Pad if fewer
        while len(segments) < num_scenes:
            segments.append("")
        # 若段数多于场景数，合并多余的 / Truncate if more
        if len(segments) > num_scenes:
            segments = segments[:num_scenes]

    return segments


def _parse_txt(content: str) -> list[str]:
    """解析纯文本脚本 / Parse plain text script

    中文：按空行或 --- 分隔符分段。
    English: Splits by blank lines or --- separator.
    """
    # 先按 --- 分割 / Split by --- first
    if "---" in content:
        parts = content.split("---")
    else:
        # 按空行分割 / Split by blank lines
        parts = content.split("\n\n")

    return [p.strip() for p in parts if p.strip()]


def _parse_srt(content: str) -> list[str]:
    """解析 SRT 字幕文件 / Parse SRT subtitle file

    中文：提取每条字幕的文本内容。
    English: Extracts text content of each subtitle entry.
    """
    segments: list[str] = []
    blocks = content.strip().split("\n\n")

    for block in blocks:
        lines = block.strip().split("\n")
        if len(lines) < 3:
            continue
        # 跳过序号行和时间轴行，取文本行 / Skip index and timeline, take text
        text_lines = lines[2:]
        text = " ".join(text_lines).strip()
        if text:
            segments.append(text)

    return segments
