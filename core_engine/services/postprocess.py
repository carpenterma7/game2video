"""
core_engine.services.postprocess - FFmpeg 视频后期合成 / FFmpeg Video Post-Processing

中文：将 Godot 录制的 AVI 转码为 MP4(H.264)，并合成音视频。
     支持烧录 SRT 字幕。
English: Transcodes Godot AVI to MP4 (H.264), mixes audio, and can burn subtitles.

技术要点 / Technical notes:
    - libx264 + crf 20 + yuv420p 保证主流播放器兼容
      libx264 + crf 20 + yuv420p ensures broad player compatibility
    - 60秒1080p 目标 < 50MB / Target < 50MB for 60s 1080p
    - 使用 get_ffmpeg_bin() 支持自定义 FFmpeg 路径 / Supports custom FFmpeg path
"""

import asyncio
import logging
from pathlib import Path
from typing import Any

from ..core.paths import get_ffmpeg_bin

logger = logging.getLogger(__name__)


# ============================================================================
# FFmpeg 命令执行 / FFmpeg Command Execution
# ============================================================================

async def _run_ffmpeg(cmd: list[str], timeout: float = 300.0) -> tuple[int, str, str]:
    """执行 FFmpeg 命令，返回 (returncode, stdout, stderr)

    Run FFmpeg command, returns (returncode, stdout, stderr).

    中文：默认 300 秒超时（视频处理给 5 分钟），超时则 kill 进程。
    English: Default 300s timeout (5 minutes for video processing); kills the
             process on timeout.
    """
    ffmpeg = get_ffmpeg_bin()
    full_cmd = [ffmpeg] + cmd
    logger.info(f"执行 FFmpeg / Running FFmpeg: {' '.join(full_cmd[:8])}...")
    proc = await asyncio.create_subprocess_exec(
        *full_cmd,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
    )
    try:
        stdout, stderr = await asyncio.wait_for(proc.communicate(), timeout=timeout)
    except asyncio.TimeoutError:
        # 超时则终止进程 / Kill process on timeout
        try:
            proc.kill()
            await proc.wait()
        except ProcessLookupError:
            pass
        logger.error(f"FFmpeg 执行超时（{timeout}s），已终止 / FFmpeg timed out ({timeout}s), killed")
        raise RuntimeError(f"FFmpeg 执行超时 / FFmpeg execution timed out after {timeout}s")
    return proc.returncode, stdout.decode("utf-8", errors="replace"), stderr.decode("utf-8", errors="replace")


async def _run_ffprobe(cmd: list[str], timeout: float = 300.0) -> str:
    """执行 ffprobe 命令，返回 stdout / Run ffprobe, returns stdout

    中文：ffprobe 路径取 ffmpeg 同目录下同名 ffprobe（仅替换 basename，
         避免目录名含 ffmpeg 时 str.replace 误伤）。默认 300 秒超时。
    English: ffprobe path is resolved by replacing only the basename of ffmpeg
             (avoids str.replace corruption when dir name contains 'ffmpeg').
             Default 300s timeout.
    """
    # ffprobe 通常与 ffmpeg 同目录 / ffprobe usually in same dir as ffmpeg
    # 仅替换 basename，避免目录名含 ffmpeg 时路径错误 / Replace basename only
    ffmpeg = get_ffmpeg_bin()
    ffprobe = str(Path(ffmpeg).with_name("ffprobe"))
    full_cmd = [ffprobe] + cmd
    proc = await asyncio.create_subprocess_exec(
        *full_cmd,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
    )
    try:
        stdout, _ = await asyncio.wait_for(proc.communicate(), timeout=timeout)
    except asyncio.TimeoutError:
        try:
            proc.kill()
            await proc.wait()
        except ProcessLookupError:
            pass
        logger.error(f"ffprobe 执行超时（{timeout}s），已终止 / ffprobe timed out ({timeout}s), killed")
        raise RuntimeError(f"ffprobe 执行超时 / ffprobe execution timed out after {timeout}s")
    return stdout.decode("utf-8", errors="replace").strip()


# ============================================================================
# 视频编码 / Video Encoding
# ============================================================================

