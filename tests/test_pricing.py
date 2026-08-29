"""
test_pricing - LLM 单价表与成本计算测试 / Pricing table & cost calculation tests

测试覆盖 / Test coverage:
    - calc_cost 各模型成本计算正确性 / cost calculation correctness
    - 未知模型用默认估值 / unknown model uses default estimate
    - 本地模型零成本 / local model zero cost
    - get_price / is_local_model / list_models
"""

from core_engine.services.llm.pricing import (
    calc_cost, get_price, is_local_model, list_models, PRICING, DEFAULT_PRICE,
)


# ============================================================================
# calc_cost 测试 / calc_cost tests
# ============================================================================

class TestCalcCost:
    """成本计算测试 / Cost calculation tests"""

    def test_glm_cost(self):
        """GLM-5.2 成本计算 / GLM-5.2 cost calculation"""
        # 输入 1000 token, 输出 500 token
        # (1000 * 0.5 + 500 * 1.5) / 1_000_000 = 0.00125
        cost = calc_cost("glm-5.2", 1000, 500)
        assert cost == 0.00125

    def test_deepseek_cost(self):
        """DeepSeek 成本计算 / DeepSeek cost calculation"""
        # (1000 * 1.0 + 500 * 2.0) / 1_000_000 = 0.002
        cost = calc_cost("deepseek-chat", 1000, 500)
        assert cost == 0.002

    def test_claude_cost(self):
        """Claude 成本计算（美元换算）/ Claude cost (USD converted)"""
        # 统一汇率 USD_TO_CNY=7.2：(1000 * 3.0*7.2 + 500 * 15.0*7.2) / 1_000_000 = 0.0756
        # Unified rate USD_TO_CNY=7.2: (1000*21.6 + 500*108.0) / 1_000_000 = 0.0756
        cost = calc_cost("claude-sonnet-4-5", 1000, 500)
        assert cost == 0.0756

    def test_local_model_zero_cost(self):
        """本地模型零成本 / Local model zero cost"""
        cost = calc_cost("qwen2.5:32b", 10000, 5000)
        assert cost == 0.0

    def test_unknown_model_uses_default(self):
        """未知模型用默认估值 / Unknown model uses default estimate"""
        cost = calc_cost("unknown-model-xyz", 1000, 500)
        expected = (1000 * DEFAULT_PRICE["input"] + 500 * DEFAULT_PRICE["output"]) / 1_000_000
        assert cost == round(expected, 6)

    def test_zero_tokens(self):
        """零 token 零成本 / Zero tokens = zero cost"""
        cost = calc_cost("glm-5.2", 0, 0)
        assert cost == 0.0

    def test_large_usage(self):
        """大量 token 成本计算 / Large token usage"""
        # 1M input + 1M output = 0.5 + 1.5 = 2.0 CNY
        cost = calc_cost("glm-5.2", 1_000_000, 1_000_000)
        assert cost == 2.0


# ============================================================================
# get_price 测试 / get_price tests
# ============================================================================

class TestGetPrice:
    """单价查询测试 / Price query tests"""

    def test_known_model(self):
        """已知模型单价 / Known model price"""
        price = get_price("glm-5.2")
        assert price["input"] == 0.5
        assert price["output"] == 1.5

    def test_unknown_model(self):
        """未知模型返回默认价 / Unknown model returns default"""
        price = get_price("nonexistent-model")
        assert price == DEFAULT_PRICE

    def test_price_is_copy(self):
        """返回的是副本，修改不影响原表 / Returns a copy"""
        price = get_price("glm-5.2")
        price["input"] = 999
        assert PRICING["glm-5.2"]["input"] == 0.5  # 原表未变 / original unchanged


# ============================================================================
# is_local_model 测试 / is_local_model tests
# ============================================================================

class TestIsLocalModel:
    """本地模型判断测试 / Local model detection tests"""

    def test_ollama_model_is_local(self):
        """Ollama 模型是本地模型 / Ollama model is local"""
        assert is_local_model("qwen2.5:32b") is True
        assert is_local_model("llama3.1:70b") is True

    def test_api_model_not_local(self):
        """API 模型不是本地模型 / API model is not local"""
        assert is_local_model("glm-5.2") is False
        assert is_local_model("claude-sonnet-4-5") is False

    def test_unknown_model_not_local(self):
        """未知模型不是本地模型 / Unknown model is not local"""
        assert is_local_model("unknown-model") is False


# ============================================================================
# list_models 测试 / list_models tests
# ============================================================================

class TestListModels:
    """模型列表测试 / Model list tests"""

    def test_list_contains_known_models(self):
        """列表包含已知模型 / List contains known models"""
        models = list_models()
        assert "glm-5.2" in models
        assert "deepseek-chat" in models
        assert "claude-sonnet-4-5" in models
        assert "qwen2.5:32b" in models

    def test_list_is_not_empty(self):
        """列表非空 / List is not empty"""
        assert len(list_models()) > 0
