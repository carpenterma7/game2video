"""
core_engine.services.llm.manager - Provider 管理器 / Provider Manager

根据配置创建并缓存 LLMProvider 实例，支持运行时切换。
Creates and caches LLMProvider instances based on config, supports runtime switching.

职责 / Responsibilities:
    1. 读取 config.json 中的 LLM 配置 / Read LLM config from config.json
    2. 根据配置创建对应 Provider（OpenAI 兼容 / Anthropic）
       Create corresponding provider based on config
    3. 缓存 Provider 实例（避免重复创建客户端）
       Cache provider instances (avoid recreating clients)
    4. 可选包装 CostTrackingProxy / Optionally wrap with CostTrackingProxy
    5. 提供切换、测试、列出等管理方法 / Provide switch/test/list management methods

用法 / Usage:
    from core_engine.services.llm.manager import get_provider

    # 获取当前激活的 Provider（带成本追踪）/ Get active provider (with cost tracking)
    provider = get_provider()
    resp = await provider.chat(messages)

    # 获取指定 Provider / Get specific provider
    provider = get_provider("claude")

    # 切换默认 Provider / Switch default provider
    use_provider("deepseek")

    # 测试连接 / Test connection
    ok, msg = await test_provider("glm")
"""

import logging

from ...core.config import get_config, AppConfig
from ...core.i18n import _
from .provider import LLMProvider, Message
from .litellm_provider import LiteLLMProvider
from .openai_provider import OpenAICompatibleProvider
from .anthropic_provider import AnthropicProvider
from .catalog import get_provider_catalog_entry, get_models_for_provider
from .cost_tracking import (
    CostTrackingProxy,
    set_render_id,
    reset_render_id,
    get_render_id,
)

logger = logging.getLogger(__name__)


# ============================================================================
# 全局缓存 / Global Cache
# ============================================================================

# Provider 实例缓存：{provider_name: LLMProvider} / Provider instance cache
_provider_cache: dict[str, LLMProvider] = {}

# 成本记录回调（由 DB 模块设置）/ Cost log callback (set by DB module)
_cost_log_callback = None


# ============================================================================
# 核心函数 / Core Functions
# ============================================================================

def get_provider(name: str | None = None) -> LLMProvider:
    """获取 LLM Provider（带成本追踪）/ Get LLM provider (with cost tracking)

    首次调用时根据配置创建并缓存，后续直接返回缓存。
    Creates and caches on first call, returns cached on subsequent calls.

    Args:
        name: Provider 名称（如 "glm"），None 则用配置中的默认 Provider
              Provider name (e.g. "glm"), None = use default from config

    Returns:
        LLMProvider 实例（已包装 CostTrackingProxy）
        LLMProvider instance (wrapped with CostTrackingProxy)

    Raises:
        ValueError: Provider 不存在或配置错误 / Provider not found or misconfigured
    """
    cfg = get_config()
    provider_name = name or cfg.llm.provider

    # 缓存命中 / Cache hit
    if provider_name in _provider_cache:
        return _provider_cache[provider_name]

    # 创建新实例 / Create new instance
    provider = _create_provider(provider_name, cfg)

    # 包装成本追踪代理 / Wrap with cost tracking proxy
    # render_id 不在此硬编码：运行时通过 set_render_id() 在当前异步上下文中设置，
    # CostTrackingProxy 记录成本时从 contextvars 读取，归因到具体渲染任务。
    # render_id not hardcoded here: set at runtime via set_render_id() in the
    # current async context; CostTrackingProxy reads it from contextvars when logging.
    wrapped = CostTrackingProxy(
        provider=provider,
        log_callback=_cost_log_callback,
        render_id=None,
    )

    _provider_cache[provider_name] = wrapped
    return wrapped


def get_raw_provider(name: str | None = None) -> LLMProvider:
    """获取原始 Provider（不带成本追踪）/ Get raw provider (without cost tracking)

    用于 g2v llm test 等诊断场景，避免污染成本统计。
    Used for diagnostic scenarios like g2v llm test, avoiding cost stat pollution.

    Args:
        name: Provider 名称，None 则用默认 / Provider name, None = default

    Returns:
        原始 LLMProvider 实例 / Raw LLMProvider instance
    """
    cfg = get_config()
    provider_name = name or cfg.llm.provider
    return _create_provider(provider_name, cfg)


