"""
core_engine.services.llm.litellm_provider - LiteLLM 统一 Provider / Unified LiteLLM Provider

中文：通过 LiteLLM SDK 统一调用 100+ LLM 服务商（OpenAI/Anthropic/Gemini/GLM/DeepSeek/
     Qwen/Ollama/vLLM 等）。这是系统的主力 LLM Provider，其余 Provider
     （OpenAICompatibleProvider / AnthropicProvider）保留为高级自定义回退。
English: Unified gateway to 100+ LLM providers via LiteLLM SDK. This is the primary
         LLM provider; others (OpenAICompatibleProvider / AnthropicProvider) are kept
         as advanced custom fallbacks.

技术要点 / Technical notes:
    - 使用 litellm.acompletion() 异步调用（非部署 proxy，纯 SDK 模式）
      Uses litellm.acompletion() async call (pure SDK mode, no proxy deployment)
    - 模型字符串格式 "prefix/model"（如 "glm/glm-5.2"、"ollama/qwen2.5:32b"）
      Model string format "prefix/model" (e.g. "glm/glm-5.2", "ollama/qwen2.5:32b")
    - LiteLLM 内部处理各服务商的认证、路由、限流重试
      LiteLLM handles auth, routing, rate-limit retry internally
    - 支持环境变量 API Key（api_key_env 字段指定）/ Supports env-var API keys
    - 响应格式统一为 OpenAI ChatCompletion 格式（LiteLLM 自动转换）
      Response normalized to OpenAI ChatCompletion format (LiteLLM auto-converts)

配置示例 / Configuration examples:
    GLM:        prefix="glm",      model="glm-5.2",    api_key="xxx"
    DeepSeek:   prefix="deepseek", model="deepseek-chat", api_key="xxx"
    Ollama:     prefix="ollama",   model="qwen2.5:32b", api_key="ollama"
    Claude:     prefix="anthropic",model="claude-sonnet-4-5-20250514", api_key="xxx"
"""

import json
import logging
import os
from typing import AsyncIterator

from .provider import LLMProvider, Message, LLMResponse, ToolCall
from .catalog import build_litellm_model_string

logger = logging.getLogger(__name__)


# ============================================================================
# LiteLLM 统一 Provider / Unified LiteLLM Provider
# ============================================================================

