"""
core_engine.api.llm_tasks - LLM 任务接口（含 SSE 日志推送）/ LLM Task API (with SSE logs)

中文：为 Studio 面板提供 LLM 交互任务的异步执行与 SSE 日志流。
     任务类型：story_gen（故事线生成）、asset_gen（素材生成）、code_gen（驱动代码生成）。
     模式：POST 创建任务 → 异步执行 → GET SSE 订阅日志流 → GET 结果。
English: Provides async LLM interaction tasks with SSE log streaming for Studio panels.
         Task types: story_gen, asset_gen, code_gen.
         Pattern: POST create → async run → GET SSE subscribe logs → GET result.

接口 / Endpoints:
    POST /api/llm-tasks                  创建 LLM 任务（202 Accepted）/ Create LLM task
    GET  /api/llm-tasks/{id}/events      SSE 日志流 / SSE log stream
    GET  /api/llm-tasks/{id}/result      获取任务结果 / Get task result
"""

import asyncio
import json
import logging
import uuid
from datetime import datetime
from typing import Any

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, Field
from sse_starlette.sse import EventSourceResponse

from ..db import repositories as repo
from .middleware import error_response, get_lang

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/llm-tasks", tags=["llm-tasks"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class CreateLlmTaskRequest(BaseModel):
    """创建 LLM 任务请求 / Create LLM task request

    中文：指定任务类型与参数，系统异步执行并通过 SSE 推送日志。
    English: Specifies task type and params; system runs async and pushes logs via SSE.

    Attributes:
        project_id: 关联项目 ID / Associated project ID
        task_type: 任务类型 "story_gen"|"asset_gen"|"code_gen" / Task type
        lang: 语言 "zh"/"en"，影响系统提示词 / Language, affects system prompt
        description: 故事描述（story_gen 必填）/ Story description (required for story_gen)
        asset_prompt: 素材要求（asset_gen 必填）/ Asset requirements (required for asset_gen)
        story_options: 故事生成选项（场景数/时长/风格等，story_gen 用，并持久化到项目供 code_gen 使用）
                       Story generation options (scene count/duration/style, used by story_gen,
                       persisted to project for code_gen)
    """
    project_id: str
    task_type: str = Field(..., pattern="^(story_gen|asset_gen|code_gen)$")
    lang: str = "zh"
    description: str | None = None
    asset_prompt: str | None = None
    story_options: dict[str, Any] | None = None


# ============================================================================
# SSE 基础设施 / SSE Infrastructure
# ============================================================================

# task_id → asyncio.Queue：SSE 日志推送通道 / SSE log channel
_llm_task_queues: dict[str, asyncio.Queue] = {}
# task_id → 最终结果 / Final results
_llm_task_results: dict[str, dict[str, Any]] = {}
# task_id → 异步任务 / Async tasks
_running_llm_tasks: dict[str, asyncio.Task] = {}


def _get_llm_queue(task_id: str) -> asyncio.Queue:
    """获取或创建任务的日志队列 / Get or create log queue for a task"""
    if task_id not in _llm_task_queues:
        _llm_task_queues[task_id] = asyncio.Queue(maxsize=200)
    return _llm_task_queues[task_id]


async def _push_llm_log(task_id: str, level: str, message: str) -> None:
    """推送日志事件到 SSE 队列 / Push log event to SSE queue

    中文：将日志事件放入队列，供 SSE 端点转发给前端。
         队列满时丢弃最旧事件，保证不阻塞任务执行。
    English: Puts log event into queue for SSE endpoint to forward to frontend.
             Drops oldest event when queue is full to avoid blocking task execution.
    """
    queue = _llm_task_queues.get(task_id)
    if queue:
        event = {
            "type": "log",
            "level": level,
            "message": message,
            "timestamp": datetime.now().isoformat(),
        }
        try:
            queue.put_nowait(event)
        except asyncio.QueueFull:
            # 队列满，丢弃最旧事件 / Queue full, drop oldest
            try:
                queue.get_nowait()
                queue.put_nowait(event)
            except asyncio.QueueEmpty:
                pass


async def _push_llm_result(task_id: str, result: dict[str, Any]) -> None:
    """推送结果事件并存储 / Push result event and store"""
    _llm_task_results[task_id] = result
    queue = _llm_task_queues.get(task_id)
    if queue:
        event = {
            "type": "result",
            "data": result,
            "timestamp": datetime.now().isoformat(),
        }
        try:
            queue.put_nowait(event)
        except asyncio.QueueFull:
            pass


async def _push_llm_done(task_id: str, success: bool, error: str | None = None) -> None:
    """推送完成事件 / Push done event"""
    queue = _llm_task_queues.get(task_id)
    if queue:
        event = {
            "type": "done",
            "success": success,
            "error": error,
            "timestamp": datetime.now().isoformat(),
        }
        try:
            queue.put_nowait(event)
        except asyncio.QueueFull:
            pass


# ============================================================================
# 任务执行 / Task Execution
# ============================================================================

