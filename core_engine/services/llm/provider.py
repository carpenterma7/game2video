"""
core_engine.services.llm.provider - LLM Provider 抽象基类 / LLM Provider Abstract Base

定义所有 LLM Provider（GLM/DeepSeek/Claude/Ollama）的统一接口。
Defines the unified interface for all LLM providers (GLM/DeepSeek/Claude/Ollama).

设计要点 / Design notes:
    - 用 dataclass 而非 Pydantic（LLM 数据结构简单，轻量优先）
    - tools 参数用 OpenAI tool calling 格式（事实标准，Anthropic Provider 内部转换）
    - 流式接口供 UI 实时显示 AI "思考过程"
    - LLMResponse 含 token 用量，供成本追踪使用
"""

from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import AsyncIterator


# ============================================================================
# 数据类 / Data Classes
# ============================================================================

@dataclass
class Message:
    """对话消息 / Chat message

    Attributes:
        role: 角色 / Role
            - "system":    系统提示词 / System prompt
            - "user":      用户消息 / User message
            - "assistant": 助手回复 / Assistant reply
        content: 消息文本内容 / Message text content
    """
    role: str
    content: str


@dataclass
class ToolCall:
    """工具调用 / Tool call

    LLM 决定调用某个工具（Skill）时返回的结构。
    Structure returned when LLM decides to call a tool (Skill).

    Attributes:
        name: 工具名称（对应 Skill 名）/ Tool name (corresponds to Skill name)
        arguments: 工具参数（已解析为字典）/ Tool arguments (parsed as dict)
        id: 工具调用 ID（Anthropic 用，OpenAI 兼容接口可为空）
            Tool call ID (used by Anthropic, may be empty for OpenAI-compatible)
    """
    name: str
    arguments: dict = field(default_factory=dict)
    id: str | None = None


@dataclass
class LLMResponse:
    """LLM 响应 / LLM response

    封装 LLM 返回的内容、工具调用、token 用量等。
    Encapsulates LLM returned content, tool calls, token usage, etc.

    Attributes:
        content: 文本回复内容 / Text reply content
        tool_calls: 工具调用列表，None 表示无 / Tool call list, None = none
        input_tokens: 输入 token 数 / Input token count
        output_tokens: 输出 token 数 / Output token count
        model: 实际使用的模型名（用于成本计算）/ Actual model name (for cost calc)
        provider: Provider 名称 / Provider name
        cost_cny: 本次调用成本（人民币元），由 CostTrackingProxy 填充
                  Cost in CNY, filled by CostTrackingProxy
        raw: 原始响应（调试用）/ Raw response (for debugging)
    """
    content: str
    tool_calls: list[ToolCall] | None = None
    input_tokens: int = 0
    output_tokens: int = 0
    model: str = ""
    provider: str = ""
    cost_cny: float = 0.0
    raw: dict | None = None


# ============================================================================
# 抽象基类 / Abstract Base Class
# ============================================================================

class LLMProvider(ABC):
    """LLM 提供方统一接口 / Unified LLM provider interface

    所有 Provider（OpenAICompatibleProvider / AnthropicProvider）均实现此接口。
    All providers (OpenAICompatibleProvider / AnthropicProvider) implement this interface.

    实现方需实现 / Implementors must implement:
        - chat():   阻塞式对话（awaitable，一次返回完整结果，非流式）
                    Blocking chat (awaitable, returns full result at once, non-streaming)
        - stream(): 流式输出（逐 token 返回，用于 UI 实时显示）
                    Streaming output (token by token, for real-time UI display)
        - name:     Provider 名称属性 / Provider name property

    注 / Note:
        chat() 是 async 协程（awaitable），"阻塞式"指一次返回完整结果而非流式，
        并非指同步阻塞线程；此处改名以消除与 async 语义的歧义。
        chat() is an async coroutine (awaitable); "blocking" means returns a full
        result at once rather than streaming, not synchronous thread-blocking.
        Renamed wording to avoid conflict with async semantics.
    """

    @abstractmethod
    async def chat(
        self,
        messages: list[Message],
        tools: list[dict] | None = None,
        temperature: float = 0.7,
        max_tokens: int = 8192,
    ) -> LLMResponse:
        """阻塞式对话（awaitable）/ Blocking chat (awaitable)

        一次返回完整结果（非流式）。注意：方法是 async 协程，"阻塞式"仅指
        一次返回完整结果，而非同步阻塞线程。
        Returns a full result at once (non-streaming). Note: method is an async
        coroutine; "blocking" only means full-result-at-once, not synchronous blocking.

        Args:
            messages: 对话消息列表 / Chat message list
            tools: 可用工具列表（OpenAI tool calling 格式）/ Available tools (OpenAI format)
            temperature: 采样温度，0=确定性，1=高随机性 / Sampling temperature
            max_tokens: 最大输出 token 数 / Max output tokens

        Returns:
            LLMResponse 实例 / LLMResponse instance
        """
        ...

    @abstractmethod
    async def stream(
        self,
        messages: list[Message],
        **kwargs,
    ) -> AsyncIterator[str]:
        """流式输出 / Streaming output

        逐 token 返回文本，用于 UI 实时显示 AI "思考过程"。
        Returns text token by token, for real-time UI display of AI "thinking process".

        Args:
            messages: 对话消息列表 / Chat message list
            **kwargs: 其他参数（temperature/max_tokens 等）/ Other params

        Yields:
            文本片段 / Text chunks
        """
        ...
        # yield  # 使 mypy 识别为异步生成器 / Make mypy recognize as async generator
        # 注：抽象方法中不写 yield，子类实现时用 async for
        # Note: no yield here; subclasses implement with async for

    @property
    @abstractmethod
    def name(self) -> str:
        """Provider 名称 / Provider name（如 "glm" / "claude"）"""
        ...

    @property
    def model_name(self) -> str:
        """当前使用的模型名 / Current model name（子类可覆盖 / subclass can override）"""
        return ""