class LiteLLMProvider(LLMProvider):
    """LiteLLM 统一 LLM Provider / Unified LLM Provider via LiteLLM

    中文：通过 litellm.acompletion() 统一调用所有 LLM 服务商。
         这是系统默认的 Provider 类型，支持 100+ 服务商。
    English: Calls all LLM providers uniformly via litellm.acompletion().
             This is the default provider type, supporting 100+ providers.

    Args:
        litellm_prefix: LiteLLM 模型前缀（如 "glm" / "anthropic" / "ollama"）
                        LiteLLM model prefix (e.g. "glm" / "anthropic" / "ollama")
        model: 模型名（如 "glm-5.2" / "claude-sonnet-4-5-20250514"）
               Model name (e.g. "glm-5.2" / "claude-sonnet-4-5-20250514")
        name: Provider 显示名（如 "glm"）/ Provider display name
        api_key: API 密钥（空则从环境变量读取）/ API key (empty = read from env)
        base_url: 自定义 API 基础 URL（空则用 LiteLLM 默认）/ Custom API base URL
        api_key_env: API Key 环境变量名（如 "GLM_API_KEY"）/ API key env var name
        timeout: 请求超时秒数 / Request timeout in seconds
        max_retries: 最大重试次数（LiteLLM 内部处理）/ Max retries (LiteLLM internal)
    """

    def __init__(
        self,
        litellm_prefix: str,
        model: str,
        name: str,
        api_key: str = "",
        base_url: str = "",
        api_key_env: str = "",
        # 中文：超时从 120s 提升到 300s——glm-5.2 生成 8192 token 的代码/修复调用
        #      常耗时 120-180s，120s 默认值会导致超时后 litellm 重试 3 次（总 ~360s）仍失败。
        # English: Timeout raised from 120s to 300s—glm-5.2 generating 8192 tokens for
        #          code/repair calls often takes 120-180s; 120s default causes timeout
        #          then litellm retries 3x (~360s total) and still fails.
        timeout: float = 300.0,
        # 中文：重试次数从 3 降到 1——超时后重试 3 次总等待 ~4x timeout，过于浪费；
        #      降为 1 次重试（共 2 次尝试）在偶尔网络抖动时仍能恢复。
        # English: Retries reduced from 3 to 1—retrying 3x on timeout means ~4x timeout
        #          total wait, too wasteful; 1 retry (2 total attempts) still recovers
        #          from occasional network hiccups.
        max_retries: int = 1,
    ):
        self._litellm_prefix = litellm_prefix
        self._model = model
        self._name = name
        self._base_url = base_url
        self._api_key_env = api_key_env
        self._timeout = timeout
        self._max_retries = max_retries

        # 构建 LiteLLM 模型字符串 / Build LiteLLM model string
        self._litellm_model = build_litellm_model_string(litellm_prefix, model)

        # 解析 API Key：优先显式传入，其次环境变量 / Resolve API key
        resolved_key = api_key
        if not resolved_key and api_key_env:
            resolved_key = os.environ.get(api_key_env, "")
        self._api_key = resolved_key

        # 配置 LiteLLM 全局参数 / Configure LiteLLM global params
        self._configure_litellm()

    def _configure_litellm(self) -> None:
        """配置 LiteLLM 全局参数 / Configure LiteLLM global parameters

        中文：设置超时、重试次数、日志级别等。LiteLLM 的配置是全局的，
             但每次调用可覆盖。
        English: Sets timeout, retries, log level. LiteLLM config is global
                 but can be overridden per call.
        """
        try:
            import litellm
            # 关闭 LiteLLM 的冗余日志 / Disable LiteLLM verbose logging
            litellm.set_verbose = False
            # 设置全局超时 / Set global timeout
            litellm.request_timeout = self._timeout
            # 启用重试 / Enable retries
            litellm.num_retries = self._max_retries
        except ImportError:
            logger.warning(
                "litellm 未安装，LiteLLMProvider 将无法工作 / "
                "litellm not installed, LiteLLMProvider will not work"
            )

    # ===== 接口实现 / Interface implementation =====

    async def chat(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        temperature: float = 0.7,
        max_tokens: int = 8192,
    ) -> LLMResponse:
        """阻塞式对话（awaitable）/ Blocking chat (awaitable)

        中文：通过 litellm.acompletion() 调用 LLM，返回完整响应。
             LiteLLM 自动处理认证、路由、限流重试。
        English: Calls LLM via litellm.acompletion(), returns full response.
                 LiteLLM handles auth, routing, rate-limit retry automatically.

        Args:
            messages: 对话消息列表 / Chat message list
            tools: 可用工具列表（OpenAI tool calling 格式）/ Available tools (OpenAI format)
            temperature: 采样温度 / Sampling temperature
            max_tokens: 最大输出 token 数 / Max output tokens

        Returns:
            统一的 LLMResponse 实例 / Unified LLMResponse instance
        """
        import litellm

        # 构建请求参数 / Build request kwargs
        kwargs: dict = {
            "model": self._litellm_model,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
            "temperature": temperature,
            "max_tokens": max_tokens,
            "timeout": self._timeout,
            "num_retries": self._max_retries,
        }

        # API Key（本地模型如 ollama 可为空）/ API key (empty for local models like ollama)
        if self._api_key:
            kwargs["api_key"] = self._api_key

        # 自定义 base_url（如 Ollama/vLLM 本地地址）/ Custom base URL
        if self._base_url:
            kwargs["api_base"] = self._base_url

        # 工具调用 / Tool calling
        if tools:
            kwargs["tools"] = tools

        try:
            resp = await litellm.acompletion(**kwargs)
            return self._parse_response(resp)
        except Exception as e:
            logger.error(
                f"[{self._name}] LiteLLM 调用失败 / LiteLLM call failed: "
                f"model={self._litellm_model}, error={e}"
            )
            raise

    async def stream(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        **kwargs,
    ) -> AsyncIterator[str]:
        """流式输出 / Streaming output

        中文：通过 litellm.acompletion(stream=True) 流式获取文本，
             逐 token yield，用于 UI 实时显示。
        English: Streams text via litellm.acompletion(stream=True),
                 yields token by token for real-time UI display.

        Args:
            messages: 对话消息列表 / Chat message list
            tools: 可用工具列表（可选）/ Available tools (optional)
            **kwargs: 其他参数（temperature/max_tokens 等）/ Other params
        """
        import litellm

        create_kwargs: dict = {
            "model": self._litellm_model,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
            "stream": True,
            "temperature": kwargs.get("temperature", 0.7),
            "max_tokens": kwargs.get("max_tokens", 8192),
            "timeout": self._timeout,
        }

        if self._api_key:
            create_kwargs["api_key"] = self._api_key
        if self._base_url:
            create_kwargs["api_base"] = self._base_url
        if tools:
            create_kwargs["tools"] = tools

        try:
            stream = await litellm.acompletion(**create_kwargs)
            async for chunk in stream:
                # LiteLLM 流式响应格式与 OpenAI 一致 / Same format as OpenAI
                if chunk.choices and chunk.choices[0].delta.content:
                    yield chunk.choices[0].delta.content
        except Exception as e:
            logger.error(
                f"[{self._name}] LiteLLM 流式调用失败 / LiteLLM stream failed: "
                f"model={self._litellm_model}, error={e}"
            )
            raise

    @property
    def name(self) -> str:
        """Provider 名称 / Provider name"""
        return self._name

    @property
    def model_name(self) -> str:
        """当前模型名 / Current model name"""
        return self._model

    @property
    def litellm_model_string(self) -> str:
        """完整的 LiteLLM 模型字符串 / Full LiteLLM model string (e.g. "glm/glm-5.2")"""
        return self._litellm_model

    # ===== 内部方法 / Internal methods =====

    def _parse_response(self, resp) -> LLMResponse:
        """解析 LiteLLM 响应为统一 LLMResponse / Parse LiteLLM response to unified LLMResponse

        中文：LiteLLM 返回的 ModelResponse 与 OpenAI ChatCompletion 格式一致，
             直接解析 choices[0].message 和 usage 字段。
        English: LiteLLM's ModelResponse matches OpenAI ChatCompletion format;
                 parse choices[0].message and usage directly.

        Args:
            resp: litellm.acompletion() 返回的 ModelResponse 对象
                  ModelResponse object from litellm.acompletion()

        Returns:
            统一的 LLMResponse 实例 / Unified LLMResponse instance
        """
        # LiteLLM ModelResponse 结构与 OpenAI 一致 / Same structure as OpenAI
        choice = resp.choices[0].message

        # 解析 tool_calls / Parse tool calls
        tool_calls: list[ToolCall] | None = None
        if hasattr(choice, "tool_calls") and choice.tool_calls:
            tool_calls = []
            for tc in choice.tool_calls:
                # arguments 是 JSON 字符串，需解析 / arguments is JSON string, parse it
                try:
                    raw_args = tc.function.arguments if hasattr(tc, "function") else "{}"
                    args = json.loads(raw_args) if raw_args else {}
                except (json.JSONDecodeError, TypeError):
                    logger.warning(
                        f"tool_call arguments JSON 解析失败 / "
                        f"tool_call arguments JSON parse failed: {raw_args}"
                    )
                    args = {"_raw": str(raw_args) if raw_args else ""}

                tool_calls.append(ToolCall(
                    name=tc.function.name if hasattr(tc, "function") else "",
                    arguments=args,
                    id=getattr(tc, "id", None),
                ))

        # 提取 token 用量 / Extract token usage
        input_tokens = 0
        output_tokens = 0
        if hasattr(resp, "usage") and resp.usage:
            input_tokens = getattr(resp.usage, "prompt_tokens", 0) or 0
            output_tokens = getattr(resp.usage, "completion_tokens", 0) or 0

        # 提取实际使用的模型名 / Extract actual model name used
        actual_model = getattr(resp, "model", self._model) or self._model

        return LLMResponse(
            content=choice.content or "",
            tool_calls=tool_calls,
            input_tokens=input_tokens,
            output_tokens=output_tokens,
            model=actual_model,
            provider=self._name,
            raw=resp.model_dump() if hasattr(resp, "model_dump") else None,
        )
