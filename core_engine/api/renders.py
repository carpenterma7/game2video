"""
core_engine.api.renders - 渲染任务接口（含 SSE 进度推送）/ Render Task API (with SSE)

中文：核心业务接口，提交生成任务后异步执行渲染管线，通过 SSE 实时推送进度。
     管线流程：agent 生成代码 → 测试修复 → 录制视频/导出游戏 → 后期合成。
English: Core business API; submits generation task, runs render pipeline async,
         pushes progress in real-time via SSE.
         Pipeline: agent generate → test & repair → record video/export game → post-process.

接口 / Endpoints:
    POST /api/renders                  提交渲染任务（202 Accepted）/ Submit render task
    GET  /api/renders                  分页列出渲染任务 / List renders (paginated)
    GET  /api/renders/{id}             查询渲染状态 / Query render status
    GET  /api/renders/{id}/events      SSE 进度流 / SSE progress stream
    POST /api/renders/{id}/cancel      取消渲染任务 / Cancel render task
    GET  /api/renders/{id}/result      获取渲染结果 / Get render result

技术要点 / Technical notes:
    - 渲染任务用 asyncio.create_task 异步执行，立即返回 render_id（202 Accepted）
    - SSE 用 sse-starlette 的 EventSourceResponse（自动处理心跳/断连）
    - 进度通过 asyncio.Queue 从 pipeline 推送到 SSE，解耦生产者与消费者
    - 客户端断连后 Queue 仍存在（可重连），任务完成后清理
"""

import asyncio
import json
import logging
import uuid
from datetime import datetime
from pathlib import Path
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel, Field
from sse_starlette.sse import EventSourceResponse

from ..db import repositories as repo
from ..core.paths import get_projects_dir, get_outputs_dir
from ..core.config import get_config
from .middleware import error_response, get_lang

# 使用 SDK 模型（与 API 共享）/ Use SDK models (shared with API)
from game2video.models import ProgressEvent

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/renders", tags=["renders"])


