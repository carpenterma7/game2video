"""
core_engine.services.video_recorder - 视频录制模块 / Video Recording Module

中文：用 Godot Movie Maker 模式非实时录制视频（AVI），保证帧率恒定。
     录制后由 postprocess.py 转码为 MP4。
English: Records video via Godot Movie Maker mode (non-realtime, AVI output),
         ensuring constant framerate. postprocess.py converts to MP4 later.

技术要点 / Technical notes:
    - --write-movie 输出 AVI（无损），--fixed-fps 保证非实时录制帧率恒定
      --write-movie outputs AVI (lossless), --fixed-fps ensures constant fps
    - 项目 project.godot 须配置 movie mode（见 GodotRunner.create_project_godot）
      Project must configure movie mode
    - 高分辨率(4K)时内存占用大，受系统内存限制
      High resolution (4K) uses lots of memory
"""

import logging
from typing import Any

from .godot_runner import GodotRunner

logger = logging.getLogger(__name__)


# ============================================================================
# 分辨率映射 / Resolution Mapping
# ============================================================================

RESOLUTIONS: dict[str, tuple[int, int]] = {
    "720p": (1280, 720),
    "1080p": (1920, 1080),
    "4k": (3840, 2160),
}


def get_resolution(name: str) -> tuple[int, int]:
    """获取分辨率尺寸 / Get resolution dimensions

    Args:
        name: 分辨率名（720p/1080p/4k）/ Resolution name

    Returns:
        (width, height)
    """
    return RESOLUTIONS.get(name, RESOLUTIONS["1080p"])


# ============================================================================
# VideoRecorder / 视频录制器
# ============================================================================

