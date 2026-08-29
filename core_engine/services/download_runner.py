"""
core_engine.services.download_runner - 子进程下载执行器 / Subprocess Download Runner

中文：异步运行下载脚本（download_runtimes.py / download_bgm.py 等），实时收集
     stdout/stderr，解析进度行，推送到 asyncio.Queue 供 SSE 端点消费。
     参考 renders.py 的 SSE 模式：模块级 dict 管理 task/queue/cancel。
     注：素材已全面代码化（零素材架构），不再有模型/贴图资产下载。
English: Runs download scripts (download_runtimes.py / download_bgm.py etc.) async,
         collects stdout/stderr in real-time, parses progress lines, pushes to
         asyncio.Queue for SSE endpoint consumption.
         Follows renders.py SSE pattern: module-level dicts for task/queue/cancel.
         Note: assets are now fully code-based (zero-material), no model/texture
         downloads remain.

用法 / Usage:
    from core_engine.services.download_runner import create_download_task, get_queue, cancel_download

    task_id = create_download_task("download_runtimes", ["--godot", "--force"])
    # SSE 端点消费 queue / SSE endpoint consumes queue
    queue = get_queue(task_id)
    cancel_download(task_id)  # 取消 / Cancel
"""

import asyncio
import json
import logging
import re
import sys
import uuid
from datetime import datetime
from pathlib import Path
from typing import Any

logger = logging.getLogger(__name__)

# ============================================================================
# 模块级任务管理（参考 renders.py 模式）/ Module-level task management
# ============================================================================

# 任务 ID → asyncio.Task / task_id → asyncio.Task
_download_tasks: dict[str, asyncio.Task] = {}
# 任务 ID → asyncio.Queue（SSE 消费）/ task_id → asyncio.Queue (SSE consumes)
_download_queues: dict[str, asyncio.Queue] = {}
# 任务 ID → asyncio.Event（取消信号）/ task_id → asyncio.Event (cancel signal)
_download_cancels: dict[str, asyncio.Event] = {}


# ============================================================================
# 进度解析正则 / Progress parsing regex
# ============================================================================

# 匹配 urllib 下载进度格式: "  45232 KB / 129725 KB  ( 35%)"
# Matches urllib download progress format
_PROGRESS_RE = re.compile(r"(\d+)\s*KB\s*/\s*(\d+)\s*KB\s*\((\d+)%\)")


# ============================================================================
# 公开 API / Public API
# ============================================================================

def create_download_task(
    script: str,
    args: list[str],
    cwd: Path | None = None,
    env: dict[str, str] | None = None,
) -> str:
    """创建下载任务 / Create a download task

    中文：启动异步下载子进程，返回任务 ID。调用方可通过 get_queue(task_id)
         获取 Queue 并通过 SSE 推送给前端。
    English: Starts an async download subprocess, returns task ID. Caller can
             get_queue(task_id) and push events to frontend via SSE.

    Args:
        script: 脚本名称 ("download_runtimes" / "download_bgm" / "download_tts_models" / "install_module")
                Script name
        args: 脚本参数列表 / Script argument list
        cwd: 工作目录，None 则用 PROJECT_ROOT / Working dir, None for PROJECT_ROOT
        env: 额外环境变量 / Additional environment variables
    Returns:
        任务 ID（8 字符十六进制）/ Task ID (8-char hex)
    """
    task_id = str(uuid.uuid4())[:8]
    queue: asyncio.Queue = asyncio.Queue()
    _download_queues[task_id] = queue
    _download_cancels[task_id] = asyncio.Event()

    task = asyncio.create_task(_run_download(task_id, script, args, cwd, env))
    _download_tasks[task_id] = task
    logger.info(f"下载任务已创建 / Download task created: {task_id} ({script} {' '.join(args)})")
    return task_id


def cancel_download(task_id: str) -> bool:
    """取消下载任务 / Cancel download task

    中文：设置取消信号，子进程读取循环检测到后 kill 进程。
    English: Sets cancel signal; subprocess read loop detects it and kills process.

    Args:
        task_id: 任务 ID / Task ID
    Returns:
        是否成功发送取消信号 / Whether cancel signal was sent
    """
    event = _download_cancels.get(task_id)
    if event:
        event.set()
        logger.info(f"下载任务取消信号已发送 / Download cancel signal sent: {task_id}")
        return True
    return False


def get_queue(task_id: str) -> asyncio.Queue | None:
    """获取任务的 Queue / Get task Queue

    Args:
        task_id: 任务 ID / Task ID
    Returns:
        asyncio.Queue 或 None（任务不存在）/ asyncio.Queue or None
    """
    return _download_queues.get(task_id)


def get_task_status(task_id: str) -> str:
    """获取任务状态 / Get task status

    Args:
        task_id: 任务 ID / Task ID
    Returns:
        "running" / "done" / "not_found"
    """
    task = _download_tasks.get(task_id)
    if task is None:
        return "not_found"
    if task.done():
        return "done"
    return "running"


# ============================================================================
# 内部实现 / Internal implementation
# ============================================================================