def _estimate_render_cost(prompt: str, dry_run: bool) -> float:
    """根据当前 LLM 模型单价估算渲染成本 / Estimate render cost from current LLM model price

    中文：基于 pricing 模块的单价与假设的 token 用量估算整条管线成本。
         dry_run 仅生成代码；完整管线包含生成 + 多轮修复调用，故按更大 token 量估算。
    English: Estimates whole-pipeline cost from pricing module unit prices and assumed token usage.
             dry_run generates code only; full pipeline includes generation + multiple repair
             rounds, so a larger token budget is assumed.
    """
    from ..services.llm import pricing
    from ..core.config import get_llm_provider_config

    # 取当前激活 Provider 的模型名 / Get current active provider's model name
    try:
        provider_cfg = get_llm_provider_config()
        model = provider_cfg.model
    except Exception:
        # Provider 未配置时用 pricing 默认估值 / Use pricing default when provider unset
        model = ""

    # 粗略估算输入 token（中文约 1 token/字符，英文约 0.25，取折中）
    # Rough input token estimate (~1 tok/char CN, ~0.25 EN, take middle)
    estimated_input_tokens = max(len(prompt) // 2, 500)
    # dry_run 仅生成代码；完整管线含修复循环与多次 LLM 调用
    # dry_run code-only; full pipeline includes repair loop & multiple LLM calls
    estimated_output_tokens = 4000 if dry_run else 12000

    cost = pricing.calc_cost(model, estimated_input_tokens, estimated_output_tokens)
    # 本地模型（如 Ollama）零成本，给一个非零占位以便前端展示
    # Local models (e.g. Ollama) are zero-cost; use a small non-zero placeholder for UI
    if cost == 0.0:
        return 0.0
    return round(cost, 4)


# ============================================================================
# 请求/响应模型 / Request/Response Models
# ============================================================================

class CreateRenderRequest(BaseModel):
    """提交渲染任务请求 / Submit render task request

    中文：提交一个生成任务，系统异步执行渲染管线。
         支持故事线驱动的两遍装配（Stage 0 故事→提示词 + Stage 0.5 资产生成）。
    English: Submits a generation task, system runs render pipeline async.
             Supports story-driven two-pass assembly (Stage 0 story→prompt + Stage 0.5 asset gen).

    Attributes:
        project_id: 关联项目 ID / Associated project ID
        prompt: 用户需求（若项目已有 prompt，可不提供）/ User prompt
        template_id: 模板 ID（可选）/ Template ID (optional)
        output_modes: 输出模式 ["video","game"] / Output modes
        resolution: 分辨率 / Resolution
        fps: 帧率 / FPS
        lang: 内容语言（影响 TTS 语音）/ Content language (affects TTS voice)
        dry_run: 仅生成代码不渲染 / Generate code only, no render
        story: 故事线（覆盖项目 story）/ Storyline (overrides project story)
        dimension: 维度 "2d"/"3d" / Dimension
        llm_roles: 项目级 LLM 角色映射 / Project-level LLM role mapping
        skill_config: 技能配置 / Skill config
        asset_config: 资产生成配置 / Asset generation config
        fill_values: 模板填充值 / Template fill values
    """
    project_id: str
    prompt: str | None = None
    template_id: str | None = None
    output_modes: list[str] = Field(default_factory=lambda: ["video", "game"])
    resolution: str = "1080p"
    fps: int = 30
    lang: str | None = None
    dry_run: bool = False
    # Studio 工作台新字段 / Studio new fields
    story: str | None = None
    dimension: str = "3d"
    llm_roles: dict[str, str] | None = None
    skill_config: dict[str, Any] | None = None
    asset_config: dict[str, Any] | None = None
    fill_values: dict[str, str] | None = None
    # 预生成代码 / Pre-generated code
    # 中文：若为 True，使用项目 generated_code 字段中预先生成的代码，跳过 Stage 0+1
    # English: If True, uses the project's pre-generated code, skipping Stage 0+1
    use_generated_code: bool = False
    # 渲染选项（TTS/字幕/BGM/视频合成）/ Render options (TTS/subtitle/BGM/video composition)
    # 中文：参考 MoneyPrinterTurbo，支持 TTS 引擎/语音/语速/音量、字幕样式、BGM 混音、视频码率等
    # English: Reference MoneyPrinterTurbo, supports TTS engine/voice/rate/volume,
    #          subtitle style, BGM mixing, video bitrate, etc.
    render_options: dict[str, Any] | None = None
    # 批量生成 / Batch generation
    # 中文：同一 prompt 生成多个版本（不同 seed），用户择优。默认 1（单次）。
    #      支持 1-5。>1 时会生成 N 个 render，返回 render_ids 列表。
    # English: Generate multiple variants from the same prompt (different seeds).
    #          Default 1 (single). Supports 1-5. >1 spawns N renders, returns render_ids list.
    batch_count: int = Field(1, ge=1, le=5, description="批量生成版本数 / Number of variants")


# ============================================================================
# 进度队列与任务管理 / Progress Queues & Task Management
# ============================================================================

# render_id → asyncio.Queue：SSE 进度推送通道 / SSE progress channel
_progress_queues: dict[str, asyncio.Queue] = {}

# render_id → asyncio.Task：持有任务引用以便取消 / Task reference for cancellation
_running_tasks: dict[str, asyncio.Task] = {}

# SSE 事件队列最大容量，防止消费者断连时无限积压导致内存泄漏
# Max capacity of SSE event queue, prevents unbounded backlog & memory leak on disconnect
_SSE_QUEUE_MAXSIZE = 100


def _get_queue(render_id: str) -> asyncio.Queue:
    """获取或创建进度队列 / Get or create progress queue

    中文：若队列不存在则创建（用于客户端在任务提交前订阅）。
         队列设置 maxsize 上限，防止消费者断连后事件无限积压导致内存泄漏。
    English: Creates queue if not exists (for client subscribing before task submission).
             A maxsize cap prevents unbounded event backlog & memory leak when consumer disconnects.
    """
    if render_id not in _progress_queues:
        _progress_queues[render_id] = asyncio.Queue(maxsize=_SSE_QUEUE_MAXSIZE)
    return _progress_queues[render_id]


async def _push_progress(render_id: str, event: ProgressEvent) -> None:
    """推送进度事件到队列 / Push progress event to queue

    中文：将进度事件放入队列，同时更新数据库中的渲染状态。
         若队列已满（消费者断连积压），丢弃最旧事件以保证最新进度入队，避免阻塞管线。
    English: Puts progress event into queue and updates render status in DB.
             If queue is full (consumer-disconnected backlog), drops the oldest event
             so the latest progress can be enqueued without blocking the pipeline.
    """
    queue = _progress_queues.get(render_id)
    if queue:
        try:
            queue.put_nowait(event)
        except asyncio.QueueFull:
            # 队列已满：丢弃最旧事件后重试入队 / Queue full: drop oldest then retry enqueue
            try:
                queue.get_nowait()
            except asyncio.QueueEmpty:
                pass
            try:
                queue.put_nowait(event)
            except asyncio.QueueFull:
                logger.warning(
                    f"进度队列仍满，丢弃事件 / Progress queue still full, dropping event: "
                    f"{render_id} stage={event.stage}"
                )

    # 同步更新数据库状态 / Sync update DB status
    status_map = {
        "story": "agent",       # 故事分析阶段，DB 仍记为 agent / Story stage, DB still "agent"
        "asset_gen": "agent",   # 素材生成阶段，DB 仍记为 agent / Asset gen stage, DB still "agent"
        "agent": "agent",
        "test": "testing",
        "render": "rendering",
        "postprocess": "postprocess",
        "done": "done",
        "failed": "failed",
    }
    db_status = status_map.get(event.stage, "agent")
    try:
        update_kwargs: dict[str, Any] = {
            "status": db_status,
            "stage": event.message,
            "progress": event.progress,
        }
        if event.attempts is not None:
            update_kwargs["repair_attempts"] = event.attempts
        if event.stage == "done":
            update_kwargs["completed_at"] = datetime.now().isoformat()
        if event.stage == "failed":
            update_kwargs["error_log"] = event.detail or event.message
            update_kwargs["completed_at"] = datetime.now().isoformat()
        await repo.update_render(render_id, **update_kwargs)
    except Exception as e:
        logger.warning(f"更新渲染状态失败 / Failed to update render status: {e}")


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.post("", status_code=202, summary="提交渲染任务 / Submit render task")
async def create_render(req: CreateRenderRequest, request: Request) -> dict[str, Any]:
    """提交渲染任务 / Submit render task

    中文：创建渲染任务并异步启动渲染管线，立即返回 render_id。
         客户端可通过 GET /api/renders/{id}/events 订阅 SSE 进度。
    English: Creates render task and starts pipeline async, returns render_id immediately.
             Client can subscribe to SSE progress via GET /api/renders/{id}/events.
    """
    # 校验项目存在并获取 prompt / Validate project exists and get prompt
    project = await repo.get_project(req.project_id)
    if not project:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"项目不存在 / Project not found: {req.project_id}"),
        )

    # 确定 prompt / Determine prompt
    prompt = req.prompt or project.get("prompt")
    if not prompt:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_REQUEST", "缺少 prompt / Missing prompt"),
        )

    # 确定模板 / Determine template
    template_id = req.template_id or project.get("template_id")

    # 确定故事线与维度（优先级：req > project > 默认）/ Determine story & dimension
    story = req.story or project.get("story")
    dimension = req.dimension or project.get("dimension") or "3d"
    # 项目级 LLM 角色映射（req 覆盖 project 的 JSON 字符串）/ Project LLM roles
    llm_roles = req.llm_roles
    if not llm_roles and project.get("llm_roles"):
        try:
            llm_roles = json.loads(project["llm_roles"])
        except (json.JSONDecodeError, TypeError):
            llm_roles = None
    # 资产生成配置（req 覆盖 project 的 JSON 字符串）/ Asset gen config
    asset_config = req.asset_config
    if not asset_config and project.get("asset_config"):
        try:
            asset_config = json.loads(project["asset_config"])
        except (json.JSONDecodeError, TypeError):
            asset_config = None
    # 技能配置（req 覆盖 project 的 JSON 字符串）/ Skill config (enable/disable)
    skill_config = req.skill_config
    if not skill_config and project.get("skill_config"):
        try:
            skill_config = json.loads(project["skill_config"])
        except (json.JSONDecodeError, TypeError):
            skill_config = None

    # 预生成代码 / Pre-generated code
    # 中文：若 use_generated_code=True 且项目有 generated_code 字段，传入管线跳过 Stage 0+1
    # English: If use_generated_code=True and project has generated_code, pass to pipeline to skip Stage 0+1
    generated_code_raw = None
    if req.use_generated_code and project.get("generated_code"):
        generated_code_raw = project["generated_code"]
        logger.info(
            f"使用预生成代码 / Using pre-generated code: project={req.project_id} "
            f"({len(generated_code_raw)} chars)"
        )

    # 创建渲染任务记录 / Create render task record(s)
    # 中文：batch_count > 1 时创建多个 render（同一 prompt 不同版本）
    # English: When batch_count > 1, create multiple renders (same prompt, different variants)
    output_modes_str = ",".join(req.output_modes)
    render_ids: list[str] = []
    tasks_to_start: list[tuple[str, Any]] = []  # (render_id, pipeline_task)

    for variant_idx in range(req.batch_count):
        rid = str(uuid.uuid4())
        render_ids.append(rid)
        await repo.create_render(
            render_id=rid,
            project_id=req.project_id,
            output_modes=output_modes_str,
            resolution=req.resolution,
            fps=req.fps,
        )
        # 创建进度队列 / Create progress queue
        _get_queue(rid)

        # 中文：批量模式下为每个变体注入 batch_index 信息（用于 LLM seed 变化）
        # English: In batch mode, inject batch_index to vary LLM seed per variant
        variant_req = req.model_copy() if req.batch_count > 1 else req
        if req.batch_count > 1:
            # 中文：通过 render_options 注入 variant 信息，LLM 会感知到
            # English: Inject variant info via render_options; LLM will perceive it
            variant_opts = dict(req.render_options or {})
            variant_opts["_batch_index"] = variant_idx
            variant_opts["_batch_total"] = req.batch_count
            # 中文：变体提示词加入轻微差异（不同的创意方向）
            # English: Add slight prompt variation (different creative directions)
            variant_hints = [
                "",  # 第一个变体用原始 prompt / First variant uses original prompt
                "（更生动的视觉表现 / more vivid visuals）",
                "（更紧凑的节奏 / tighter pacing）",
                "（更丰富的细节 / more details）",
                "（不同的视角 / different perspective）",
            ]
            if variant_idx < len(variant_hints):
                variant_opts["_variant_hint"] = variant_hints[variant_idx]
            variant_req = req.model_copy(update={"render_options": variant_opts})

        # 暂存启动参数（稍后统一启动，便于失败回滚）/ Stage start params (start later for rollback)
        tasks_to_start.append((rid, variant_req))

    # 更新项目状态为 active / Update project status to active
    await repo.update_project(req.project_id, status="active")

    # 异步启动所有渲染管线 / Start all render pipelines async
    for rid, variant_req in tasks_to_start:
        task = asyncio.create_task(_run_pipeline(
            rid, variant_req, prompt, template_id,
            story=story, dimension=dimension,
            llm_roles=llm_roles, asset_config=asset_config,
            skill_config=skill_config,
            generated_code_raw=generated_code_raw,
            render_options=variant_req.render_options,
        ))
        _running_tasks[rid] = task

    logger.info(
        f"渲染任务已提交 / Render submitted: {len(render_ids)} 个 / variants "
        f"(project={req.project_id}, batch_count={req.batch_count})"
    )

    # 根据当前模型单价估算成本（×批量数）/ Estimate cost (× batch_count)
    estimated_cost = _estimate_render_cost(prompt, req.dry_run) * req.batch_count

    # 批量模式返回 render_ids 列表，单次模式保持兼容 / Batch mode returns list; single mode compatible
    primary_render_id = render_ids[0]
    result: dict[str, Any] = {
        "render_id": primary_render_id,
        "project_id": req.project_id,
        "status": "queued",
        "estimated_cost_cny": round(estimated_cost, 4),
        "output_modes": req.output_modes,
        "events_url": f"/api/renders/{primary_render_id}/events",
    }
    if req.batch_count > 1:
        result["batch_count"] = req.batch_count
        result["render_ids"] = render_ids
        result["events_urls"] = [f"/api/renders/{rid}/events" for rid in render_ids]
    return result


