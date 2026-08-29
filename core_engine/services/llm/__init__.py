"""
core_engine.services.llm - LLM 引擎模块 / LLM Engine Module

提供统一的 LLM 调用接口，通过 LiteLLM 支持 100+ 服务商（GLM/DeepSeek/Claude/Ollama 等）。
Provides unified LLM calling interface via LiteLLM, supporting 100+ providers.

模块结构 / Module structure:
    - provider.py:           LLMProvider 抽象基类 / Abstract base class
    - litellm_provider.py:   LiteLLM 统一 Provider（默认主力，100+ 服务商）
                             LiteLLM unified provider (default primary, 100+ providers)
    - openai_provider.py:    OpenAI 兼容 Provider（高级回退）/ OpenAI-compatible (fallback)
    - anthropic_provider.py: Anthropic 原生 Provider（高级回退）/ Anthropic native (fallback)
    - catalog.py:            Provider 预置目录（25+ 服务商模板）/ Provider catalog
    - manager.py:            Provider 管理器（工厂+切换+测试）/ Provider manager
    - pricing.py:            各模型单价表与成本计算（LiteLLM+本地）/ Pricing table
    - cost_tracking.py:      成本追踪代理（自动记账）/ Cost tracking proxy

用法 / Usage:
    from core_engine.services.llm import get_provider, Message

    provider = get_provider()  # 获取当前激活的 Provider / Get active provider
    resp = await provider.chat([Message(role="user", content="你好")])
    print(resp.content, resp.cost_cny)
"""

from .provider import LLMProvider, Message, LLMResponse, ToolCall
from .litellm_provider import LiteLLMProvider
from .openai_provider import OpenAICompatibleProvider
from .anthropic_provider import AnthropicProvider
from .catalog import (
    PROVIDER_CATALOG,
    list_providers_catalog,
    get_provider_catalog_entry,
    get_models_for_provider,
    get_providers_by_region,
    get_cloud_providers,
    get_local_providers,
    build_litellm_model_string,
)
from .manager import (
    get_provider,
    get_raw_provider,
    use_provider,
    list_providers,
    list_available_models,
    test_provider,
    clear_cache,
    set_cost_log_callback,
)
from .cost_tracking import (
    CostTrackingProxy,
    set_render_id,
    reset_render_id,
    get_render_id,
)
from .pricing import calc_cost, get_price, list_models, is_local_model, USD_TO_CNY
from .roles import (
    ROLE_STORY_PROMPT,
    ROLE_ENGINE_CODE,
    ROLE_ASSET_2D,
    ROLE_ASSET_3D,
    ROLE_IMAGE,
    ALL_ROLES,
    ROLE_DESCRIPTIONS,
    resolve_role_provider_name,
    get_role_provider,
    get_all_roles_mapping,
    get_roles_description,
)

__all__ = [
    # 抽象与数据类 / Abstract & data classes
    "LLMProvider",
    "Message",
    "LLMResponse",
    "ToolCall",
    # Provider 实现 / Provider implementations
    "LiteLLMProvider",
    "OpenAICompatibleProvider",
    "AnthropicProvider",
    # Provider 目录 / Provider catalog
    "PROVIDER_CATALOG",
    "list_providers_catalog",
    "get_provider_catalog_entry",
    "get_models_for_provider",
    "get_providers_by_region",
    "get_cloud_providers",
    "get_local_providers",
    "build_litellm_model_string",
    # 管理器函数 / Manager functions
    "get_provider",
    "get_raw_provider",
    "use_provider",
    "list_providers",
    "list_available_models",
    "test_provider",
    "clear_cache",
    "set_cost_log_callback",
    # 成本追踪 / Cost tracking
    "CostTrackingProxy",
    "set_render_id",
    "reset_render_id",
    "get_render_id",
    # 单价表 / Pricing
    "calc_cost",
    "get_price",
    "list_models",
    "is_local_model",
    "USD_TO_CNY",
    # 多 LLM 角色映射 / Multi-LLM role mapping
    "ROLE_STORY_PROMPT",
    "ROLE_ENGINE_CODE",
    "ROLE_ASSET_2D",
    "ROLE_ASSET_3D",
    "ROLE_IMAGE",
    "ALL_ROLES",
    "ROLE_DESCRIPTIONS",
    "resolve_role_provider_name",
    "get_role_provider",
    "get_all_roles_mapping",
    "get_roles_description",
]
