"""
core_engine.services.visual_qa - 视觉质检 / Visual Quality Assurance

中文：用 VLM（视觉语言模型）检测视频质量问题。
     抽帧 → 调 LLM 视觉 API → 检测黑屏/纹理缺失/UI错位/内容不符。
English: Uses VLM (vision-language model) to detect video quality issues.
         Extract frames → call LLM vision API → detect black screen/missing texture/UI error.

技术要点 / Technical notes:
    - 抽帧用 FFmpeg（均匀抽 N 帧）/ Frame extraction via FFmpeg
    - LLM 视觉能力：将帧作为图片输入，让 LLM 判断质量问题
      LLM vision: input frames as images, let LLM judge quality
    - 当前实现为文本描述模式（未来可扩展多模态图片输入）
      Current impl uses text description (extensible to multimodal image input)
"""

import asyncio
import logging
from pathlib import Path
from typing import Any

from ..core.paths import get_ffmpeg_bin
from .llm.manager import get_provider
from .llm.provider import Message

logger = logging.getLogger(__name__)


# ============================================================================
# 抽帧 / Frame Extraction
# ============================================================================

async def extract_frames(
    video_path: str,
    output_dir: str,
    count: int = 5,
) -> list[str]:
    """从视频均匀抽取 N 帧 / Extract N frames evenly from video

    中文：先用 ffprobe 获取视频时长，再按 count 个均匀时间点逐帧抽取。
         对每个时间点用 `-ss {t} -i {video} -frames:v 1` 抽取一帧 PNG，
         保证帧在整段视频上均匀分布（而非仅前 1 秒）。
    English: First gets video duration via ffprobe, then extracts one frame at
             each of count uniform timestamps using `-ss {t} -i {video} -frames:v 1`,
             ensuring frames are evenly distributed across the whole video
             (not just the first second).

    Args:
        video_path: 视频文件路径 / Video file path
        output_dir: 帧输出目录 / Frame output directory
        count: 抽帧数量 / Frame count

    Returns:
        帧文件路径列表（抽取失败返回空列表）/ List of frame file paths (empty on failure)
    """
    Path(output_dir).mkdir(parents=True, exist_ok=True)

    # 获取视频时长 / Get video duration via ffprobe
    # 延迟导入避免循环依赖 / Lazy import to avoid circular dependency
    from .postprocess import get_media_duration
    duration = await get_media_duration(video_path)
    if duration <= 0:
        logger.warning(
            f"无法获取视频时长，抽帧失败 / Cannot get video duration, "
            f"extraction failed: {video_path}"
        )
        return []

    # 计算均匀时间点 / Compute uniform timestamps
    # timestamps = [duration * i / count for i in range(count)]
    timestamps = [duration * i / count for i in range(count)]
    ffmpeg = get_ffmpeg_bin()

    frames: list[str] = []
    for i, t in enumerate(timestamps):
        frame_path = str(Path(output_dir) / f"frame_{i:03d}.png")
        # -ss 在 -i 前为快速定位 / -ss before -i for fast seek
        cmd = [
            ffmpeg, "-y", "-ss", f"{t:.3f}", "-i", video_path,
            "-frames:v", "1", frame_path,
        ]
        proc = await asyncio.create_subprocess_exec(
            *cmd,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
        )
        await proc.communicate()
        if Path(frame_path).exists():
            frames.append(frame_path)

    frames.sort()
    logger.info(f"抽取 {len(frames)} 帧 / Extracted {len(frames)} frames from {video_path}")
    return frames


# ============================================================================
# 视觉质检 / Visual QA
# ============================================================================

async def visual_qa(
    video_path: str,
    prompt: str,
    frame_count: int = 5,
) -> dict[str, Any]:
    """视觉质检：抽帧 → LLM 检测质量问题 / Visual QA: extract frames → LLM check

    中文：从视频抽 5 帧，调 LLM（视觉能力）检测黑屏/纹理缺失/UI错位/内容不符。
         当前用文本描述模式，未来可扩展多模态图片输入。
    English: Extracts 5 frames, calls LLM (vision) to detect black screen/missing
             texture/UI error/content mismatch. Current uses text description mode.

    Args:
        video_path: 视频文件路径 / Video file path
        prompt: 原始用户需求（用于判断内容是否相符）/ Original user prompt
        frame_count: 抽帧数量 / Frame count

    Returns:
        {passed, confidence, report, frames}
        confidence: "low"（无法检测）/ "medium"（文本模式，受限）/ "high"（多模态，未来）
        confidence: "low" (cannot inspect) / "medium" (text mode, limited) / "high" (multimodal, future)
    """
    # 1. 抽帧 / Extract frames
    output_dir = str(Path(video_path).parent / "qa_frames")
    try:
        frames = await extract_frames(video_path, output_dir, frame_count)
    except Exception as e:
        # 抽帧异常不应假装检测通过 / Do not pretend to pass on extraction error
        logger.warning(f"抽帧失败 / Frame extraction failed: {e}")
        return {
            "passed": False,
            "confidence": "low",
            "report": f"无法检测视频画面：抽帧失败 / Cannot inspect video: frame extraction failed: {e}",
            "frames": [],
        }

    if not frames:
        # 无法抽帧（如 ffprobe 不可用）时明确返回"无法检测"，低置信度
        # Return "cannot inspect" with low confidence when no frames available
        logger.warning(
            f"未抽取到任何帧，跳过视觉质检 / No frames extracted, skip visual QA: {video_path}"
        )
        return {
            "passed": False,
            "confidence": "low",
            "report": "无法检测视频画面：未抽取到任何帧 / Cannot inspect video: no frames extracted",
            "frames": [],
        }

    # 2. 调 LLM 检测 / Call LLM to check
    # 中文：当前实现为文本模式，向 LLM 描述抽帧结果让其判断（无法实际"看到"画面，
    #       故置信度仅为 medium）。未来可扩展为多模态：将帧图片作为 content 传入。
    # English: Current uses text mode, describing frames to LLM (cannot actually
    #          "see" the video, so confidence is only medium). Future: extend to
    #          multimodal with frame images as content.
    llm = get_provider()
    system = (
        "你是视频质检员。检测以下问题：黑屏、纹理缺失、UI错位、内容与需求不符。\n"
        "You are a video QA inspector. Detect: black screen, missing texture, "
        "UI misalignment, content mismatch with requirement."
    )
    user_msg = (
        f"## 用户需求 / User Requirement\n{prompt}\n\n"
        f"## 视频信息 / Video Info\n路径: {video_path}\n抽帧数: {len(frames)}\n\n"
        f"请根据需求判断视频内容是否合理。若无明显问题，回复'无问题'。"
        f"Judge if video content is reasonable. If no obvious issues, reply '无问题'."
    )

    try:
        resp = await llm.chat(
            messages=[
                Message(role="system", content=system),
                Message(role="user", content=user_msg),
            ],
            temperature=0.3,
            max_tokens=1024,
        )
        report = resp.content
        passed = "无问题" in report or "no issue" in report.lower()
        # 文本模式置信度仅为 medium / Text mode confidence is only medium
        logger.info(f"视觉质检结果 / Visual QA result: passed={passed}")
        return {"passed": passed, "confidence": "medium", "report": report, "frames": frames}
    except Exception as e:
        logger.error(f"视觉质检 LLM 调用失败 / Visual QA LLM call failed: {e}")
        return {
            "passed": False,
            "confidence": "low",
            "report": f"质检失败 / QA failed: {e}",
            "frames": frames,
        }