@router.get("", summary="分页列出渲染任务 / List renders")
async def list_renders(
    request: Request,
    project_id: str | None = Query(None, description="项目 ID 过滤 / Project ID filter"),
    status: str | None = Query(None, description="状态过滤 / Status filter"),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
) -> dict[str, Any]:
    """分页查询渲染任务 / Paginated render list

    中文：支持按项目 ID 和状态过滤，按创建时间倒序返回。
    English: Supports filtering by project ID and status, sorted by creation time desc.
    """
    items, total = await repo.list_renders(
        project_id=project_id, status=status, page=page, page_size=page_size,
    )
    return {
        "items": items,
        "total": total,
        "page": page,
        "page_size": page_size,
    }


@router.get("/{render_id}", summary="查询渲染状态 / Query render status")
async def get_render(render_id: str, request: Request) -> dict[str, Any]:
    """查询渲染任务状态 / Query render task status

    中文：返回渲染任务的当前状态、进度、成本、输出路径等。
    English: Returns current status, progress, cost, output paths of the render task.
    """
    render = await repo.get_render(render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {render_id}"),
        )
    return render


@router.get("/{render_id}/events", summary="SSE 进度流 / SSE progress stream")
async def render_events(render_id: str, request: Request):
    """SSE 进度流 / SSE progress stream

    中文：客户端订阅后实时收到各阶段进度事件。
         任务完成（done/failed）后流自动关闭。
         客户端断连可重连，Queue 中的事件会保留。
    English: Client subscribes to receive real-time progress events.
             Stream auto-closes when task completes (done/failed).
             Client can reconnect; events in Queue are preserved.
    """
    # 校验任务存在 / Validate render exists
    render = await repo.get_render(render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {render_id}"),
        )

    queue = _get_queue(render_id)

    async def event_generator():
        """SSE 事件生成器 / SSE event generator

        中文：从队列读取事件并 yield，遇到 done/failed 则结束。
             检测客户端断连（request.is_disconnected）则退出。
        English: Reads events from queue and yields; exits on done/failed
                 or when client disconnects.
        """
        # 若任务已完成，推送最终状态后结束 / If task already done, push final state and exit
        if render.get("status") in ("done", "failed"):
            final_event = ProgressEvent(
                stage=render["status"],
                progress=1.0 if render["status"] == "done" else 0.0,
                message=render.get("stage") or render["status"],
                detail=render.get("error_log"),
            )
            yield {"event": "progress", "data": final_event.model_dump_json()}
            return

        try:
            while True:
                # 检测客户端断连 / Check client disconnect
                if await request.is_disconnected():
                    logger.info(f"SSE 客户端断连 / SSE client disconnected: {render_id}")
                    break

                try:
                    # 带超时的 get，便于周期性检查断连 / Timeout-based get for disconnect check
                    event = await asyncio.wait_for(queue.get(), timeout=15.0)
                except asyncio.TimeoutError:
                    # 发送心跳 / Send heartbeat
                    yield {"event": "ping", "data": ""}
                    continue

                yield {"event": "progress", "data": event.model_dump_json()}

                if event.stage in ("done", "failed"):
                    # 任务完成，清理队列 / Task done, cleanup queue
                    _progress_queues.pop(render_id, None)
                    _running_tasks.pop(render_id, None)
                    break
        except asyncio.CancelledError:
            logger.info(f"SSE 生成器被取消 / SSE generator cancelled: {render_id}")
            raise

    return EventSourceResponse(event_generator())


