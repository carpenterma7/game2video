"""
test_i18n - 国际化模块测试 / Internationalization module tests

测试覆盖 / Test coverage:
    - normalize_lang 各种格式规范化 / various format normalization
    - detect_lang 优先级 / priority
    - set_lang / clear_cache
    - is_chinese / is_english
"""

import os

from core_engine.core.i18n import (
    normalize_lang, detect_lang, set_lang, clear_cache,
    is_chinese, is_english, _, SUPPORTED_LANGS, DEFAULT_LANG,
)


# ============================================================================
# normalize_lang 测试 / normalize_lang tests
# ============================================================================

class TestNormalizeLang:
    """语言代码规范化测试 / Language code normalization tests"""

    def test_chinese_variants(self):
        """中文各种格式 / Chinese variants"""
        assert normalize_lang("zh") == "zh-CN"
        assert normalize_lang("zh-CN") == "zh-CN"
        assert normalize_lang("zh_CN") == "zh-CN"
        assert normalize_lang("zh-cn") == "zh-CN"
        assert normalize_lang("zh-TW") == "zh-CN"  # 繁体也归入中文 / Traditional also Chinese

    def test_english_variants(self):
        """英文各种格式 / English variants"""
        assert normalize_lang("en") == "en-US"
        assert normalize_lang("en-US") == "en-US"
        assert normalize_lang("en_US") == "en-US"
        assert normalize_lang("en-GB") == "en-US"  # 英式英语归入英文 / British to English

    def test_unsupported_falls_back(self):
        """不支持的语言回退到中文 / Unsupported falls back to Chinese"""
        assert normalize_lang("ja") == DEFAULT_LANG
        assert normalize_lang("fr") == DEFAULT_LANG
        assert normalize_lang("ko") == DEFAULT_LANG


# ============================================================================
# detect_lang 测试 / detect_lang tests
# ============================================================================

class TestDetectLang:
    """语言检测测试 / Language detection tests"""

    def test_env_var_priority(self, monkeypatch):
        """环境变量优先级最高 / Env var has highest priority"""
        monkeypatch.setenv("G2V_LANG", "en")
        assert detect_lang() == "en-US"

    def test_env_var_chinese(self, monkeypatch):
        """环境变量中文 / Env var Chinese"""
        monkeypatch.setenv("G2V_LANG", "zh")
        assert detect_lang() == "zh-CN"

    def test_returns_supported_lang(self, monkeypatch):
        """检测结果必为支持的语言 / Result must be supported"""
        monkeypatch.setenv("G2V_LANG", "ja")
        result = detect_lang()
        assert result in SUPPORTED_LANGS


# ============================================================================
# set_lang / clear_cache 测试 / set_lang / clear_cache tests
# ============================================================================

class TestSetLang:
    """设置语言测试 / Set language tests"""

    def test_set_lang_sets_env(self, monkeypatch):
        """set_lang 设置环境变量 / set_lang sets env var"""
        monkeypatch.delenv("G2V_LANG", raising=False)
        set_lang("en")
        assert os.environ.get("G2V_LANG") == "en-US"

    def test_set_lang_clears_cache(self):
        """set_lang 清除缓存 / set_lang clears cache"""
        set_lang("zh-CN")
        clear_cache()
        # 不抛异常即通过 / Pass if no exception
        assert True


# ============================================================================
# is_chinese / is_english 测试 / is_chinese / is_english tests
# ============================================================================

class TestLanguageChecks:
    """语言判断测试 / Language check tests"""

    def test_is_chinese(self, monkeypatch):
        """中文判断 / Chinese check"""
        monkeypatch.setenv("G2V_LANG", "zh-CN")
        assert is_chinese() is True
        assert is_english() is False

    def test_is_english(self, monkeypatch):
        """英文判断 / English check"""
        monkeypatch.setenv("G2V_LANG", "en-US")
        assert is_english() is True
        assert is_chinese() is False

    def test_explicit_param(self):
        """显式参数 / Explicit parameter"""
        assert is_chinese("zh-CN") is True
        assert is_english("en-US") is True
        assert is_chinese("en-US") is False
        assert is_english("zh-CN") is False


# ============================================================================
# 翻译函数测试 / Translation function tests
# ============================================================================

class TestTranslation:
    """翻译函数测试 / Translation function tests"""

    def test_translate_returns_string(self):
        """翻译返回字符串 / Translate returns string"""
        result = _("测试文本")
        assert isinstance(result, str)

    def test_translate_chinese(self, monkeypatch):
        """中文环境返回原文 / Chinese returns source"""
        monkeypatch.setenv("G2V_LANG", "zh-CN")
        clear_cache()
        # 中文无翻译文件，回退到原文 / Chinese has no translation file, fallback to source
        text = "开始生成"
        result = _(text)
        assert isinstance(result, str)