def _create_provider(name: str, cfg: AppConfig) -> LLMProvider:
    """根据配置创建 Provider 实例（内部函数）/ Create provider instance from config (internal)

    中文：根据 Provider 配置的 type 字段创建对应的 LLMProvider 实例。
         litellm 为默认主力类型，openai_compatible/anthropic 为高级回退。
    English: Creates the corresponding LLMProvider instance based on the
             provider config's type field. litellm is default primary;
             openai_compatible/anthropic are advanced fallbacks.

    Args:
        name: Provider 名称 / Provider name
        cfg: 应用配置 / App config

    Returns:
        LLMProvider 实例（未包装成本追踪）/ LLMProvider instance (no cost tracking)

    Raises:
        ValueError: Provider 不存在或类型未知 / Provider not found or type unknown
    """
    if name not in cfg.llm.providers:
        available = list(cfg.llm.providers.keys())
        raise ValueError(
            f"LLM Provider '{name}' 未找到 / not found. "
            f"可用 / Available: {available}"
        )

    pcfg = cfg.llm.providers[name]

    # 校验必填项 / Validate required fields
    # 本地模型（is_local=True）允许空 API Key / Local models allow empty API key
    if not pcfg.api_key and not pcfg.is_local:
        # 尝试从环境变量读取 / Try reading from env var
        if pcfg.api_key_env:
            import os
            env_key = os.environ.get(pcfg.api_key_env, "")
            if not env_key:
                raise ValueError(
                    f"Provider '{name}' 缺少 api_key / missing api_key. "
                    f"请运行 / Please run: g2v config set llm.providers.{name}.api_key YOUR_KEY "
                    f"或设置环境变量 / or set env var: {pcfg.api_key_env}"
                )
        else:
            raise ValueError(
                f"Provider '{name}' 缺少 api_key / missing api_key. "
                f"请运行 / Please run: g2v config set llm.providers.{name}.api_key YOUR_KEY"
            )

    if not pcfg.model:
        raise ValueError(
            f"Provider '{name}' 缺少 model / missing model. "
            f"请运行 / Please run: g2v config set llm.providers.{name}.model MODEL_NAME"
        )

    # 根据类型创建 / Create by type
    if pcfg.type == "litellm":
        # LiteLLM 统一接口（默认主力）/ LiteLLM unified interface (default primary)
        if not pcfg.litellm_prefix:
            # 从目录补全 prefix / Auto-fill prefix from catalog
            cat_entry = get_provider_catalog_entry(name)
            prefix = cat_entry.get("litellm_prefix", "") if cat_entry else ""
            if not prefix:
                raise ValueError(
                    f"Provider '{name}' 缺少 litellm_prefix / missing litellm_prefix. "
                    f"请在目录中配置或手动设置 / Configure in catalog or set manually"
                )
        else:
            prefix = pcfg.litellm_prefix

        return LiteLLMProvider(
            litellm_prefix=prefix,
            model=pcfg.model,
            name=name,
            api_key=pcfg.api_key,
            base_url=pcfg.base_url,
            api_key_env=pcfg.api_key_env,
            # 中文：超时 300s + 重试 1 次——glm-5.2 生成 8192 token 的调用常耗时 120-180s
            # English: 300s timeout + 1 retry—glm-5.2 generating 8192 tokens takes 120-180s
            timeout=300.0,
            max_retries=1,
        )

    elif pcfg.type == "openai_compatible":
        # OpenAI 兼容接口（高级回退）/ OpenAI-compatible (advanced fallback)
        if not pcfg.base_url:
            raise ValueError(
                f"Provider '{name}' 缺少 base_url / missing base_url"
            )
        return OpenAICompatibleProvider(
            base_url=pcfg.base_url,
            api_key=pcfg.api_key,
            model=pcfg.model,
            name=name,
        )

    elif pcfg.type == "anthropic":
        # Anthropic 原生接口（高级回退）/ Anthropic native (advanced fallback)
        return AnthropicProvider(
            api_key=pcfg.api_key,
            model=pcfg.model,
            name=name,
            base_url=pcfg.base_url or None,
        )

    else:
        raise ValueError(
            f"未知的 Provider 类型 / Unknown provider type: {pcfg.type}. "
            f"支持 / Supported: litellm, openai_compatible, anthropic"
        )


# ============================================================================
# 管理函数 / Management Functions
# ============================================================================