@router.post("/{render_id}/cancel", summary="取消渲染任务 / Cancel render task")
async def cancel_render(render_id: str, request: Request) -> dict[str, Any]:
    """取消渲染任务 / Cancel render task

    中文：取消正在执行的渲染任务，终止异步任务并清理队列。
    English: Cancels running render task, terminates async task and cleans up queue.
    """
    render = await repo.get_render(render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {render_id}"),
        )

    # 取消异步任务 / Cancel async task
    task = _running_tasks.get(render_id)
    if task and not task.done():
        task.cancel()
        try:
            await task
        except asyncio.CancelledError:
            pass

    # 推送取消事件 / Push cancel event
    await _push_progress(render_id, ProgressEvent(
        stage="failed",
        progress=0.0,
        message="任务已取消 / Task cancelled",
        detail="cancelled by user",
    ))

    # 清理 / Cleanup
    _running_tasks.pop(render_id, None)
    _progress_queues.pop(render_id, None)

    logger.info(f"渲染任务已取消 / Render cancelled: {render_id}")
    return {"cancelled": True, "render_id": render_id}


@router.get("/{render_id}/result", summary="获取渲染结果 / Get render result")
async def get_render_result(render_id: str, request: Request) -> dict[str, Any]:
    """获取渲染任务的最终结果 / Get final result of render task

    中文：返回视频/游戏路径、成本、token 用量等结果信息。
         任务未完成时返回当前状态。
    English: Returns video/game paths, cost, token usage etc.
             Returns current status if task not done.
    """
    render = await repo.get_render(render_id)
    if not render:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"渲染任务不存在 / Render not found: {render_id}"),
        )

    # 获取关联项目 / Get associated project
    project = await repo.get_project(render.get("project_id", ""))

    # 获取 LLM 调用记录 / Get LLM call logs
    llm_calls = await repo.get_llm_calls(render_id)

    return {
        "render_id": render_id,
        "status": render.get("status"),
        "video_path": render.get("video_path"),
        "game_path": render.get("game_path"),
        "play_url": render.get("play_url"),
        "cost_cny": render.get("cost_cny", 0.0),
        "token_input": render.get("token_input", 0),
        "token_output": render.get("token_output", 0),
        "repair_attempts": render.get("repair_attempts", 0),
        "project": project,
        "llm_calls": llm_calls,
    }


# ============================================================================
# 渲染管线 / Render Pipeline
# ============================================================================