async def encode_video(
    avi_path: str,
    output_mp4: str,
    audio_path: str | None = None,
    subtitle_path: str | None = None,
    crf: int = 20,
    preset: str = "medium",
) -> dict[str, Any]:
    """AVI → MP4(H.264)，可选合成音频与字幕

    Transcode AVI to MP4 (H.264), optionally mix audio and burn subtitles.

    中文：将 Godot 录制的无损 AVI 转为兼容性更好的 MP4。
         若提供音频，合成到视频；若提供字幕，烧录到画面。
    English: Converts Godot's lossless AVI to widely-compatible MP4.
             Mixes audio if provided; burns subtitles if provided.

    Args:
        avi_path: 输入 AVI 文件路径 / Input AVI path
        output_mp4: 输出 MP4 文件路径 / Output MP4 path
        audio_path: 可选音频文件路径（合成）/ Optional audio path (mix)
        subtitle_path: 可选 SRT 字幕路径（烧录）/ Optional SRT path (burn)
        crf: 质量（18-28，越小质量越高）/ Quality (18-28, lower = better)
        preset: 编码速度（ultrafast...veryslow）/ Encoding speed

    Returns:
        {output, duration, size_bytes}
    """
    cmd = ["-y", "-i", avi_path]

    # 音频输入 / Audio input
    if audio_path:
        cmd += ["-i", audio_path]

    # 滤镜（字幕烧录）/ Filter (subtitle burn)
    vf_parts: list[str] = []
    if subtitle_path:
        # subtitles 滤镜烧录 SRT / subtitles filter burns SRT
        # 路径需转义冒号（Windows）/ Escape colons in path (Windows)
        esc_path = subtitle_path.replace("\\", "/").replace(":", "\\:")
        vf_parts.append(f"subtitles='{esc_path}'")
    if vf_parts:
        cmd += ["-vf", ",".join(vf_parts)]

    # 编码参数 / Encoding params
    if audio_path:
        # 合成音频：视频0 + 音频1 / Mix: video 0 + audio 1
        cmd += ["-map", "0:v", "-map", "1:a", "-c:a", "aac", "-b:a", "128k"]
    else:
        cmd += ["-map", "0:v"]
    cmd += ["-c:v", "libx264", "-preset", preset, "-crf", str(crf),
            "-pix_fmt", "yuv420p", output_mp4]

    rc, _out, err = await _run_ffmpeg(cmd)
    if rc != 0:
        raise RuntimeError(f"FFmpeg 编码失败 / FFmpeg encode failed: {err[-500:]}")

    # 获取输出文件时长与大小 / Get output duration and size
    duration = await get_media_duration(output_mp4)
    size = Path(output_mp4).stat().st_size if Path(output_mp4).exists() else 0
    logger.info(f"编码完成 / Encode done: {output_mp4} ({duration:.1f}s, {size/1024/1024:.1f}MB)")
    return {"output": output_mp4, "duration": duration, "size_bytes": size}


async def get_media_duration(media_path: str) -> float:
    """获取媒体文件时长（秒）/ Get media duration in seconds

    Args:
        media_path: 媒体文件路径 / Media file path

    Returns:
        时长秒数，失败返回 0 / Duration in seconds, 0 on failure
    """
    try:
        out = await _run_ffprobe([
            "-v", "quiet", "-show_entries", "format=duration",
            "-of", "default=noprint_wrappers=1:nokey=1", media_path,
        ])
        return float(out) if out else 0.0
    except (ValueError, OSError) as e:
        logger.warning(f"获取时长失败 / Failed to get duration: {e}")
        return 0.0


# ============================================================================
# 音频拼接 / Audio Concatenation
# ============================================================================

async def concat_audio_clips(
    clips: list[tuple[str, float, float]],
    output: str,
    total_duration: float | None = None,
) -> str:
    """用 FFmpeg adelay+amix 按时间偏移拼接配音片段

    Concatenate audio clips with time offsets via FFmpeg adelay+amix.

    中文：每个片段按 start_time 偏移，用 adelay 延迟后 amix 混合。
    English: Each clip delayed by start_time via adelay, then mixed via amix.

    Args:
        clips: [(path, start_time, duration), ...] / clip list
        output: 输出文件路径 / Output path
        total_duration: 总时长（秒，保留参数供未来截断用）/ Total duration (reserved)

    Returns:
        输出文件路径 / Output path
    """
    if not clips:
        logger.warning("无音频片段可拼接 / No audio clips to concat")
        return output

    inputs: list[str] = []
    filter_parts: list[str] = []
    for i, (path, start, _dur) in enumerate(clips):
        inputs += ["-i", path]
        delay_ms = int(start * 1000)
        filter_parts.append(f"[{i}:a]adelay={delay_ms}|{delay_ms}[a{i}]")
    mix = "".join(f"[a{i}]" for i in range(len(clips)))
    # 中文：amix duration 合法值为 longest|shortest|first；此前误写 "long" 在新版
    #      FFmpeg（libavfilter 11+）会报 "Undefined constant" 导致 TTS 拼接失败。
    #      normalize=0 避免自动归一化导致音量衰减。
    # English: Valid amix duration values are longest|shortest|first; the old
    #          "long" typo fails with "Undefined constant" on FFmpeg 7+
    #          (libavfilter 11+), breaking TTS concat. normalize=0 avoids
    #          auto-normalization volume drop.
    filter_complex = (
        ";".join(filter_parts)
        + f";{mix}amix=inputs={len(clips)}:duration=longest:normalize=0"
    )

    cmd = ["-y"] + inputs + ["-filter_complex", filter_complex, output]
    rc, _out, err = await _run_ffmpeg(cmd)
    if rc != 0:
        raise RuntimeError(f"音频拼接失败 / Audio concat failed: {err[-500:]}")
    logger.info(f"音频拼接完成 / Audio concat done: {output}")
    return output