def use_provider(name: str) -> None:
    """切换默认 Provider / Switch default provider

    修改配置中的 llm.provider 并保存，清空缓存。
    Modifies llm.provider in config and saves, clears cache.

    Args:
        name: 要切换到的 Provider 名称 / Provider name to switch to

    Raises:
        ValueError: Provider 不存在 / Provider not found
    """
    cfg = get_config()
    if name not in cfg.llm.providers:
        raise ValueError(
            f"Provider '{name}' 不存在 / not found. "
            f"可用 / Available: {list(cfg.llm.providers.keys())}"
        )

    cfg.llm.provider = name
    from ...core.config import save_config
    save_config(cfg)
    clear_cache()
    logger.info(f"已切换 Provider / Switched provider to: {name}")


def list_providers() -> list[dict]:
    """列出所有已配置的 Provider / List all configured providers

    Returns:
        Provider 信息列表 / Provider info list:
            [{"name": "glm", "type": "litellm", "model": "glm-5.2",
              "is_active": True, "has_key": True, "region": "china",
              "features": ["function_calling", "vision"], "is_local": False}, ...]
    """
    cfg = get_config()
    result: list[dict] = []
    for name, pcfg in cfg.llm.providers.items():
        result.append({
            "name": name,
            "type": pcfg.type,
            "model": pcfg.model,
            "base_url": pcfg.base_url,
            "is_active": name == cfg.llm.provider,
            "has_key": bool(pcfg.api_key),
            "display_name": pcfg.name or name,
            # 新增字段 / New fields
            "litellm_prefix": pcfg.litellm_prefix,
            "region": pcfg.region,
            "features": pcfg.features,
            "docs_url": pcfg.docs_url,
            "is_local": pcfg.is_local,
            "api_key_env": pcfg.api_key_env,
        })
    return result


def list_available_models(provider: str) -> tuple[list[str], str]:
    """列出指定 Provider 支持的模型 / List supported models for a provider

    中文：从 catalog 查询指定 Provider 的模型列表和默认模型。
    English: Queries the catalog for supported models and default model.

    Args:
        provider: Provider 名称（如 "glm"）/ Provider name

    Returns:
        (模型列表, 默认模型) / (model list, default model)

    Raises:
        ValueError: Provider 不在目录中 / Provider not in catalog
    """
    return get_models_for_provider(provider)


def clear_cache() -> None:
    """清空 Provider 缓存 / Clear provider cache

    配置变更后调用，强制重新创建 Provider 实例。
    Call after config changes to force recreating provider instances.
    """
    _provider_cache.clear()
    logger.debug("Provider 缓存已清空 / Provider cache cleared")


async def test_provider(name: str | None = None) -> tuple[bool, str]:
    """测试 Provider 连接 / Test provider connection

    发送一个简单的 hello 消息，验证 API Key 和网络是否正常。
    Sends a simple hello message to verify API key and network.

    Args:
        name: Provider 名称，None 则测试当前 / Provider name, None = current

    Returns:
        (成功与否, 消息) / (success, message)
        - (True, "GLM-5.2 连接正常 / connected")
        - (False, "API Key 无效 / invalid API key")
    """
    try:
        provider = get_raw_provider(name)
        cfg = get_config()
        provider_name = name or cfg.llm.provider
        model = cfg.llm.providers[provider_name].model

        # 发送测试消息 / Send test message
        resp = await provider.chat(
            messages=[Message(role="user", content="Hi, reply with 'OK' only.")],
            temperature=0.0,
            max_tokens=10,
        )
        return True, _(
            f"{provider_name} ({model}) 连接正常 / connected. "
            f"回复 / Reply: {resp.content[:50]}"
        )
    except ValueError as e:
        return False, str(e)
    except Exception as e:
        return False, f"{name or 'provider'} 连接失败 / connection failed: {e}"


def set_cost_log_callback(callback) -> None:
    """设置成本记录回调 / Set cost log callback

    由数据库模块调用，注册后所有 LLM 调用的成本都会记录到 DB。
    Called by DB module; after registration, all LLM call costs are logged to DB.

    Args:
        callback: 异步回调函数 / Async callback function
            签名 / Signature: async def callback(
                render_id: str, provider: str, model: str,
                input_tokens: int, output_tokens: int,
                cost_cny: float, duration_ms: int
            ) -> None
    """
    global _cost_log_callback
    _cost_log_callback = callback
    # 清空缓存以使新回调生效 / Clear cache to apply new callback
    clear_cache()
    logger.debug("成本记录回调已设置 / Cost log callback set")
