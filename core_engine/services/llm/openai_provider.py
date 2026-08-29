"""
core_engine.services.llm.openai_provider - OpenAI 兼容 Provider / OpenAI-Compatible Provider

支持所有 OpenAI 兼容 API 端点：GLM-5.2（智谱）、DeepSeek、Ollama、Qwen 等。
Supports all OpenAI-compatible API endpoints: GLM-5.2, DeepSeek, Ollama, Qwen, etc.

通过官方 openai SDK（1.x）的 base_url 参数指向不同服务商。
Uses the official openai SDK (1.x) with base_url parameter to point to different providers.

配置示例 / Configuration examples:
    GLM-5.2:      base_url="https://open.bigmodel.cn/api/paas/v4/"
    DeepSeek:     base_url="https://api.deepseek.com/v1"
    Ollama(本地): base_url="http://localhost:11434/v1/"  api_key="ollama"

技术要点 / Technical notes:
    - 用 openai.AsyncOpenAI 客户端（支持任意 OpenAI 兼容端点）
    - tool calling 用 OpenAI 标准格式
    - 错误处理：API Key 无效、额度不足、网络超时分别返回明确错误
    - 重试机制：429 限流时指数退避（最多 3 次）
"""

import asyncio
import json
import logging
from typing import AsyncIterator

from openai import AsyncOpenAI, APIError, APIConnectionError, RateLimitError

from .provider import LLMProvider, Message, LLMResponse, ToolCall

logger = logging.getLogger(__name__)


# ============================================================================
# OpenAI 兼容 Provider / OpenAI-Compatible Provider
# ============================================================================

class OpenAICompatibleProvider(LLMProvider):
    """OpenAI 兼容接口 Provider / OpenAI-compatible interface provider

    适用于 GLM-5.2 / DeepSeek / Qwen / Ollama 等所有兼容 OpenAI API 格式的服务商。
    Suitable for all providers compatible with OpenAI API format.

    Args:
        base_url: API 基础 URL / API base URL
        api_key: API 密钥 / API key
        model: 默认模型名 / Default model name
        name: Provider 显示名（如 "glm"）/ Provider display name
        timeout: 请求超时秒数 / Request timeout in seconds
        max_retries: 429 限流时最大重试次数 / Max retries on 429 rate limit
    """

    def __init__(
        self,
        base_url: str,
        api_key: str,
        model: str,
        name: str,
        timeout: float = 120.0,
        max_retries: int = 3,
    ):
        self._name = name
        self._model = model
        self._max_retries = max_retries

        # 创建异步客户端 / Create async client
        # max_retries=0 关闭 SDK 内置重试，由本 Provider 统一控制重试
        # max_retries=0 disables SDK built-in retry; this provider controls retries
        self.client = AsyncOpenAI(
            base_url=base_url,
            api_key=api_key,
            timeout=timeout,
            max_retries=0,
        )

    # ===== 接口实现 / Interface implementation =====

    async def chat(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        temperature: float = 0.7,
        max_tokens: int = 8192,
    ) -> LLMResponse:
        """阻塞式对话（带重试）/ Blocking chat (with retry)

        实现 06 文档 M2.2 规范，429 限流时指数退避重试。
        Implements 06 doc M2.2 spec, exponential backoff on 429 rate limit.

        注：方法名为 async，"阻塞式"指一次返回完整结果（非流式），与 async 语义不冲突。
        Note: method is async; "blocking" means returns full result at once (non-streaming),
        not conflicting with async semantics.
        """
        # 构建请求参数 / Build request kwargs
        kwargs = {
            "model": self._model,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
            "temperature": temperature,
            "max_tokens": max_tokens,
        }
        if tools:
            kwargs["tools"] = tools

        # 带重试的调用 / Call with retry
        last_error: Exception | None = None
        for attempt in range(self._max_retries + 1):
            try:
                resp = await self.client.chat.completions.create(**kwargs)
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
                # 网络错误：重试一次 / Network error: retry once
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

        逐 token 返回文本，用于 UI 实时显示。
        Returns text token by token, for real-time UI display.

        Args:
            messages: 对话消息列表 / Chat message list
            tools: 可用工具列表（OpenAI tool calling 格式，可选）
                   Available tools (OpenAI tool calling format, optional)
            **kwargs: 其他参数（temperature/max_tokens 等）/ Other params
        """
        # 构建请求参数 / Build request kwargs
        create_kwargs: dict = {
            "model": self._model,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
            "stream": True,
            "temperature": kwargs.get("temperature", 0.7),
            "max_tokens": kwargs.get("max_tokens", 8192),
        }
        if tools:
            create_kwargs["tools"] = tools

        stream = await self.client.chat.completions.create(**create_kwargs)

        async for chunk in stream:
            # 每个 chunk 含一个 delta，可能为空 / Each chunk contains a delta, may be empty
            if chunk.choices and chunk.choices[0].delta.content:
                yield chunk.choices[0].delta.content

    @property
    def name(self) -> str:
        """Provider 名称 / Provider name"""
        return self._name

    @property
    def model_name(self) -> str:
        """当前模型名 / Current model name"""
        return self._model

    # ===== 内部方法 / Internal methods =====

    def _parse_response(self, resp) -> LLMResponse:
        """解析 OpenAI 响应为统一 LLMResponse / Parse OpenAI response to unified LLMResponse

        Args:
            resp: openai SDK 返回的 ChatCompletion 对象
                  ChatCompletion object returned by openai SDK

        Returns:
            统一的 LLMResponse 实例 / Unified LLMResponse instance
        """
        choice = resp.choices[0].message

        # 解析 tool_calls / Parse tool calls
        tool_calls: list[ToolCall] | None = None
        if choice.tool_calls:
            tool_calls = []
            for tc in choice.tool_calls:
                # arguments 是 JSON 字符串，需解析 / arguments is JSON string, parse it
                try:
                    args = json.loads(tc.function.arguments) if tc.function.arguments else {}
                except json.JSONDecodeError:
                    # JSON 解析失败，保留原始字符串 / JSON parse failed, keep raw string
                    logger.warning(
                        f"tool_call arguments JSON 解析失败 / "
                        f"tool_call arguments JSON parse failed: {tc.function.arguments}"
                    )
                    args = {"_raw": tc.function.arguments}

                tool_calls.append(ToolCall(
                    name=tc.function.name,
                    arguments=args,
                    id=tc.id,
                ))

        # 提取 token 用量 / Extract token usage
        input_tokens = resp.usage.prompt_tokens if resp.usage else 0
        output_tokens = resp.usage.completion_tokens if resp.usage else 0

        return LLMResponse(
            content=choice.content or "",
            tool_calls=tool_calls,
            input_tokens=input_tokens,
            output_tokens=output_tokens,
            model=self._model,
            provider=self._name,
            raw=resp.model_dump() if hasattr(resp, "model_dump") else None,
        )