class VideoRecorder:
    """视频录制器 / Video Recorder

    中文：通过 GodotRunner 调用 Godot Movie Maker 模式录制视频。
    English: Records video via GodotRunner calling Godot Movie Maker mode.

    Usage:
        recorder = VideoRecorder(runner)
        result = await recorder.record(project_path, "output.avi", "1080p", 30)
        # result = {output, duration, returncode}
    """

    def __init__(self, runner: GodotRunner | None = None):
        """初始化 / Initialize

        Args:
            runner: GodotRunner 实例，None 用全局单例 / GodotRunner, None for global
        """
        from .godot_runner import get_godot_runner
        self.runner = runner or get_godot_runner()

    async def record(
        self,
        project_path: str,
        output_path: str,
        resolution: str | tuple[int, int] = "1080p",
        fps: int = 30,
        max_duration: float | None = None,
    ) -> dict[str, Any]:
        """录制视频，输出 AVI / Record video, output AVI

        中文：组装 `godot --write-movie {output} --resolution WxH --fixed-fps {fps}` 命令。
             项目需已配置 movie mode（project.godot 中 [movie] 段）。
             可选 max_duration 附加 --quit-after 帧数上限：LLM 生成的脚本若缺少
             退出逻辑会无限录制直到超时，帧数上限可硬性截断录制长度。
        English: Assembles `godot --write-movie {output} --resolution WxH --fixed-fps {fps}`.
                 Project must have movie mode configured.
                 Optional max_duration appends a --quit-after frame cap: LLM-generated
                 scripts may lack quit logic and record forever until timeout; the
                 frame cap hard-truncates the recording length.

        Args:
            project_path: Godot 项目目录 / Godot project directory
            output_path: 输出 AVI 文件路径 / Output AVI file path
            resolution: 分辨率名或 (w,h) 元组 / Resolution name or (w,h) tuple
            fps: 帧率 / Framerate
            max_duration: 最大录制时长（秒），None 不限制 / Max recording seconds, None = unlimited

        Returns:
            {output, duration, returncode, stdout, stderr}

        Raises:
            RuntimeError: 录制失败 / Recording failed
        """
        # 解析分辨率 / Parse resolution
        if isinstance(resolution, str):
            w, h = get_resolution(resolution)
        else:
            w, h = resolution

        # 组装录制命令 / Assemble record command
        # 中文：--write-movie 需要 GPU 渲染后端，不能用 --headless（否则 movie writer 崩溃）
        # English: --write-movie requires GPU rendering backend, cannot use --headless
        #          (otherwise movie writer crashes with signal 11)
        cmd = [
            "--write-movie", output_path,
            "--resolution", f"{w}x{h}",
            "--fixed-fps", str(fps),
        ]

        # 中文：帧数上限防无限录制；超时按最慢 ~5fps 渲染预算并加缓冲，且不低于默认
        # English: Frame cap prevents infinite recording; timeout budgeted at worst
        #          ~5fps rendering plus slack, never below the default
        timeout: int | None = None
        if max_duration and max_duration > 0:
            frames = max(1, int(max_duration * fps))
            cmd += ["--quit-after", str(frames)]
            timeout = max(600, int(frames / 5) + 120)
            logger.info(
                f"录制帧数上限 / Frame cap: {frames} 帧 / frames "
                f"(≈{max_duration:.0f}s@{fps}fps)"
            )

        logger.info(
            f"开始录制视频 / Starting video recording: {w}x{h}@{fps}fps → {output_path}"
        )

        # 中文：录制视频传 headless=False，使用 GPU 渲染；录制耗时与视频时长正相关
        # English: Pass headless=False for GPU rendering; recording time is proportional
        #          to video length
        result = await self.runner.run_command(
            project_path, cmd, headless=False, timeout=timeout,
        )
        if result["returncode"] != 0:
            raise RuntimeError(
                f"视频录制失败 / Video recording failed: {result['stderr'][:500]}"
            )

        # 中文：防御性校验——Godot MJPEG writer 打不开输出文件（如相对路径被
        #      解析到不存在的目录）时 exit code 仍为 0 且日志显示 "Done
        #      recording"，但一个字节都不会写入。此处校验文件真实存在且非空，
        #      把静默失败变成显式报错。
        # English: Defensive check — when Godot's MJPEG writer cannot open the
        #          output file (e.g. a relative path resolving to a missing
        #          directory), the exit code is still 0 and the log even says
        #          "Done recording", yet nothing is written. Verify the file
        #          actually exists and is non-empty to turn silent failure into
        #          a loud error.
        from pathlib import Path as _P
        out_file = _P(output_path)
        if not out_file.exists() or out_file.stat().st_size == 0:
            raise RuntimeError(
                "视频录制失败：Godot 返回成功但输出文件为空"
                " / Video recording failed: Godot exited 0 but the output "
                f"file is missing or empty: {output_path}. "
                f"stderr: {result['stderr'][:300]}"
            )

        # 估算时长：用实际录制帧数 / 实际录制 fps / Estimate: actual frames / actual fps
        duration = self._estimate_duration(result.get("stdout", ""), fps)

        logger.info(f"录制完成 / Recording done: {output_path} ({duration:.1f}s)")
        return {
            "output": output_path,
            "duration": duration,
            "returncode": result["returncode"],
            "stdout": result["stdout"],
            "stderr": result["stderr"],
        }

    def _estimate_duration(self, stdout: str, fps: int) -> float:
        """从 Godot 输出估算视频时长 / Estimate video duration from Godot output

        中文：Godot 录制时会输出帧数信息，用 实际帧数 / 实际录制 fps 估算时长
             （而非配置的 default_fps，避免配置与实际录制帧率不一致导致估算偏差）。
        English: Godot outputs frame info during recording; duration is estimated
                 as actual frames / actual recording fps (not config default_fps,
                 avoiding mismatch between config and real recording fps).
        """
        import re
        # 尝试匹配 "Movie written: ... (N frames)" / Try matching frame count
        m = re.search(r"\((\d+)\s*frames?\)", stdout)
        if m:
            frames = int(m.group(1))
            # 时长 = 实际帧数 / 实际录制 fps / Duration = actual frames / actual fps
            return frames / fps if fps > 0 else 0.0
        return 0.0