async def _run_pipeline(
    render_id: str,
    req: CreateRenderRequest,
    prompt: str,
    template_id: str | None,
    story: str | None = None,
    dimension: str = "3d",
    llm_roles: dict[str, str] | None = None,
    asset_config: dict[str, Any] | None = None,
    skill_config: dict[str, Any] | None = None,
    generated_code_raw: str | None = None,
    render_options: dict[str, Any] | None = None,
) -> None:
    """渲染管线主函数 / Render pipeline main function

    中文：异步执行完整渲染管线，每阶段推 SSE 进度。
         阶段：故事分析(可选) → 素材生成(可选) → agent 生成 → 测试修复 →
         录制视频/导出游戏 → 后期合成 → 完成
         若提供 generated_code_raw，跳过 Stage 0+0.5+1，直接使用预生成代码。
    English: Runs full render pipeline async, pushes SSE progress per stage.
             Stages: story analysis(optional) → asset gen(optional) → agent generate →
             test & repair → record video/export game → postprocess → done
             If generated_code_raw provided, skips Stage 0+0.5+1, uses pre-generated code directly.

    Args:
        render_id: 渲染任务 ID / Render ID
        req: 创建渲染任务请求 / Create render request
        prompt: 用户需求 / User prompt
        template_id: 模板 ID / Template ID
        story: 故事线（若提供则走两遍装配）/ Storyline (enables two-pass if provided)
        dimension: 维度 "2d"/"3d" / Dimension
        llm_roles: 项目级 LLM 角色映射 / Project-level LLM role mapping
        asset_config: 资产生成配置 / Asset generation config
        skill_config: 技能启用/禁用配置 {enabled:[...], disabled:[...]} / Skill enable/disable config
        generated_code_raw: 预生成代码 JSON 字符串（{content_graph, files}）/ Pre-generated code JSON
    """
    logger.info(f"渲染管线启动 / Pipeline started: {render_id}")

    # 累计成本与 token / Accumulate cost and tokens
    total_cost = 0.0
    total_input_tokens = 0
    total_output_tokens = 0
    video_path: str | None = None
    game_path: str | None = None
    play_url: str | None = None
    content_graph_data: dict | None = None

    try:
        # ===== 预生成代码快捷路径 / Pre-generated Code Shortcut =====
        # 中文：若提供预生成代码 JSON，反序列化后直接跳到 Stage 2，跳过 Stage 0+0.5+1
        # English: If pre-generated code JSON provided, deserialize and jump to Stage 2, skip Stage 0+0.5+1
        _skip_stages_0_1 = False
        if generated_code_raw:
            try:
                gen_data = json.loads(generated_code_raw)
                from ..schemas.content_graph import ContentGraph
                content_graph = ContentGraph.model_validate(gen_data["content_graph"])
                files = gen_data["files"]
                content_graph.dimension = dimension
                content_graph_data = content_graph.model_dump()
                await repo.update_project(
                    req.project_id,
                    content_graph=json.dumps(content_graph_data, ensure_ascii=False),
                    status="generated",
                )
                await _push_progress(render_id, ProgressEvent(
                    stage="agent", progress=0.3,
                    message=f"使用预生成代码 / Using pre-generated code: {len(files)} 个文件 / files",
                ))
                logger.info(
                    "跳过 Stage 0+1，使用预生成代码 / "
                    "Skipping Stage 0+1, using pre-generated code"
                )
                _skip_stages_0_1 = True
            except Exception as e:
                logger.warning(
                    f"预生成代码解析失败，回退到正常流程 / "
                    f"Pre-generated code parse failed, falling back: {e}"
                )

        # 中文：提前创建 agent 实例——无论是否跳过 Stage 0+1，后续 Stage 2 的 repair_loop
        #      都需要 agent 参数。若仅在 if not _skip_stages_0_1 块内创建，使用预生成代码
        #      跳过该块时会导致 'agent' 变量未定义的 NameError。
        # English: Create agent instance up front—Stage 2's repair_loop always needs the agent
        #          parameter. Defining it only inside the if-block causes a NameError when
        #          using pre-generated code that skips that block.
        from ..services.agent import get_agent
        agent = get_agent()

        if not _skip_stages_0_1:
            # ===== 阶段 0：故事→提示词（两遍装配 Pass 1）/ Stage 0: Story→Prompt =====
            # 中文：若提供故事线，调用 PromptPipeline 生成精炼的 code_prompt 与资产需求。
            #      失败时回退到原始 prompt 直驱（保证兼容性）。
            # English: If story provided, call PromptPipeline for refined code_prompt & asset reqs.
            #          On failure, fall back to raw prompt (ensures compatibility).
            code_prompt: str | None = None
            asset_refs: dict[str, str | None] | None = None
            asset_requirements: list[dict[str, Any]] = []

            if story:
                await _push_progress(render_id, ProgressEvent(
                    stage="story", progress=0.02,
                    message="故事分析中... / Analyzing story...",
                ))
                try:
                    from ..services.prompt_pipeline import get_prompt_pipeline
                    pipeline = get_prompt_pipeline()
                    # 构造项目上下文 dict / Build project context dict
                    project_ctx = {"id": req.project_id, "name": ""}
                    p1 = await pipeline.build(
                        story=story,
                        project=project_ctx,
                        template_id=template_id,
                        dimension=dimension,
                        project_roles=llm_roles,
                        output_modes=req.output_modes,
                    )
                    code_prompt = p1.get("code_prompt")
                    asset_refs = p1.get("asset_refs")
                    asset_requirements = p1.get("asset_requirements", [])
                    await _push_progress(render_id, ProgressEvent(
                        stage="story", progress=0.08,
                        message=f"故事分析完成 / Story analyzed: "
                                f"{len(p1.get('scenes_breakdown', []))} 场景 / scenes",
                    ))
                except Exception as e:
                    logger.warning(
                        f"Stage 0 故事分析失败，回退到原始 prompt / "
                        f"Stage 0 story analysis failed, falling back to raw prompt: {e}"
                    )
                    code_prompt = None
                    asset_refs = None
            else:
                logger.info("无故事线，跳过 Stage 0 / No story, skipping Stage 0")

            # ===== 阶段 0.5：资产生成 / Stage 0.5: Asset Generation =====
            # 中文：若启用 LLM 生成且有资产需求，调用 AssetGenerationOrchestrator 生成。
            # English: If LLM generation enabled and requirements exist, call orchestrator.
            if asset_requirements and asset_config and asset_config.get("enable_llm_generation"):
                await _push_progress(render_id, ProgressEvent(
                    stage="asset_gen", progress=0.09,
                    message=f"生成素材中... / Generating assets: {len(asset_requirements)} 项 / items",
                ))
                try:
                    from ..services.generation.orchestrator import AssetGenerationOrchestrator
                    orch = AssetGenerationOrchestrator()
                    await orch.fulfill(
                        requirements=asset_requirements,
                        asset_config=asset_config,
                        project_roles=llm_roles,
                    )
                    await _push_progress(render_id, ProgressEvent(
                        stage="asset_gen", progress=0.10,
                        message="素材生成完成 / Asset generation done",
                    ))
                except Exception as e:
                    logger.warning(
                        f"Stage 0.5 资产生成失败，继续使用程序化资产 / "
                        f"Stage 0.5 asset gen failed, continuing with procedural assets: {e}"
                    )

            # ===== 阶段 1：Agent 生成代码 / Stage 1: Agent generate code =====
            await _push_progress(render_id, ProgressEvent(
                stage="agent", progress=0.1,
                message="AI 生成代码中... / AI generating code...",
            ))

            # agent 已在上方提前创建 / agent already created above
            # 读取故事生成选项（供代码生成 LLM 遵守场景数/时长等参数）
            # Read story options for code gen LLM to follow scene count/duration params
            story_options = None
            if project.get("story_options"):
                try:
                    story_options = json.loads(project["story_options"])
                except (json.JSONDecodeError, TypeError):
                    pass
            gen_result = await agent.generate(
                prompt=prompt,
                template_id=template_id,
                output_modes=req.output_modes,
                code_prompt=code_prompt,      # Pass 1 精炼提示词 / Refined Pass 1 prompt
                project_roles=llm_roles,      # 项目级 LLM 角色映射 / Project LLM roles
                asset_refs=asset_refs,        # @Name 资产解析表 / Asset refs table
                skill_config=skill_config,    # 项目级技能启用/禁用 / Project skill enable/disable
                story_options=story_options,  # 故事生成选项 / Story options
            )

            content_graph = gen_result["content_graph"]
            files = gen_result["files"]
            total_cost += gen_result.get("cost_cny", 0.0)
            total_input_tokens += gen_result.get("tokens", {}).get("input", 0)
            total_output_tokens += gen_result.get("tokens", {}).get("output", 0)

            # 写入维度 / Write dimension into content graph
            content_graph.dimension = dimension

            # Review Gate 2：校验输出 / Review Gate 2: validate output
            validation_issues = agent.validate_output(content_graph, files)
            if validation_issues:
                logger.warning(
                    f"Review Gate 2 校验问题 / Gate 2 validation issues: {validation_issues}"
                )
                # 不阻断流程，仅警告（由 repair_loop 修复）/ Don't block, just warn

            # 中文：关键检查——若代码文件为空，直接失败，避免无意义的修复循环
            #      （空文件无法被修复，repair_loop 会白白消耗 3 轮 LLM 调用与超时）
            # English: Critical check—if code files are empty, fail immediately to avoid
            #          pointless repair loop (empty files can't be repaired; repair_loop
            #          would waste 3 LLM calls and timeouts)
            if not files:
                raise RuntimeError(
                    "Agent 生成的代码文件为空，无法继续渲染 / "
                    "Agent generated empty code files, cannot proceed with render. "
                    "请检查 LLM 输出格式或重试 / Check LLM output format or retry"
                )

            # 序列化 ContentGraph / Serialize ContentGraph
            content_graph_data = content_graph.model_dump()

            # 更新项目的 content_graph / Update project content_graph
            await repo.update_project(
                req.project_id,
                content_graph=json.dumps(content_graph_data, ensure_ascii=False),
                status="generated",
            )

            await _push_progress(render_id, ProgressEvent(
                stage="agent", progress=0.3,
                message=f"代码生成完成 / Code generated: {len(files)} 个文件 / files, "
                        f"{len(content_graph.scenes)} 个场景 / scenes",
            ))

        # dry_run 模式：仅生成代码，不渲染 / dry_run: code only, no render
        if req.dry_run:
            await _push_progress(render_id, ProgressEvent(
                stage="done", progress=1.0,
                message="dry_run 模式：代码已生成，跳过渲染 / dry_run: code generated, render skipped",
            ))
            await _finalize_render(render_id, total_cost, total_input_tokens,
                                    total_output_tokens, None, None, None)
            return

        # ===== 阶段 2：测试 + 修复 / Stage 2: Test & Repair =====
        await _push_progress(render_id, ProgressEvent(
            stage="test", progress=0.4,
            message="运行测试与修复中... / Running tests and repair...",
            attempts=1,
        ))

        # 创建 Godot 项目目录 / Create Godot project directory
        project_dir = str(get_projects_dir() / render_id)
        Path(project_dir).mkdir(parents=True, exist_ok=True)

        # 创建 project.godot 配置 / Create project.godot config
        from ..services.godot_runner import get_godot_runner
        from ..services.video_recorder import get_resolution
        runner = get_godot_runner()
        res_w, res_h = get_resolution(req.resolution)
        await runner.create_project_godot(
            project_path=project_dir,
            name=f"g2v-{render_id[:8]}",
            resolution=(res_w, res_h),
            fps=req.fps,
        )

        # 中文：主场景由 repair_loop 内部的 ensure_main_scene 动态确定——
        #      LLM 可能将 .tscn 放在 res://main.tscn 或 res://scenes/main.tscn，
        #      也可能只生成 .gd 不生成 .tscn。ensure_main_scene 会扫描文件并更新 project.godot。
        # English: Main scene is dynamically determined by repair_loop's ensure_main_scene—
        #          LLM may place .tscn at res://main.tscn or res://scenes/main.tscn,
        #          or only generate .gd. ensure_main_scene scans files and updates project.godot.

        # 运行修复闭环 / Run repair loop
        from ..services.repair_loop import create_repair_loop
        repair_loop = create_repair_loop(agent=agent, runner=runner)
        repair_result = await repair_loop.run_with_repair(
            project_path=project_dir,
            files=files,
            test_scene="res://scenes/main.tscn",
            graph=content_graph,
            dimension=dimension,
        )

        await _push_progress(render_id, ProgressEvent(
            stage="test", progress=0.5,
            message=f"测试完成 / Tests done: {'成功' if repair_result['success'] else '失败'} "
                    f"({repair_result['attempts']} 轮 / rounds)",
            attempts=repair_result["attempts"],
        ))

        # 若测试失败但仍继续（用最终代码渲染）/ If tests failed but continue with final code
        final_files = repair_result["files"]

        # ===== 阶段 3：录制视频 / 导出游戏 / Stage 3: Record video / Export game =====
        if "video" in req.output_modes:
            await _push_progress(render_id, ProgressEvent(
                stage="render", progress=0.6,
                message="录制视频中... / Recording video...",
                sub_mode="video",
            ))

            from ..services.video_recorder import VideoRecorder
            recorder = VideoRecorder(runner=runner)

            # 输出目录 / Output directory
            output_dir = get_outputs_dir() / render_id
            output_dir.mkdir(parents=True, exist_ok=True)
            avi_path = str(output_dir / "raw.avi")

            try:
                record_result = await recorder.record(
                    project_path=project_dir,
                    output_path=avi_path,
                    resolution=req.resolution,
                    fps=req.fps,
                )
                video_path = avi_path
                logger.info(f"视频录制完成 / Video recorded: {avi_path}")
            except Exception as e:
                logger.error(f"视频录制失败 / Video recording failed: {e}")
                await _push_progress(render_id, ProgressEvent(
                    stage="render", progress=0.6,
                    message=f"视频录制失败 / Video recording failed: {e}",
                    sub_mode="video",
                    detail=str(e),
                ))

        if "game" in req.output_modes:
            await _push_progress(render_id, ProgressEvent(
                stage="render", progress=0.7,
                message="导出 Web 游戏中... / Exporting Web game...",
                sub_mode="game",
            ))

            from ..services.game_exporter import GameExporter
            exporter = GameExporter(runner=runner)

            try:
                export_result = await exporter.export_web_to_outputs(
                    project_path=project_dir,
                    render_id=render_id,
                )
                game_path = export_result.get("output_dir")
                play_url = export_result.get("play_url")
                logger.info(f"游戏导出完成 / Game exported: {game_path}")
            except Exception as e:
                logger.error(f"游戏导出失败 / Game export failed: {e}")
                await _push_progress(render_id, ProgressEvent(
                    stage="render", progress=0.7,
                    message=f"游戏导出失败 / Game export failed: {e}",
                    sub_mode="game",
                    detail=str(e),
                ))

        # ===== 阶段 4：后期合成 / Stage 4: Post-processing =====
        await _push_progress(render_id, ProgressEvent(
            stage="postprocess", progress=0.85,
            message="合成音视频与字幕中... / Mixing audio, video, subtitles...",
        ))

        final_video_path = video_path

        # 若有视频，进行后期合成（TTS + 字幕 + 转码）/ If video exists, post-process
        if video_path and Path(video_path).exists():
            try:
                final_video_path = await _postprocess_video(
                    render_id=render_id,
                    avi_path=video_path,
                    graph=content_graph,
                    lang=req.lang or "zh",
                    render_options=render_options,
                )
            except Exception as e:
                logger.error(f"后期合成失败 / Post-process failed: {e}")
                # 用原始 AVI 作为最终视频 / Use raw AVI as final video
                final_video_path = video_path

        # ===== 阶段 5：完成 / Stage 5: Done =====
        # 中文：校验是否有至少一个成功输出——若 video 在输出模式中但视频文件不存在，
        #      且 game 也未成功导出，则标记 failed 而非 done（避免误报成功）。
        # English: Verify at least one successful output—if video was requested but the
        #          video file doesn't exist and game also failed, mark failed instead of
        #          done (avoids false success reporting).
        has_video = bool(final_video_path and Path(final_video_path).exists())
        has_game = bool(game_path)
        if not has_video and not has_game:
            logger.error(
                f"渲染无成功输出（视频和游戏均失败）/ Render has no successful output "
                f"(both video and game failed): {render_id}"
            )
            await _push_progress(render_id, ProgressEvent(
                stage="failed", progress=0.0,
                message="渲染失败：视频录制与游戏导出均未成功 / "
                        "Render failed: neither video recording nor game export succeeded",
                detail=f"video_path={final_video_path}, game_path={game_path}",
            ))
            return

        await _push_progress(render_id, ProgressEvent(
            stage="done", progress=1.0,
            message="渲染完成 / Render complete",
        ))

        await _finalize_render(
            render_id=render_id,
            cost_cny=total_cost,
            input_tokens=total_input_tokens,
            output_tokens=total_output_tokens,
            video_path=final_video_path,
            game_path=game_path,
            play_url=play_url,
        )

        logger.info(f"渲染管线完成 / Pipeline completed: {render_id}")

    except asyncio.CancelledError:
        logger.info(f"渲染管线被取消 / Pipeline cancelled: {render_id}")
        raise
    except Exception as e:
        logger.exception(f"渲染管线失败 / Pipeline failed: {render_id}")
        await _push_progress(render_id, ProgressEvent(
            stage="failed", progress=0.0,
            message=f"渲染失败 / Render failed: {e}",
            detail=str(e),
        ))
    finally:
        # 清理任务引用 / Cleanup task reference
        _running_tasks.pop(render_id, None)


