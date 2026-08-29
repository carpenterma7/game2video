"""
core_engine.services.llm.cost_tracking - 成本追踪代理 / Cost Tracking Proxy

包装 LLMProvider，自动记录每次调用的 token 用量与成本。
Wraps an LLMProvider, automatically recording token usage and cost per call.

设计模式 / Design pattern:
    装饰器模式（代理模式）——在不修改 Provider 的前提下增加成本记录能力。
    Decorator (Proxy) pattern — adds cost recording without modifying Provider.

数据流向 / Data flow:
    调用方 → CostTrackingProxy.chat() → 真实 Provider.chat() → 解析 token →
    calc_cost() → 写入数据库/回调 → 返回带 cost_cny 的 LLMResponse

render_id 归因 / render_id attribution:
    通过 contextvars.ContextVar 在当前异步上下文中传递 render_id，使全局缓存
    的 Provider 也能把成本归因到具体渲染任务。设置方式：
    render_id is propagated via contextvars.ContextVar in the current async context,
    so even globally-cached providers can attribute cost to a render task:

        from core_engine.services.llm import set_render_id, reset_render_id
        token = set_render_id("r123")
        try:
            resp = await provider.chat(messages)
        finally:
            reset_render_id(token)

    若 contextvar 为空，则回退到构造时传入的 render_id；两者皆空记为"游离调用"
    （如 g2v llm test）。If contextvar empty, falls back to constructor render_id;
    both empty = "orphan call" (e.g. g2v llm test).

注意 / Note:
    - 流式输出无法精确计 token，用字符数/4 近似估算并标注 estimated=True
      Streaming can't count tokens precisely, estimates via chars/4
    - 流式中断时通过 try/finally 仍记录已产生成本，避免丢失
      Stream interruptions still record accrued cost via try/finally
"""

import contextvars
import logging
import time
from typing import AsyncIterator, Callable, Awaitable

from .provider import LLMProvider, Message, LLMResponse
from .pricing import calc_cost

logger = logging.getLogger(__name__)


# ============================================================================
# render_id 上下文变量 / render_id Context Variable
# ============================================================================

# 当前异步上下文的 render_id，用于把成本归因到渲染任务 / render_id for current async context
render_id_var: contextvars.ContextVar[str] = contextvars.ContextVar(
    "render_id", default=""
)


def set_render_id(render_id: str) -> contextvars.Token[str]:
    """设置当前上下文的 render_id / Set render_id for current context

    通过 contextvars 在当前异步任务上下文中传递 render_id，使全局缓存的
    CostTrackingProxy 也能正确归因成本。返回 Token 用于恢复。
    Propagates render_id via contextvars in the current async task context so
    globally-cached CostTrackingProxy can attribute cost. Returns a Token for reset.

    Args:
        render_id: 渲染任务 ID / Render task ID

    Returns:
        contextvars.Token，传给 reset_render_id 恢复原值
        Token to pass to reset_render_id to restore prior value

    用法 / Usage:
        token = set_render_id("r123")
        try:
            resp = await provider.chat(messages)
        finally:
            reset_render_id(token)
    """
    return render_id_var.set(render_id)


def reset_render_id(token: contextvars.Token[str]) -> None:
    """恢复 render_id 到 set_render_id 之前的值 / Reset render_id to prior value

    Args:
        token: set_render_id 返回的 Token / Token returned by set_render_id
    """
    render_id_var.reset(token)


def get_render_id() -> str:
    """获取当前上下文的 render_id / Get render_id of current context

    Returns:
        当前 render_id，空字符串表示未设置 / Current render_id, "" if unset
    """
    return render_id_var.get()


# ============================================================================
# 成本记录回调类型 / Cost Log Callback Type
# ============================================================================

# 回调函数签名：异步函数，接收所有调用详情 / Callback signature: async function
CostLogCallback = Callable[
    [str, str, str, int, int, float, int],  # 见下方参数 / see params below
    Awaitable[None],
]


# ============================================================================
# CostTrackingProxy / 成本追踪代理
# ============================================================================

