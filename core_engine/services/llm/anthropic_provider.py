"""
core_engine.services.llm.anthropic_provider - Anthropic 原生 Provider / Anthropic Native Provider

支持 Claude 系列模型（claude-sonnet-4-5 / claude-haiku-4 等），使用 Anthropic 原生 SDK。
Supports Claude series models, using the native Anthropic SDK.

与 OpenAI 兼容格式的关键差异 / Key differences from OpenAI-compatible format:
    1. system message 单独传（不在 messages 列表里）
       System message is passed separately (not in messages list)
    2. tool 格式不同：input_schema vs parameters
       Tool format differs: input_schema vs parameters
    3. tool_use 内容块 vs tool_calls 数组
       tool_use content block vs tool_calls array
    4. 强制 max_tokens 参数（OpenAI 可省略）
       max_tokens is mandatory (optional in OpenAI)
    5. messages 数组强制 user/assistant 交替，连续同 role 需合并
       messages array requires alternating user/assistant; consecutive same-role must be merged

技术要点 / Technical notes:
    - 用 anthropic.AsyncAnthropic 客户端（max_retries=0，由本 Provider 统一控制重试）
      Uses anthropic.AsyncAnthropic client (max_retries=0; this provider controls retries)
    - 自动将 OpenAI tool 格式转换为 Anthropic input_schema 格式
    - 自动合并连续同 role 消息，满足 Anthropic 交替要求
      Auto-merges consecutive same-role messages to satisfy Anthropic alternation
    - 流式用 messages.stream 上下文管理器
    - 重试机制：429 限流 / 网络错误时指数退避（最多 3 次）
      Retry: exponential backoff on 429 rate limit / network error (max 3 retries)
"""

import asyncio
import logging
from typing import AsyncIterator

from anthropic import (
    AsyncAnthropic,
    APIError,
    APIConnectionError,
    RateLimitError,
)

from .provider import LLMProvider, Message, LLMResponse, ToolCall

logger = logging.getLogger(__name__)


# ============================================================================
# Anthropic Provider
# ============================================================================

