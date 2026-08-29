"""
core_engine.services.llm.pricing - LLM 单价表与成本计算 / LLM Pricing Table & Cost Calculation

维护各 LLM 模型的单价（人民币元 / 百万 token），提供成本计算函数。
Maintains unit prices for each LLM model (CNY / million tokens), provides cost calculation.

数据来源 / Data sources:
    - GLM (智谱): https://open.bigmodel.cn/pricing
    - DeepSeek:  https://www.deepseek.com/pricing
    - Claude:    https://www.anthropic.com/pricing (美元，按汇率换算 / USD, converted via rate)
    - OpenAI:    https://openai.com/api/pricing/ (美元，按汇率换算 / USD, converted via rate)
    - Ollama:    本地运行，零成本 / Local runtime, zero cost

注意 / Note:
    - 单价随厂商调价变动，需定期更新 / Prices change, update periodically
    - 未知模型用默认估值，避免漏记成本 / Unknown models use default estimate
    - 美元定价统一通过 USD_TO_CNY 常量换算，避免汇率不一致 / USD prices converted via single USD_TO_CNY constant
    - 模型查找采用"精确匹配 → 最长前缀匹配"，覆盖带日期/变体后缀的模型名
      Model lookup: exact match → longest prefix match, covers dated/variant model names
"""

import logging

logger = logging.getLogger(__name__)


# ============================================================================
# 汇率常量 / Exchange Rate Constant
# ============================================================================

# 美元 → 人民币统一汇率，所有 USD 定价模型均通过此常量换算 / Unified USD→CNY rate
USD_TO_CNY: float = 7.2


# ============================================================================
# 单价表 / Pricing Table
# ============================================================================

# 单价单位：人民币元 / 百万 token（即 ¥/M tokens）
# Unit: CNY / million tokens
# 美元定价模型以 `USD * USD_TO_CNY` 形式书写，确保汇率统一 / USD-priced models written as `USD * USD_TO_CNY`
PRICING: dict[str, dict[str, float]] = {
    # ===== 智谱 GLM 系列 / Zhipu GLM series（人民币定价 / CNY native）=====
    "glm-5.2":               {"input": 0.5,  "output": 1.5},
    "glm-4.6":               {"input": 0.5,  "output": 1.5},
    "glm-4-plus":            {"input": 5.0,  "output": 5.0},
    "glm-4-air":             {"input": 0.1,  "output": 0.1},
    "glm-4-flash":           {"input": 0.0,  "output": 0.0},   # 免费 / free

    # ===== DeepSeek 系列 / DeepSeek series（人民币定价 / CNY native）=====
    "deepseek-chat":         {"input": 1.0,  "output": 2.0},
    "deepseek-reasoner":     {"input": 4.0,  "output": 16.0},

    # ===== Anthropic Claude 系列（美元定价，统一用 USD_TO_CNY 换算）/ Claude series =====
    # 官方定价 / Official pricing:
    #   Sonnet 系列 / Sonnet family:  $3 / $15   per M tokens
    #   Haiku 4:                     $0.75 / $3.75 per M tokens
    #   Haiku 3:                     $0.25 / $1.25 per M tokens
    "claude-sonnet-4-5":     {"input": 3.0 * USD_TO_CNY,  "output": 15.0 * USD_TO_CNY},   # $3 / $15
    "claude-sonnet-4":       {"input": 3.0 * USD_TO_CNY,  "output": 15.0 * USD_TO_CNY},   # $3 / $15
    "claude-3-5-sonnet":     {"input": 3.0 * USD_TO_CNY,  "output": 15.0 * USD_TO_CNY},   # $3 / $15
    "claude-haiku-4":        {"input": 0.75 * USD_TO_CNY, "output": 3.75 * USD_TO_CNY},   # $0.75 / $3.75
    "claude-3-haiku":        {"input": 0.25 * USD_TO_CNY, "output": 1.25 * USD_TO_CNY},   # $0.25 / $1.25

    # ===== OpenAI 系列（美元定价，统一用 USD_TO_CNY 换算）/ OpenAI series =====
    # 作为前缀匹配的基键：gpt-4o-2024-08-06 等带后缀变体可命中 gpt-4o
    # Base keys for prefix matching: dated variants like gpt-4o-2024-08-06 match gpt-4o
    "gpt-4o":                {"input": 2.5 * USD_TO_CNY,  "output": 10.0 * USD_TO_CNY},   # $2.5 / $10
    "gpt-4o-mini":           {"input": 0.15 * USD_TO_CNY, "output": 0.6 * USD_TO_CNY},    # $0.15 / $0.6

    # ===== Qwen 系列（通义千问）/ Qwen series =====
    "qwen-plus":             {"input": 0.8,  "output": 2.0},
    "qwen-turbo":            {"input": 0.3,  "output": 0.6},
    "qwen-max":              {"input": 5.0,  "output": 15.0},

    # ===== Ollama 本地模型（零成本）/ Ollama local models (zero cost) =====
    # 本地运行的模型不产生 API 费用，但消耗本地算力
    # Local models have no API cost, but consume local compute
    "qwen2.5:32b":           {"input": 0.0,  "output": 0.0},
    "qwen2.5:14b":           {"input": 0.0,  "output": 0.0},
    "llama3.1:70b":          {"input": 0.0,  "output": 0.0},
    "llama3.1:8b":           {"input": 0.0,  "output": 0.0},
}