class CostTrackingProxy(LLMProvider):
    """成本追踪代理 / Cost tracking proxy

    包装一个 LLMProvider，在每次 chat() 调用后自动计算并记录成本。
    Wraps an LLMProvider, auto-calculating and recording cost after each chat() call.

    render_id 解析优先级 / render_id resolution priority:
        1. contextvars 中的 render_id_var（由 set_render_id 设置）
        2. 构造时传入的 render_id 参数
        3. 空字符串（游离调用）/ empty string (orphan call)

    Args:
        provider: 被包装的真实 Provider / Wrapped real provider
        log_callback: 成本记录回调（异步），None 则仅记日志
                      Cost log callback (async), None = log only
        render_id: 关联的渲染任务 ID（回退值），None 表示游离调用
                   Associated render task ID (fallback), None = orphan call

    Usage:
        provider = OpenAICompatibleProvider(...)
        proxy = CostTrackingProxy(provider, log_callback=db.log_llm_call, render_id="r123")
        resp = await proxy.chat(messages)  # resp.cost_cny 已填充 / filled

        # 或通过 contextvars 在渲染任务中归因 / Or attribute via contextvars:
        token = set_render_id("r123")
        try:
            resp = await proxy.chat(messages)
        finally:
            reset_render_id(token)
    """

    def __init__(
        self,
        provider: LLMProvider,
        log_callback: CostLogCallback | None = None,
        render_id: str | None = None,
    ):
        self._p = provider
        self._log_callback = log_callback
        self._render_id = render_id
        # 累计成本（本次代理生命周期内）/ Accumulated cost (within this proxy's lifetime)
        self._total_cost: float = 0.0
        self._total_input_tokens: int = 0
        self._total_output_tokens: int = 0

    # ===== 内部辅助 / Internal helpers =====

    def _resolve_render_id(self) -> str:
        """解析本次调用应归因的 render_id / Resolve render_id for this call

        优先用 contextvars（运行时按任务归因），回退到构造参数。
        Prefers contextvars (runtime per-task attribution), falls back to constructor arg.

        Returns:
            render_id 字符串，空串表示游离调用 / render_id string, "" = orphan call
        """
        ctx_id = render_id_var.get()
        if ctx_id:
            return ctx_id
        return self._render_id or ""

    async def _emit_cost_log(
        self,
        provider_name: str,
        model_name: str,
        input_tokens: int,
        output_tokens: int,
        cost: float,
        elapsed_ms: int,
    ) -> None:
        """触发成本记录回调（失败不影响主流程）/ Emit cost log callback (failure-safe)

        Args:
            provider_name: Provider 名称 / Provider name
            model_name: 模型名 / Model name
            input_tokens: 输入 token 数 / Input token count
            output_tokens: 输出 token 数 / Output token count
            cost: 成本（元）/ Cost (CNY)
            elapsed_ms: 耗时（毫秒）/ Elapsed time in ms
        """
        if not self._log_callback:
            return
        try:
            await self._log_callback(
                self._resolve_render_id(),   # render_id
                provider_name,               # provider name
                model_name,                  # model name
                input_tokens,                # input tokens
                output_tokens,               # output tokens
                cost,                        # cost_cny
                elapsed_ms,                  # duration_ms
            )
        except Exception as e:
            # 回调失败不影响主流程 / Callback failure doesn't affect main flow
            logger.warning(f"成本记录回调失败 / Cost log callback failed: {e}")

    # ===== 接口实现 / Interface implementation =====

    async def chat(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        temperature: float = 0.7,
        max_tokens: int = 8192,
    ) -> LLMResponse:
        """阻塞式对话（带成本追踪）/ Blocking chat (with cost tracking)

        调用真实 Provider，计算成本，记录到回调，返回带 cost_cny 的响应。
        Calls real provider, calculates cost, records to callback, returns response with cost_cny.
        """
        t0 = time.time()
        resp = await self._p.chat(messages, tools, temperature, max_tokens)
        elapsed_ms = int((time.time() - t0) * 1000)

        # 计算成本 / Calculate cost
        cost = calc_cost(resp.model, resp.input_tokens, resp.output_tokens)
        resp.cost_cny = cost

        # 累计 / Accumulate
        self._total_cost += cost
        self._total_input_tokens += resp.input_tokens
        self._total_output_tokens += resp.output_tokens

        # 记录到回调 / Record to callback
        await self._emit_cost_log(
            resp.provider or self._p.name,
            resp.model,
            resp.input_tokens,
            resp.output_tokens,
            cost,
            elapsed_ms,
        )

        # 日志记录 / Log
        logger.info(
            f"[{resp.provider}] {resp.model} "
            f"in={resp.input_tokens} out={resp.output_tokens} "
            f"cost=¥{cost:.4f} ({elapsed_ms}ms)"
        )

        return resp

    async def stream(
        self,
        messages: list[Message],
        **kwargs,
    ) -> AsyncIterator[str]:
        """流式输出（带近似成本估算）/ Streaming output (with approximate cost estimate)

        流式无法精确计 token，用字符数/4 近似估算。
        Streaming can't count tokens precisely; estimates via chars/4.

        即使流式中途异常中断，也会通过 try/finally 记录已产生的成本，避免丢失。
        Even if the stream is interrupted mid-way, accrued cost is recorded via try/finally.
        """
        collected_chars = 0
        try:
            async for chunk in self._p.stream(messages, **kwargs):
                collected_chars += len(chunk)
                yield chunk
        finally:
            # 无论正常结束还是异常中断，都记录已产生成本 / Record accrued cost on success or interruption
            await self._record_stream_cost(messages, collected_chars)

    async def _record_stream_cost(self, messages: list[Message], collected_chars: int) -> None:
        """记录流式调用的估算成本 / Record estimated cost of a streaming call

        在 stream() 的 finally 中调用，确保流中断也能记录。
        Called in stream()'s finally block so interruptions are still recorded.

        Args:
            messages: 原始消息列表（用于估算输入 token）/ Original messages (for input token estimate)
            collected_chars: 已收集的输出字符数 / Collected output char count
        """
        # 流结束后估算成本 / Estimate cost after stream ends
        # 经验值：1 token ≈ 4 字符（英文）/ 1.5 字符（中文），取中值 2.5
        # Empirical: 1 token ≈ 4 chars (English) / 1.5 chars (Chinese), median 2.5
        estimated_output_tokens = int(collected_chars / 2.5)
        # 输入 token 粗估（消息字符数 / 2.5）/ Estimate input tokens
        input_chars = sum(len(m.content) for m in messages)
        estimated_input_tokens = int(input_chars / 2.5)

        cost = calc_cost(self._p.model_name, estimated_input_tokens, estimated_output_tokens)
        self._total_cost += cost
        self._total_input_tokens += estimated_input_tokens
        self._total_output_tokens += estimated_output_tokens

        logger.info(
            f"[{self._p.name}] {self._p.model_name} (stream, estimated) "
            f"in≈{estimated_input_tokens} out≈{estimated_output_tokens} "
            f"cost≈¥{cost:.4f}"
        )

        # 流式成本记录（标注 estimated）/ Stream cost log (marked estimated)
        # duration_ms 未知，传 0 / duration_ms unknown, pass 0
        await self._emit_cost_log(
            self._p.name,
            self._p.model_name,
            estimated_input_tokens,
            estimated_output_tokens,
            cost,
            0,
        )

    @property
    def name(self) -> str:
        """Provider 名称 / Provider name"""
        return self._p.name

    @property
    def model_name(self) -> str:
        """当前模型名 / Current model name"""
        return self._p.model_name

    # ===== 统计访问 / Statistics access =====

    @property
    def total_cost(self) -> float:
        """累计成本（元）/ Accumulated cost (CNY)"""
        return self._total_cost

    @property
    def total_input_tokens(self) -> int:
        """累计输入 token / Accumulated input tokens"""
        return self._total_input_tokens

    @property
    def total_output_tokens(self) -> int:
        """累计输出 token / Accumulated output tokens"""
        return self._total_output_tokens

    def reset_stats(self) -> None:
        """重置累计统计 / Reset accumulated statistics"""
        self._total_cost = 0.0
        self._total_input_tokens = 0
        self._total_output_tokens = 0