class AnthropicProvider(LLMProvider):
    """Anthropic 原生格式 Provider（Claude 系列）/ Anthropic native format provider

    Args:
        api_key: Anthropic API 密钥 / Anthropic API key
        model: 模型名（如 "claude-sonnet-4-5"）/ Model name
        name: Provider 显示名（默认 "claude"）/ Provider display name
        timeout: 请求超时秒数 / Request timeout in seconds
        base_url: 可选的自定义 API URL（如代理）/ Optional custom API URL (e.g. proxy)
        max_retries: 429 限流/网络错误时最大重试次数 / Max retries on 429/network error
    """

    def __init__(
        self,
        api_key: str,
        model: str,
        name: str = "claude",
        timeout: float = 120.0,
        base_url: str | None = None,
        max_retries: int = 3,
    ):
        self._name = name
        self._model = model
        self._max_retries = max_retries

        # 创建异步客户端 / Create async client
        # max_retries=0 关闭 SDK 内置重试，由本 Provider 统一控制重试
        # max_retries=0 disables SDK built-in retry; this provider controls retries
        client_kwargs = {"api_key": api_key, "timeout": timeout, "max_retries": 0}
        if base_url:
            client_kwargs["base_url"] = base_url
        self.client = AsyncAnthropic(**client_kwargs)

    # ===== 接口实现 / Interface implementation =====

    async def chat(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        temperature: float = 0.7,
        max_tokens: int = 8192,
    ) -> LLMResponse:
        """阻塞式对话（带重试）/ Blocking chat (with retry)

        将统一消息格式转换为 Anthropic 原生格式并调用，429/网络错误时指数退避重试。
        Converts unified message format to Anthropic native format and calls;
        exponential backoff on 429 / network error.

        注：方法名为 async，"阻塞式"指一次返回完整结果（非流式），与 async 语义不冲突。
        Note: method is async; "blocking" means returns full result at once (non-streaming).
        """
        # 1. 分离 system message + 合并连续同 role 消息（Anthropic 强制 user/assistant 交替）
        #    Separate system message + merge consecutive same-role messages
        #    (Anthropic requires alternating user/assistant)
        system_content, conv = self._build_anthropic_messages(messages)

        # 2. 转换 tools 格式：OpenAI parameters → Anthropic input_schema
        #    Convert tools format: OpenAI parameters → Anthropic input_schema
        anthropic_tools = self._convert_tools(tools)

        # 3. 构建请求参数 / Build request kwargs
        kwargs: dict = {
            "model": self._model,
            "system": system_content,
            "messages": conv,
            "temperature": temperature,
            "max_tokens": max_tokens,  # Anthropic 强制要求 / Anthropic requires this
        }
        if anthropic_tools:
            kwargs["tools"] = anthropic_tools

        # 4. 带重试的调用 / Call with retry
        last_error: Exception | None = None
        for attempt in range(self._max_retries + 1):
            try:
                resp = await self.client.messages.create(**kwargs)
                return self._parse_response(resp)

            except RateLimitError as e:
                # 429 限流：指数退避 / 429 rate limit: exponential backoff
                last_error = e
                if attempt < self._max_retries:
                    wait = 2 ** attempt  # 1s, 2s, 4s...
                    logger.warning(
                        f"[{self._name}] 限流，{wait}s 后重试 "
                        f"({attempt + 1}/{self._max_retries}) / "
                        f"rate limited, retrying in {wait}s "
                        f"({attempt + 1}/{self._max_retries})"
                    )
                    await asyncio.sleep(wait)
                else:
                    raise  # 重试耗尽，抛出 / Retries exhausted, raise

            except APIConnectionError as e:
                # 网络错误：重试 / Network error: retry
                last_error = e
                if attempt < self._max_retries:
                    await asyncio.sleep(1)
                    logger.warning(
                        f"[{self._name}] 网络错误，重试 / "
                        f"network error, retrying: {e}"
                    )
                else:
                    raise

            except APIError as e:
                # 其他 API 错误：不重试，直接抛出 / Other API errors: no retry, raise
                raise

        # 不应到达此处 / Should not reach here
        raise last_error  # type: ignore[misc]

    async def stream(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        **kwargs,
    ) -> AsyncIterator[str]:
        """流式输出 / Streaming output

        使用 messages.stream 上下文管理器，逐 token 返回文本。
        Uses messages.stream context manager, returns text token by token.

        Args:
            messages: 对话消息列表 / Chat message list
            tools: 可用工具列表（OpenAI tool calling 格式，可选）
                   Available tools (OpenAI tool calling format, optional)
            **kwargs: 其他参数（temperature/max_tokens 等）/ Other params
        """
        # 分离 system message + 合并连续同 role 消息 / Separate system + merge same-role
        system_content, conv = self._build_anthropic_messages(messages)

        # 构建流式请求参数 / Build stream request kwargs
        stream_kwargs: dict = {
            "model": self._model,
            "system": system_content,
            "messages": conv,
            "max_tokens": kwargs.get("max_tokens", 8192),
            "temperature": kwargs.get("temperature", 0.7),
        }
        anthropic_tools = self._convert_tools(tools)
        if anthropic_tools:
            stream_kwargs["tools"] = anthropic_tools

        async with self.client.messages.stream(**stream_kwargs) as stream:
            async for text in stream.text_stream:
                yield text

    @property
    def name(self) -> str:
        """Provider 名称 / Provider name"""
        return self._name

    @property
    def model_name(self) -> str:
        """当前模型名 / Current model name"""
        return self._model

    # ===== 内部方法 / Internal methods =====

    def _build_anthropic_messages(
        self, messages: list[Message]
    ) -> tuple[str, list[dict]]:
        """转换消息为 Anthropic 格式 / Convert messages to Anthropic format

        - system 消息合并为顶层 system 字符串（不进入 messages 数组）
          System messages merged into top-level system string (not in messages array)
        - 其余消息按 role 分组，连续同 role 合并 content，满足 Anthropic
          user/assistant 交替要求
          Other messages grouped by role; consecutive same-role content merged
          to satisfy Anthropic's user/assistant alternation requirement

        Args:
            messages: 统一格式消息列表 / Unified format message list

        Returns:
            (system_content, anthropic_messages) 元组 / Tuple of system string and messages list
        """
        system_parts: list[str] = []
        conv: list[dict] = []

        for m in messages:
            if m.role == "system":
                # system 消息累积到顶层 system 字段 / Accumulate system into top-level field
                system_parts.append(m.content)
                continue

            # 检测与前一条是否同 role，相同则合并 content / Detect same role as previous; merge if so
            if conv and conv[-1]["role"] == m.role:
                conv[-1]["content"] = conv[-1]["content"] + "\n" + m.content
            else:
                conv.append({"role": m.role, "content": m.content})

        # 若首条非 system 消息是 assistant（罕见），Anthropic 仍接受；
        # 通常首条应为 user，此处不做额外强制调整。
        # If first non-system message is assistant (rare), Anthropic still accepts it;
        # normally first is user — no extra enforcement here.
        system_content = "\n".join(s for s in system_parts if s).strip()
        return system_content, conv

    def _convert_tools(self, tools: list[dict] | None) -> list[dict] | None:
        """转换 OpenAI tool 格式为 Anthropic 格式 / Convert OpenAI tool format to Anthropic

        OpenAI 格式 / OpenAI format:
            {"type": "function", "function": {"name": ..., "description": ..., "parameters": {...}}}

        Anthropic 格式 / Anthropic format:
            {"name": ..., "description": ..., "input_schema": {...}}
        """
        if not tools:
            return None

        converted: list[dict] = []
        for t in tools:
            # 兼容两种输入：完整 OpenAI 格式 或 已扁平化格式
            # Compatible with both: full OpenAI format or flattened format
            if "function" in t:
                func = t["function"]
                converted.append({
                    "name": func["name"],
                    "description": func.get("description", ""),
                    "input_schema": func.get("parameters", {"type": "object", "properties": {}}),
                })
            else:
                # 已是 Anthropic 格式或扁平格式 / Already Anthropic format or flattened
                converted.append({
                    "name": t["name"],
                    "description": t.get("description", ""),
                    "input_schema": t.get("input_schema", t.get("parameters", {
                        "type": "object", "properties": {}
                    })),
                })
        return converted

    def _parse_response(self, resp) -> LLMResponse:
        """解析 Anthropic 响应为统一 LLMResponse / Parse Anthropic response to unified LLMResponse

        Anthropic 响应的 content 是一个块列表，每块为 text 或 tool_use 类型。
        Anthropic response content is a list of blocks, each being text or tool_use type.
        """
        text_parts: list[str] = []
        tool_calls: list[ToolCall] = []

        # 遍历内容块 / Iterate content blocks
        for block in resp.content:
            if block.type == "text":
                text_parts.append(block.text)
            elif block.type == "tool_use":
                # tool_use 块：block.input 是已解析的字典
                # tool_use block: block.input is already a parsed dict
                tool_calls.append(ToolCall(
                    name=block.name,
                    arguments=block.input if isinstance(block.input, dict) else {},
                    id=block.id,
                ))

        # token 用量 / Token usage
        input_tokens = resp.usage.input_tokens if resp.usage else 0
        output_tokens = resp.usage.output_tokens if resp.usage else 0

        return LLMResponse(
            content="".join(text_parts),
            tool_calls=tool_calls if tool_calls else None,
            input_tokens=input_tokens,
            output_tokens=output_tokens,
            model=self._model,
            provider=self._name,
            raw=resp.model_dump() if hasattr(resp, "model_dump") else None,
        )