async def _run_download(
    task_id: str,
    script: str,
    args: list[str],
    cwd: Path | None,
    env: dict[str, str] | None,
) -> None:
    """执行下载脚本并推送进度 / Execute download script and push progress

    中文：启动子进程，逐行读取 stdout，解析进度行和日志行，推送到 Queue。
         完成后推送 done/failed 事件，延迟清理任务资源。
    English: Starts subprocess, reads stdout line by line, parses progress and log
             lines, pushes to Queue. Pushes done/failed event, delays resource cleanup.
    """
    queue = _download_queues[task_id]
    cancel_event = _download_cancels[task_id]

    # 解析脚本路径 / Resolve script path
    from ..core.paths import PROJECT_ROOT
    if script == "download_runtimes":
        script_path = PROJECT_ROOT / "scripts" / "download_runtimes.py"
    elif script == "download_bgm":
        script_path = PROJECT_ROOT / "scripts" / "download_bgm.py"
    elif script == "download_tts_models":
        script_path = PROJECT_ROOT / "scripts" / "download_tts_models.py"
    elif script == "install_module":
        script_path = PROJECT_ROOT / "scripts" / "install_module.py"
    else:
        await _push_event(queue, "error", f"未知脚本 / Unknown script: {script}")
        await _push_event(queue, "done", "")
        await _cleanup_task(task_id)
        return

    if not script_path.exists():
        await _push_event(queue, "error", f"脚本不存在 / Script not found: {script_path}")
        await _push_event(queue, "done", "")
        await _cleanup_task(task_id)
        return

    # 构建完整命令 / Build full command
    cmd = [sys.executable, str(script_path)] + args

    await _push_event(queue, "status", f"启动下载 / Starting: {script} {' '.join(args)}")
    logger.info(f"[download_runner] 启动子进程 / Starting subprocess: {' '.join(cmd)}")

    try:
        # 合并环境变量 / Merge environment variables
        proc_env = None
        if env:
            proc_env = {**dict(__import__('os').environ), **env}

        proc = await asyncio.create_subprocess_exec(
            *cmd,
            cwd=str(cwd) if cwd else str(PROJECT_ROOT),
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.STDOUT,  # 合并 stderr 到 stdout / Merge stderr to stdout
            env=proc_env,
        )

        # 逐行读取 stdout / Read stdout line by line
        assert proc.stdout is not None
        while True:
            # 检查取消信号 / Check cancel signal
            if cancel_event.is_set():
                proc.kill()
                await _push_event(queue, "status", "下载已取消 / Download cancelled")
                break

            line_bytes = await proc.stdout.readline()
            if not line_bytes:
                break

            line = line_bytes.decode("utf-8", errors="replace").rstrip("\r\n")
            if not line:
                continue

            # 解析进度行 / Parse progress line
            match = _PROGRESS_RE.search(line)
            if match:
                current_kb = int(match.group(1))
                total_kb = int(match.group(2))
                percent = int(match.group(3))
                await _push_event(
                    queue, "progress", line,
                    progress=percent / 100.0,
                    detail=f"{current_kb}KB / {total_kb}KB",
                )
            else:
                # 普通日志行，推断级别 / Regular log line, infer level
                level = _infer_log_level(line)
                await _push_event(queue, "log", line, detail=level)

        await proc.wait()

        # 推送最终状态 / Push final status
        if not cancel_event.is_set():
            if proc.returncode == 0:
                await _push_event(queue, "status", "下载完成 / Download completed successfully")
                await _push_event(queue, "done", "")
            else:
                await _push_event(
                    queue, "error",
                    f"下载失败，退出码 / Download failed, exit code: {proc.returncode}",
                )
                await _push_event(queue, "done", "")

    except FileNotFoundError as e:
        await _push_event(queue, "error", f"可执行文件未找到 / Executable not found: {e}")
        await _push_event(queue, "done", "")
    except Exception as e:
        await _push_event(queue, "error", f"下载异常 / Download exception: {e}")
        await _push_event(queue, "done", "")
    finally:
        await _cleanup_task(task_id)


async def _push_event(
    queue: asyncio.Queue,
    event_type: str,
    message: str,
    progress: float | None = None,
    detail: str | None = None,
) -> None:
    """推送事件到 Queue / Push event to Queue

    Args:
        queue: 目标 Queue / Target Queue
        event_type: 事件类型 (log/progress/status/error/done)
                    Event type (log/progress/status/error/done)
        message: 事件消息 / Event message
        progress: 进度 0.0-1.0（仅 progress 类型）/ Progress 0.0-1.0 (progress type only)
        detail: 详情（log 类型为级别 info/warning/error/success）/ Detail (log level)
    """
    event = {
        "type": event_type,
        "message": message,
        "progress": progress,
        "detail": detail,
        "timestamp": datetime.now().isoformat(),
    }
    await queue.put(event)


def _infer_log_level(line: str) -> str:
    """从日志行推断级别 / Infer log level from line content

    Args:
        line: 日志行文本 / Log line text
    Returns:
        "info" / "warning" / "error" / "success"
    """
    if "ERROR" in line or "失败" in line or "failed" in line.lower() or "Traceback" in line:
        return "error"
    if "WARNING" in line or "警告" in line or "warning" in line.lower():
        return "warning"
    if "✓" in line or "成功" in line or "success" in line.lower() or "completed" in line.lower():
        return "success"
    return "info"


async def _cleanup_task(task_id: str) -> None:
    """延迟清理任务资源 / Delayed task resource cleanup

    中文：延迟 30 秒清理，允许 SSE 客户端重连后消费最后的事件。
    English: Delays cleanup by 30s to allow SSE client reconnection to consume final events.
    """
    await asyncio.sleep(30)
    _download_tasks.pop(task_id, None)
    _download_queues.pop(task_id, None)
    _download_cancels.pop(task_id, None)
    logger.debug(f"下载任务资源已清理 / Download task resources cleaned: {task_id}")