async def _postprocess_video(
    render_id: str,
    avi_path: str,
    graph: Any,
    lang: str = "zh",
    render_options: dict[str, Any] | None = None,
) -> str:
    """后期合成：TTS 配音 + 字幕 + BGM + 转码 MP4 / Post-process: TTS + subtitles + BGM + transcode

    中文：将原始 AVI 转为 MP4，合成 TTS 配音，烧录字幕（支持 ASS 样式），
         可选叠加 BGM 背景音乐，支持自定义码率与编码预设。
         render_options 参考 MoneyPrinterTurbo，覆盖 TTS/字幕/BGM/视频参数。
    English: Converts raw AVI to MP4, mixes TTS narration, burns subtitles (ASS style supported),
             optionally overlays BGM, supports custom CRF and encoding preset.
             render_options references MoneyPrinterTurbo, covering TTS/subtitle/BGM/video params.

    Args:
        render_id: 渲染任务 ID / Render ID
        avi_path: 原始 AVI 路径 / Raw AVI path
        graph: Content Graph / Content Graph
        lang: 内容语言 / Content language
        render_options: 渲染选项 / Render options
            - tts: {engine, voice, rate, volume, pitch}
            - subtitle: {enabled, font, font_size, color, outline_color, position, max_chars}
            - bgm: {path, volume}
            - video: {crf, preset}

    Returns:
        最终 MP4 路径 / Final MP4 path
    """
    from ..services import postprocess, subtitle
    from ..services.tts import generate_narration

    # 解析渲染选项 / Parse render options
    render_options = render_options or {}
    tts_opts = render_options.get("tts", {}) or {}
    subtitle_opts = render_options.get("subtitle", {}) or {}
    bgm_opts = render_options.get("bgm", {}) or {}
    video_opts = render_options.get("video", {}) or {}

    output_dir = get_outputs_dir() / render_id
    output_dir.mkdir(parents=True, exist_ok=True)
    mp4_path = str(output_dir / "video.mp4")

    # 生成 TTS 配音 / Generate TTS narration
    # 中文：tts_opts 覆盖全局配置的引擎/语音/语速/音量
    # English: tts_opts overrides global config engine/voice/rate/volume
    audio_path: str | None = None
    subtitle_path: str | None = None
    segments: list[dict] = []

    # 临时覆盖 TTS 配置（引擎/语音/语速/音量/音调）/ Temporarily override TTS config
    tts_engine_name = tts_opts.get("engine")
    if tts_engine_name or tts_opts.get("voice") or tts_opts.get("rate") or tts_opts.get("volume") or tts_opts.get("pitch"):
        from ..core.config import get_config
        cfg = get_config()
        # 记录原值以便恢复 / Save originals for restore
        _orig = {
            "engine": cfg.tts.engine, "rate": cfg.tts.rate,
            "pitch": cfg.tts.pitch, "volume": cfg.tts.volume,
            "voice_zh": cfg.tts.voice_zh, "voice_en": cfg.tts.voice_en,
        }
        if tts_engine_name:
            cfg.tts.engine = tts_engine_name
        if tts_opts.get("rate"):
            cfg.tts.rate = tts_opts["rate"]
        if tts_opts.get("pitch"):
            cfg.tts.pitch = tts_opts["pitch"]
        if tts_opts.get("volume"):
            cfg.tts.volume = tts_opts["volume"]
        # 语音覆盖（按语言）/ Voice override (by language)
        if tts_opts.get("voice"):
            if lang.startswith("en"):
                cfg.tts.voice_en = tts_opts["voice"]
            else:
                cfg.tts.voice_zh = tts_opts["voice"]
    else:
        _orig = None

    try:
        narration = await generate_narration(
            graph, str(output_dir), lang=lang,
            engine_name=tts_engine_name,
        )
        audio_path = narration.get("audio_path")
        segments = narration.get("segments", [])
    except Exception as e:
        logger.warning(f"TTS 生成失败，跳过配音 / TTS failed, skip narration: {e}")
    finally:
        # 恢复原始 TTS 配置 / Restore original TTS config
        if _orig:
            from ..core.config import get_config
            cfg = get_config()
            cfg.tts.engine = _orig["engine"]
            cfg.tts.rate = _orig["rate"]
            cfg.tts.pitch = _orig["pitch"]
            cfg.tts.volume = _orig["volume"]
            cfg.tts.voice_zh = _orig["voice_zh"]
            cfg.tts.voice_en = _orig["voice_en"]

    # 生成字幕 / Generate subtitles
    # 中文：subtitle_opts.enabled 控制是否生成字幕；支持 ASS 样式（字体/大小/颜色/描边/位置）
    # English: subtitle_opts.enabled controls subtitle generation; supports ASS style
    subtitle_enabled = subtitle_opts.get("enabled", True)
    if subtitle_enabled and segments:
        try:
            loop = asyncio.get_running_loop()
            # 若有自定义样式，生成 ASS 字幕；否则生成 SRT / Generate ASS if custom style, else SRT
            has_style = any(k in subtitle_opts for k in ("font", "font_size", "color", "outline_color", "position"))
            if has_style:
                subtitle_path = await loop.run_in_executor(
                    None,
                    lambda: subtitle.generate_ass(
                        graph=graph,
                        segments=segments,
                        output_path=str(output_dir / "subtitles.ass"),
                        font_name=subtitle_opts.get("font", "Arial"),
                        font_size=subtitle_opts.get("font_size", 56),
                        primary_color=subtitle_opts.get("color", "&H00FFFFFF"),
                        outline_color=subtitle_opts.get("outline_color", "&H00000000"),
                        alignment=subtitle_opts.get("position", "bottom"),
                        max_chars=subtitle_opts.get("max_chars", 20),
                    ),
                )
            else:
                subtitle_path = await loop.run_in_executor(
                    None,
                    lambda: subtitle.generate_srt(
                        graph=graph,
                        segments=segments,
                        output_path=str(output_dir / "subtitles.srt"),
                        max_chars=subtitle_opts.get("max_chars", 20),
                    ),
                )
        except Exception as e:
            logger.warning(f"字幕生成失败，跳过烧录 / Subtitle generation failed, skip burn: {e}")

    # BGM 背景音乐处理 / BGM background music handling
    # 中文：支持通过 bgm_id 从 BGM 库选择，或通过 path 直接指定文件路径。
    #      bgm_id 优先于 path。BGM 音量可调（0.0-1.0，默认0.3）。
    # English: Supports selecting BGM by bgm_id from library, or by path directly.
    #          bgm_id takes precedence over path. BGM volume adjustable (0.0-1.0, default 0.3).
    bgm_path = bgm_opts.get("path")
    bgm_id = bgm_opts.get("bgm_id")
    bgm_volume = float(bgm_opts.get("volume", 0.3))
    # 若提供了 bgm_id，从 BGM 管理器解析文件路径 / Resolve bgm_id to file path via BgmManager
    if bgm_id:
        try:
            from ..services.bgm_manager import get_bgm_manager
            mgr = get_bgm_manager()
            resolved = mgr.get_bgm_path(bgm_id)
            if resolved:
                bgm_path = resolved
                logger.info(f"BGM ID 解析成功 / BGM ID resolved: {bgm_id} → {bgm_path}")
            else:
                logger.warning(f"BGM ID 未找到对应文件 / BGM ID not found: {bgm_id}")
        except Exception as e:
            logger.warning(f"BGM ID 解析失败 / BGM ID resolution failed: {e}")
    mixed_audio_path = audio_path
    if bgm_path and Path(bgm_path).exists() and audio_path and Path(audio_path).exists():
        try:
            mixed_audio_path = str(output_dir / "mixed_audio.mp3")
            await postprocess.mix_bgm(
                narration_path=audio_path,
                bgm_path=bgm_path,
                output_path=mixed_audio_path,
                bgm_volume=bgm_volume,
            )
            logger.info(f"BGM 混音完成 / BGM mixed: {mixed_audio_path}")
        except Exception as e:
            logger.warning(f"BGM 混音失败，使用纯配音 / BGM mix failed, using narration only: {e}")
            mixed_audio_path = audio_path

    # 转码 AVI → MP4，合成音频与字幕 / Transcode AVI → MP4, mix audio, burn subtitles
    # 中文：video_opts 控制码率质量（crf）与编码预设（preset）
    # English: video_opts controls CRF quality and encoding preset
    crf = int(video_opts.get("crf", 20))
    preset = video_opts.get("preset", "medium")
    result = await postprocess.encode_video(
        avi_path=avi_path,
        output_mp4=mp4_path,
        audio_path=mixed_audio_path,
        subtitle_path=subtitle_path,
        crf=crf,
        preset=preset,
    )

    logger.info(f"后期合成完成 / Post-process done: {mp4_path}")
    return mp4_path


async def _finalize_render(
    render_id: str,
    cost_cny: float,
    input_tokens: int,
    output_tokens: int,
    video_path: str | None,
    game_path: str | None,
    play_url: str | None,
) -> None:
    """完成渲染任务，更新数据库 / Finalize render, update DB

    中文：将最终结果写入数据库，设置完成时间。
    English: Writes final results to DB, sets completion time.
    """
    await repo.update_render(
        render_id,
        status="done",
        progress=1.0,
        video_path=video_path,
        game_path=game_path,
        play_url=play_url,
        cost_cny=cost_cny,
        token_input=input_tokens,
        token_output=output_tokens,
        completed_at=datetime.now().isoformat(),
    )