# 未知模型的默认估值（避免漏记成本）/ Default estimate for unknown models
DEFAULT_PRICE = {"input": 1.0, "output": 3.0}


# ============================================================================
# LiteLLM 定价表集成 / LiteLLM Pricing Integration
# ============================================================================

def _lookup_litellm_price(model: str) -> dict[str, float] | None:
    """从 LiteLLM 内置定价表查询模型单价 / Query price from LiteLLM built-in pricing

    中文：LiteLLM 维护了 100+ 服务商的定价表（litellm.model_cost），定期更新。
         定价以 USD/token 为单位，此处换算为 CNY/百万 token。
    English: LiteLLM maintains pricing for 100+ providers (litellm.model_cost),
             updated regularly. Prices are in USD/token, converted to CNY/million tokens here.

    Args:
        model: 模型名（如 "glm-5.2" / "gpt-4o"）/ Model name

    Returns:
        {"input": float, "output": float}（CNY/百万token）/ (CNY/million tokens)
        未命中返回 None / None if not found
    """
    if not model:
        return None

    try:
        from litellm import model_cost
        import litellm
    except ImportError:
        return None

    # 尝试多种 key 格式 / Try multiple key formats
    # LiteLLM 的 key 可能是 "gpt-4o"、"claude-3-5-sonnet" 等（不含 prefix）
    # 也可能是 "glm/glm-5.2" 格式（含 prefix）
    candidates = [model]
    # 去掉可能的 prefix（如 "glm/" → "glm-5.2"）/ Strip possible prefix
    if "/" in model:
        candidates.append(model.split("/", 1)[1])
    # 尝试常见 prefix 组合 / Try common prefix combinations
    for prefix in ["openai/", "anthropic/", "gemini/", "deepseek/", "glm/", "qwen/"]:
        candidates.append(f"{prefix}{model}")

    for candidate in candidates:
        cost_info = model_cost.get(candidate)
        if cost_info:
            input_per_token = cost_info.get("input_cost_per_token", 0.0)
            output_per_token = cost_info.get("output_cost_per_token", 0.0)
            # USD/token → CNY/百万token / USD/token → CNY/million tokens
            return {
                "input": input_per_token * 1_000_000 * USD_TO_CNY,
                "output": output_per_token * 1_000_000 * USD_TO_CNY,
            }

    return None


# ============================================================================
# 模型查找 / Model Lookup
# ============================================================================