async def _run_llm_task(task_id: str, req: CreateLlmTaskRequest) -> None:
    """异步执行 LLM 任务 / Run LLM task asynchronously

    中文：根据任务类型调用对应的执行器，推送日志与结果。
    English: Calls the appropriate runner based on task type, pushes logs and results.
    """
    from ..services.llm_task_runner import get_llm_task_runner

    runner = get_llm_task_runner()

    # 日志回调 / Log callback
    async def log_cb(level: str, message: str) -> None:
        await _push_llm_log(task_id, level, message)

    try:
        if req.task_type == "story_gen":
            if not req.description:
                await log_cb("error", "缺少故事描述 / Missing description")
                await _push_llm_done(task_id, False, "Missing description")
                return
            story = await runner.run_story_gen(
                req.project_id, req.description, req.lang, log_cb,
                story_options=req.story_options,
            )
            await _push_llm_result(task_id, {"story": story})
            await _push_llm_done(task_id, True)

        elif req.task_type == "asset_gen":
            if not req.asset_prompt:
                await log_cb("error", "缺少素材要求 / Missing asset_prompt")
                await _push_llm_done(task_id, False, "Missing asset_prompt")
                return
            assets = await runner.run_asset_gen(req.project_id, req.asset_prompt, req.lang, log_cb)
            await _push_llm_result(task_id, {"assets": assets})
            await _push_llm_done(task_id, True)

        elif req.task_type == "code_gen":
            result = await runner.run_code_gen(req.project_id, req.lang, log_cb)
            await _push_llm_result(task_id, result)
            await _push_llm_done(task_id, True)

    except Exception as e:
        logger.error(f"LLM 任务失败 / LLM task failed [{task_id}]: {e}", exc_info=True)
        await log_cb("error", f"任务失败 / Task failed: {e}")
        await _push_llm_done(task_id, False, str(e))


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.post("", status_code=202, summary="创建 LLM 任务 / Create LLM task")
async def create_llm_task(req: CreateLlmTaskRequest, request: Request) -> dict[str, Any]:
    """创建 LLM 任务 / Create LLM task

    中文：创建并异步启动 LLM 任务，立即返回 task_id。
         客户端可通过 GET /api/llm-tasks/{task_id}/events 订阅 SSE 日志流。
    English: Creates and starts LLM task async, returns task_id immediately.
             Client subscribes to SSE logs via GET /api/llm-tasks/{task_id}/events.
    """
    # 校验项目存在 / Validate project exists
    project = await repo.get_project(req.project_id)
    if not project:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {req.project_id}"),
        )

    # 从请求头覆盖语言（若未在 body 中指定）/ Override lang from header if not in body
    if not req.lang or req.lang == "zh":
        req.lang = get_lang(request)

    task_id = str(uuid.uuid4())
    _get_llm_queue(task_id)

    # 异步启动任务 / Start task async
    task = asyncio.create_task(_run_llm_task(task_id, req))
    _running_llm_tasks[task_id] = task

    logger.info(f"LLM 任务已创建 / LLM task created: {task_id} (type={req.task_type}, project={req.project_id})")

    return {
        "task_id": task_id,
        "status": "queued",
        "task_type": req.task_type,
        "events_url": f"/api/llm-tasks/{task_id}/events",
    }


@router.get("/{task_id}/events", summary="SSE 日志流 / SSE log stream")
async def llm_task_events(task_id: str, request: Request):
    """SSE 日志流 / SSE log stream

    中文：客户端订阅后实时收到日志事件和最终结果。
         任务完成后流自动关闭。
    English: Client subscribes to receive real-time log events and final result.
             Stream auto-closes when task completes.
    """
    if task_id not in _llm_task_queues:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"任务不存在 / Task not found: {task_id}"),
        )

    queue = _llm_task_queues[task_id]

    async def event_generator():
        """SSE 事件生成器 / SSE event generator"""
        # 若任务已完成，推送最终结果后结束 / If task already done, push final and exit
        if task_id in _llm_task_results:
            result = _llm_task_results[task_id]
            # 发送完整事件对象（含 type/data/timestamp），前端通过 event.data 访问结果
            # Send full event object (with type/data/timestamp), frontend accesses via event.data
            yield {
                "event": "result",
                "data": json.dumps({"type": "result", "data": result, "timestamp": datetime.now().isoformat()}, ensure_ascii=False, default=str),
            }
            yield {
                "event": "done",
                "data": json.dumps({"type": "done", "success": True, "error": None, "timestamp": datetime.now().isoformat()}, ensure_ascii=False),
            }
            return

        try:
            while True:
                if await request.is_disconnected():
                    logger.info(f"SSE 客户端断连 / SSE client disconnected: {task_id}")
                    break

                try:
                    event = await asyncio.wait_for(queue.get(), timeout=15.0)
                except asyncio.TimeoutError:
                    # 推送心跳 / Push ping
                    yield {"event": "ping", "data": ""}
                    continue

                event_type = event.get("type", "log")
                if event_type == "log":
                    yield {
                        "event": "log",
                        "data": json.dumps(event, ensure_ascii=False),
                    }
                elif event_type == "result":
                    # 发送完整事件对象（含 type/data/timestamp），前端通过 event.data 访问结果
                    # Send full event object, frontend accesses result via event.data
                    yield {
                        "event": "result",
                        "data": json.dumps(event, ensure_ascii=False, default=str),
                    }
                elif event_type == "done":
                    yield {
                        "event": "done",
                        "data": json.dumps(event, ensure_ascii=False),
                    }
                    break
        finally:
            # 清理队列（保留结果供重连查询）/ Clean up queue (keep result for reconnect)
            _llm_task_queues.pop(task_id, None)
            _running_llm_tasks.pop(task_id, None)

    return EventSourceResponse(event_generator())


@router.get("/{task_id}/result", summary="获取任务结果 / Get task result")
async def get_llm_task_result(task_id: str, request: Request) -> dict[str, Any]:
    """获取 LLM 任务结果 / Get LLM task result

    中文：返回任务的最终结果。若任务仍在进行中，返回 status=running。
    English: Returns task final result. If still running, returns status=running.
    """
    if task_id in _llm_task_results:
        return {
            "task_id": task_id,
            "status": "done",
            "result": _llm_task_results[task_id],
        }

    if task_id in _running_llm_tasks:
        return {
            "task_id": task_id,
            "status": "running",
        }

    raise HTTPException(
        status_code=404,
        detail=error_response("NOT_FOUND", f"任务不存在 / Task not found: {task_id}"),
    )
