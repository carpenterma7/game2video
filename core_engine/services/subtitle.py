"""
core_engine.services.subtitle - SRT 字幕生成 / SRT Subtitle Generation

中文：从 Content Graph 的场景时间线 + narration 文本生成 SRT 字幕文件。
     字幕时间用 TTS 实际配音时长对齐，长字幕自动断句。
English: Generates SRT subtitle file from ContentGraph scene timeline + narration.
         Subtitle timing aligned with actual TTS duration, long text auto-split.

技术要点 / Technical notes:
    - SRT 格式：序号 + 时间范围 + 文本，可被 VLC/FFmpeg 加载
      SRT format: index + time range + text, loadable by VLC/FFmpeg
    - 长字幕按中英文标点断句，每行不超过 max_chars 字
      Long subtitles split by punctuation, max chars per line
    - 烧录命令：ffmpeg -i video.mp4 -vf subtitles=sub.srt output.mp4
      Burn command: ffmpeg -i video.mp4 -vf subtitles=sub.srt output.mp4
"""

import logging
import re
from pathlib import Path
from typing import Any

from ..schemas.content_graph import ContentGraph

logger = logging.getLogger(__name__)


# ============================================================================
# 时间格式化 / Time Formatting
# ============================================================================

def _format_srt_time(seconds: float) -> str:
    """秒 → SRT 时间格式 HH:MM:SS,mmm / Seconds to SRT time format

    Args:
        seconds: 秒数 / Seconds

    Returns:
        SRT 时间字符串如 "00:01:30,500" / SRT time string
    """
    h = int(seconds // 3600)
    m = int((seconds % 3600) // 60)
    s = int(seconds % 60)
    ms = int((seconds % 1) * 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


# ============================================================================
# 断句 / Sentence Splitting
# ============================================================================

def _split_subtitle(text: str, max_chars: int = 20) -> list[str]:
    """按标点断句，每行不超过 max_chars 字 / Split by punctuation, max chars per line

    中文：按中文标点（。！？，；）和英文标点断句，超长句再按字数切。
    English: Splits by Chinese/English punctuation, then by char count if too long.

    Args:
        text: 待断句文本 / Text to split
        max_chars: 每行最大字数 / Max chars per line

    Returns:
        断句后的字符串列表 / List of subtitle strings
    """
    # 按中英文标点断句 / Split by punctuation
    sentences = re.split(r"(?<=[。！？，；.!?])", text)
    result: list[str] = []
    for s in sentences:
        s = s.strip()
        if not s:
            continue
        # 超长句再按 max_chars 切 / Split long sentences by max_chars
        while len(s) > max_chars:
            result.append(s[:max_chars])
            s = s[max_chars:]
        if s:
            result.append(s)
    return result if result else [text]


# ============================================================================
# SRT 生成 / SRT Generation
# ============================================================================

def generate_srt(
    graph: ContentGraph,
    segments: list[dict[str, Any]],
    output_path: str,
    max_chars: int = 20,
) -> str:
    """生成 SRT 字幕文件 / Generate SRT subtitle file

    中文：遍历场景，用 segments 的实际配音时长对齐字幕时间。
         长字幕断句后均匀分配到场景时间段内。
    English: Iterates scenes, aligns subtitle timing with segments' actual duration.
             Long subtitles split and evenly distributed in scene timeframe.

    Args:
        graph: Content Graph / Content Graph
        segments: TTS 返回的配音片段时间信息 / TTS segment timing info
        output_path: SRT 输出路径 / SRT output path
        max_chars: 每行最大字数 / Max chars per line

    Returns:
        SRT 文件路径 / SRT file path
    """
    lines: list[str] = []
    idx = 1
    # 场景 ID → 时间段映射 / scene_id → segment mapping
    seg_map: dict[str, dict] = {s["scene_id"]: s for s in segments}

    for scene in graph.scenes:
        if not scene.narration:
            continue
        seg = seg_map.get(scene.id)
        start = seg["start"] if seg else 0.0
        end = seg["end"] if seg else scene.duration

        # 长字幕断句 / Split long subtitle
        subtitles = _split_subtitle(scene.narration, max_chars=max_chars)
        # 均匀分配时间 / Evenly distribute time
        sub_duration = (end - start) / len(subtitles) if subtitles else 0
        for i, text in enumerate(subtitles):
            t_start = start + i * sub_duration
            t_end = start + (i + 1) * sub_duration
            lines.append(str(idx))
            lines.append(f"{_format_srt_time(t_start)} --> {_format_srt_time(t_end)}")
            lines.append(text)
            lines.append("")  # 空行分隔 / Blank line separator
            idx += 1

    srt_content = "\n".join(lines)
    Path(output_path).parent.mkdir(parents=True, exist_ok=True)
    Path(output_path).write_text(srt_content, encoding="utf-8")
    logger.info(f"字幕生成完成 / SRT generated: {output_path} ({idx - 1} 条 / entries)")
    return output_path


# ============================================================================
# ASS 字幕生成（自定义样式）/ ASS Subtitle Generation (Custom Style)
# ============================================================================

# ASS 对齐方式映射 / ASS alignment mapping
# 1=左下, 2=中下, 3=右下, 4=左中, 5=中中, 6=右中, 7=左上, 8=中上, 9=右上
# 1=bottom-left, 2=bottom-center, 3=bottom-right, etc.
_ASS_ALIGNMENT_MAP: dict[str, int] = {
    "bottom": 2,
    "bottom_left": 1,
    "bottom_right": 3,
    "center": 5,
    "middle": 5,
    "top": 8,
    "top_left": 7,
    "top_right": 9,
}


def _format_ass_time(seconds: float) -> str:
    """秒 → ASS 时间格式 H:MM:SS.cc / Seconds to ASS time format

    Args:
        seconds: 秒数 / Seconds

    Returns:
        ASS 时间字符串如 "0:01:30.50" / ASS time string
    """
    h = int(seconds // 3600)
    m = int((seconds % 3600) // 60)
    s = int(seconds % 60)
    cs = int((seconds % 1) * 100)
    return f"{h:d}:{m:02d}:{s:02d}.{cs:02d}"


def generate_ass(
    graph: ContentGraph,
    segments: list[dict[str, Any]],
    output_path: str,
    font_name: str = "Arial",
    # 中文：1080p 下 24px 太小，默认提升到 56 / 24px is too small at 1080p, default to 56
    font_size: int = 56,
    primary_color: str = "&H00FFFFFF",
    outline_color: str = "&H00000000",
    alignment: str = "bottom",
    max_chars: int = 20,
) -> str:
    """生成 ASS 字幕文件（支持自定义样式）/ Generate ASS subtitle file (custom style)

    中文：遍历场景，用 segments 的实际配音时长对齐字幕时间。
         长字幕断句后均匀分配到场景时间段内。
         ASS 格式支持自定义字体、大小、颜色、描边、位置，参考 MoneyPrinterTurbo。
    English: Iterates scenes, aligns subtitle timing with segments' actual duration.
             Long subtitles split and evenly distributed in scene timeframe.
             ASS format supports custom font, size, color, outline, position (MoneyPrinterTurbo-style).

    Args:
        graph: Content Graph / Content Graph
        segments: TTS 返回的配音片段时间信息 / TTS segment timing info
        output_path: ASS 输出路径 / ASS output path
        font_name: 字体名 / Font name
        font_size: 字号 / Font size
        primary_color: 主颜色（ASS &HAABBGGRR 格式）/ Primary color (ASS &HAABBGGRR)
        outline_color: 描边颜色 / Outline color
        alignment: 位置（bottom/center/top）/ Position
        max_chars: 每行最大字数 / Max chars per line

    Returns:
        ASS 文件路径 / ASS file path
    """
    align_val = _ASS_ALIGNMENT_MAP.get(alignment.lower(), 2)
    # 中文：描边宽度随字号缩放（56px 字号配 4px 描边，小字号至少 2px），
    #      保证大字号下白字黑边依然清晰。
    # English: outline width scales with font size (4px for a 56px font, at
    #          least 2px), keeping white-on-black-edge legible at large sizes.
    outline_width = max(2, font_size // 14)

    # ASS 文件头（含样式定义）/ ASS file header (with style definition)
    # 中文：Style 行定义字幕样式，FFmpeg subtitles/ass 滤镜会读取此样式烧录到画面
    # English: Style line defines subtitle style; FFmpeg subtitles/ass filter reads it for burning
    header = (
        "[Script Info]\n"
        "; Script generated by game2video\n"
        "ScriptType: v4.00+\n"
        "PlayResX: 1920\n"
        "PlayResY: 1080\n"
        "WrapStyle: 0\n"
        "\n"
        "[V4+ Styles]\n"
        "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, "
        "OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, "
        "ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, "
        "Alignment, MarginL, MarginR, MarginV, Encoding\n"
        f"Style: Default,{font_name},{font_size},{primary_color},&H000000FF,"
        f"{outline_color},&H00000000,0,0,0,0,100,100,0,0,1,{outline_width},1,"
        f"{align_val},40,40,60,1\n"
        "\n"
        "[Events]\n"
        "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    )

    # 生成字幕事件 / Generate subtitle events
    lines: list[str] = [header]
    seg_map: dict[str, dict] = {s["scene_id"]: s for s in segments}

    for scene in graph.scenes:
        if not scene.narration:
            continue
        seg = seg_map.get(scene.id)
        start = seg["start"] if seg else 0.0
        end = seg["end"] if seg else scene.duration

        # 长字幕断句 / Split long subtitle
        subtitles = _split_subtitle(scene.narration, max_chars=max_chars)
        # 均匀分配时间 / Evenly distribute time
        sub_duration = (end - start) / len(subtitles) if subtitles else 0
        for i, text in enumerate(subtitles):
            t_start = start + i * sub_duration
            t_end = start + (i + 1) * sub_duration
            # ASS 对话行格式 / ASS dialogue line format
            # \\N 表示换行 / \\N means line break
            lines.append(
                f"Dialogue: 0,{_format_ass_time(t_start)},{_format_ass_time(t_end)},"
                f"Default,,0,0,0,,{text}\n"
            )

    ass_content = "".join(lines)
    Path(output_path).parent.mkdir(parents=True, exist_ok=True)
    Path(output_path).write_text(ass_content, encoding="utf-8")
    logger.info(f"ASS 字幕生成完成 / ASS generated: {output_path}")
    return output_path