def _lookup_price(model: str) -> dict[str, float] | None:
    """查找模型单价：LiteLLM → 本地精确 → 本地前缀 / Lookup: LiteLLM → local exact → local prefix

    中文：按优先级查找模型单价：
         1. LiteLLM 内置定价表（覆盖面广，定期更新）
         2. 本地 PRICING 表精确匹配
         3. 本地 PRICING 表最长前缀匹配（覆盖带日期/变体后缀的模型名）
    English: Looks up model unit price by priority:
             1. LiteLLM built-in pricing (broad coverage, regularly updated)
             2. Local PRICING table exact match
             3. Local PRICING table longest prefix match (covers dated/variant names)

    Args:
        model: 模型名 / Model name

    Returns:
        单价字典 / Price dict
        未命中返回 None / None if not found
    """
    if not model:
        return None

    # 1. LiteLLM 内置定价表 / LiteLLM built-in pricing
    litellm_price = _lookup_litellm_price(model)
    if litellm_price is not None:
        return litellm_price

    # 2. 本地精确匹配 / Local exact match
    price = PRICING.get(model)
    if price is not None:
        return price

    # 3. 本地最长前缀匹配 / Local longest prefix match
    best_key: str | None = None
    best_len = 0
    for key in PRICING:
        if len(key) > best_len and model.startswith(key):
            best_key = key
            best_len = len(key)

    if best_key is not None:
        logger.debug(
            f"模型 '{model}' 未精确命中，使用前缀匹配 '{best_key}' / "
            f"Model '{model}' not exact, using prefix match '{best_key}'"
        )
        return PRICING[best_key]

    return None


# ============================================================================
# 成本计算 / Cost Calculation
# ============================================================================

def calc_cost(model: str, input_tokens: int, output_tokens: int) -> float:
    """计算单次调用的成本（人民币元）/ Calculate cost of a single call (CNY)

    Args:
        model: 模型名（如 "glm-5.2"）/ Model name
        input_tokens: 输入 token 数 / Input token count
        output_tokens: 输出 token 数 / Output token count

    Returns:
        成本（人民币元）/ Cost in CNY

    Examples:
        >>> calc_cost("glm-5.2", 1000, 500)
        0.00125  # (1000*0.5 + 500*1.5) / 1_000_000
        >>> calc_cost("qwen2.5:32b", 10000, 5000)
        0.0  # 本地模型零成本 / local model, zero cost
        >>> calc_cost("gpt-4o-mini-2024-07-18", 1000, 500)
        0.00324  # 前缀命中 gpt-4o-mini / prefix-matched gpt-4o-mini
        >>> calc_cost("unknown-model", 1000, 500)
        0.0025  # 用默认估值 / using default estimate
    """
    price = _lookup_price(model)
    if price is None:
        price = DEFAULT_PRICE
    cost = (input_tokens * price["input"] + output_tokens * price["output"]) / 1_000_000
    return round(cost, 6)


def get_price(model: str) -> dict[str, float]:
    """获取指定模型的单价 / Get unit price for a model

    Args:
        model: 模型名 / Model name

    Returns:
        {"input": float, "output": float} 单价（元/百万token）
        Unit price dict (CNY/million tokens)
    """
    price = _lookup_price(model)
    if price is None:
        price = DEFAULT_PRICE
    return price.copy()


def is_local_model(model: str) -> bool:
    """判断是否为本地模型（零成本）/ Check if a model is local (zero cost)

    本地模型（如 Ollama 运行的）不产生 API 费用。
    Local models (e.g. run by Ollama) have no API cost.

    Args:
        model: 模型名 / Model name

    Returns:
        True 表示本地模型 / True if local model
    """
    price = _lookup_price(model)
    if price is None:
        return False
    return price["input"] == 0.0 and price["output"] == 0.0


def list_models() -> list[str]:
    """列出所有已知模型 / List all known models

    中文：合并本地 PRICING 表和 LiteLLM 定价表中的模型名。
    English: Merges model names from local PRICING table and LiteLLM pricing table.

    Returns:
        模型名列表 / List of model names
    """
    models = set(PRICING.keys())
    # 尝试合并 LiteLLM 定价表 / Try merging LiteLLM pricing table
    try:
        from litellm import model_cost
        models.update(model_cost.keys())
    except ImportError:
        pass
    return sorted(models)