async def truncate_audio(input_path: str, output_path: str, duration: float) -> str:
    """截断音频到指定时长 / Truncate audio to given duration

    中文：用 ffmpeg `-t {duration}` 截断音频，避免配音溢出目标段落时长。
    English: Truncates audio with ffmpeg `-t {duration}` to avoid narration overflow.

    Args:
        input_path: 输入音频路径 / Input audio path
        output_path: 输出音频路径 / Output audio path
        duration: 目标时长（秒）/ Target duration in seconds

    Returns:
        输出文件路径 / Output path
    """
    if duration <= 0:
        return input_path
    cmd = ["-y", "-i", input_path, "-t", f"{duration:.3f}", "-c", "copy", output_path]
    rc, _out, err = await _run_ffmpeg(cmd)
    if rc != 0:
        # -c copy 某些容器不支持精确截断，回退重编码 / Fallback to re-encode if copy fails
        cmd = ["-y", "-i", input_path, "-t", f"{duration:.3f}", output_path]
        rc, _out, err = await _run_ffmpeg(cmd)
        if rc != 0:
            raise RuntimeError(f"音频截断失败 / Audio truncation failed: {err[-500:]}")
    logger.info(f"音频截断完成 / Audio truncated: {output_path} (<= {duration:.1f}s)")
    return output_path


# ============================================================================
# BGM 混音 / BGM Mixing
# ============================================================================

async def mix_bgm(
    narration_path: str,
    bgm_path: str,
    output_path: str,
    bgm_volume: float = 0.3,
) -> str:
    """将 BGM 背景音乐与配音混合 / Mix BGM background music with narration

    中文：将旁白配音与 BGM 背景音乐混合，BGM 循环填充至配音时长，
         BGM 音量可调（0.0-1.0），配音保持原音量。
         参考 MoneyPrinterTurbo 的背景音乐叠加功能。
    English: Mixes narration with BGM; BGM loops to fill narration duration,
             BGM volume adjustable (0.0-1.0), narration keeps original volume.
             References MoneyPrinterTurbo's BGM overlay feature.

    Args:
        narration_path: 配音音频路径 / Narration audio path
        bgm_path: BGM 音频路径 / BGM audio path
        output_path: 输出路径 / Output path
        bgm_volume: BGM 音量（0.0-1.0，默认0.3）/ BGM volume (0.0-1.0, default 0.3)

    Returns:
        输出文件路径 / Output path
    """
    if not Path(bgm_path).exists():
        raise FileNotFoundError(f"BGM 文件不存在 / BGM file not found: {bgm_path}")

    # 获取配音时长 / Get narration duration
    narration_duration = await get_media_duration(narration_path)

    # 中文：用 -stream_loop -1 让 BGM 循环，-t 截断到配音时长，
    #      用 amix 混合两路音频，BGM 用 volume 滤镜调整音量
    # English: -stream_loop -1 loops BGM, -t truncates to narration duration,
    #          amix mixes two audio streams, BGM volume adjusted via volume filter
    cmd = [
        "-y",
        "-i", narration_path,
        "-stream_loop", "-1",  # BGM 无限循环 / BGM infinite loop
        "-i", bgm_path,
        "-t", f"{narration_duration:.3f}",  # 截断到配音时长 / Truncate to narration duration
        "-filter_complex",
        # [0:a] 配音保持原音量；[1:a] BGM 调整音量后混合
        # [0:a] narration keeps volume; [1:a] BGM volume adjusted then mixed
        f"[0:a]volume=1.0[na];[1:a]volume={bgm_volume}[ba];[na][ba]amix=inputs=2:duration=first:normalize=0[a]",
        "-map", "[a]",
        # 中文：按输出扩展名选择编码器——MP3 容器不支持 AAC，写入会报
        #      "Invalid argument"；.mp3 用 libmp3lame，其余用 AAC。
        # English: pick encoder by output extension — the MP3 container cannot
        #          hold AAC (fails with "Invalid argument"); use libmp3lame for
        #          .mp3, AAC otherwise.
        *(
            ["-c:a", "libmp3lame"]
            if str(output_path).lower().endswith(".mp3")
            else ["-c:a", "aac"]
        ),
        "-b:a", "192k",
        output_path,
    ]
    rc, _out, err = await _run_ffmpeg(cmd)
    if rc != 0:
        raise RuntimeError(f"BGM 混音失败 / BGM mix failed: {err[-500:]}")
    logger.info(f"BGM 混音完成 / BGM mixed: {output_path} (BGM volume={bgm_volume})")
    return output_path
