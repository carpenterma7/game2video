"""
core_engine.core.i18n - 国际化模块 / Internationalization (i18n) Module

提供中英文双语支持，覆盖 CLI 输出、API 错误消息、日志等。
Provides Chinese-English bilingual support for CLI output, API errors, logs, etc.

语言优先级（高→低）/ Language priority (high→low):
    1. 显式指定的 lang 参数 / Explicitly specified lang parameter
    2. 环境变量 G2V_LANG / Environment variable G2V_LANG
    3. 配置文件 i18n.language / Config file i18n.language
    4. 系统 locale / System locale
    5. 默认中文 / Default Chinese (zh-CN)

用法 / Usage:
    from core_engine.core.i18n import _, detect_lang

    # 翻译 / Translate
    print(_("开始生成..."))  # zh: "开始生成..." / en: "Starting generation..."

    # 检测语言 / Detect language
    lang = detect_lang()  # → "zh-CN" or "en-US"
"""

import gettext
import locale as sys_locale
import logging
import os
from pathlib import Path
from typing import Literal

from .paths import get_locales_dir

logger = logging.getLogger(__name__)

# ============================================================================
# 常量 / Constants
# ============================================================================

# 支持的语言 / Supported languages
SUPPORTED_LANGS = ["zh-CN", "en-US"]

# 语言类型 / Language type
Lang = Literal["zh-CN", "en-US"]

# 默认语言 / Default language
DEFAULT_LANG = "zh-CN"


# ============================================================================
# 语言检测 / Language Detection
# ============================================================================

def detect_lang() -> str:
    """检测应使用的语言 / Detect which language to use

    按优先级检测 / Checks by priority:
        1. G2V_LANG 环境变量 / G2V_LANG env var
        2. config.json i18n.language / config file
        3. 系统 locale / System locale
        4. 默认中文 / Default Chinese

    Returns:
        规范化的语言代码 / Normalized language code ("zh-CN" or "en-US")
    """
    # 1. 环境变量 / Environment variable
    lang = os.environ.get("G2V_LANG")
    if lang:
        return normalize_lang(lang)

    # 2. 配置文件 / Config file
    try:
        from .config import get_config
        config = get_config()
        if config.i18n.language:
            return normalize_lang(config.i18n.language)
    except Exception as e:
        # 配置加载失败时记录警告并回退 / Log warning and fallback on config error
        logger.warning(
            f"读取配置文件语言失败，回退 / Config language read failed, fallback: {e}"
        )

    # 3. 系统 locale / System locale
    try:
        sys_lang = sys_locale.getlocale()[0] or ""
        if sys_lang:
            return normalize_lang(sys_lang)
    except Exception as e:
        # 系统 locale 检测失败时记录警告 / Log warning on system locale detection failure
        logger.warning(
            f"检测系统 locale 失败，回退 / System locale detection failed, fallback: {e}"
        )

    # 4. 默认中文 / Default Chinese
    return DEFAULT_LANG


def normalize_lang(lang: str) -> str:
    """规范化语言代码 / Normalize language code

    将各种格式统一为 "zh-CN" 或 "en-US" / Unify various formats to "zh-CN" or "en-US"

    Examples:
        "zh_CN" → "zh-CN"
        "zh" → "zh-CN"
        "en_US" → "en-US"
        "en" → "en-US"
        "ja" → "zh-CN" (不支持的语言回退到中文 / Unsupported lang falls back to Chinese)
    """
    lang = lang.replace("_", "-").lower()

    if lang.startswith("zh"):
        return "zh-CN"
    if lang.startswith("en"):
        return "en-US"

    # 不支持的语言回退到中文 / Unsupported language falls back to Chinese
    return DEFAULT_LANG


# ============================================================================
# 翻译器管理 / Translator Management
# ============================================================================

# 翻译器缓存 / Translator cache
_translations: dict[str, gettext.NullTranslations] = {}


def get_translator(lang: str | None = None) -> gettext.NullTranslations:
    """获取翻译器 / Get translator for given language

    Args:
        lang: 语言代码，None 则自动检测 / Language code, None for auto-detect

    Returns:
        GNUTranslations 实例（已翻译）或 NullTranslations（回退到原文）
        GNUTranslations instance (translated) or NullTranslations (fallback to source)
    """
    lang = lang or detect_lang()
    lang_underscore = lang.replace("-", "_")  # gettext 用下划线格式 / gettext uses underscore format

    # 缓存命中 / Cache hit
    if lang in _translations:
        return _translations[lang]

    # 加载翻译文件 / Load translation file
    localedir = get_locales_dir()
    try:
        translator = gettext.translation(
            "cli",               # 翻译域名 / Translation domain
            localedir=str(localedir),
            languages=[lang_underscore],
        )
    except FileNotFoundError:
        # 翻译文件不存在，回退到原文（即中文msgid直接显示）
        # Translation file not found, fallback to source text (Chinese msgid)
        translator = gettext.NullTranslations()

    _translations[lang] = translator
    return translator


# ============================================================================
# 翻译函数 / Translation Functions
# ============================================================================

def _(text: str, lang: str | None = None) -> str:
    """翻译快捷函数 / Translate shortcut

    中文作为源语言（msgid），英文作为翻译（msgstr）。
    Chinese is the source language (msgid), English is the translation (msgstr).

    Args:
        text: 要翻译的文本（中文原文）/ Text to translate (Chinese source)
        lang: 目标语言，None 则自动检测 / Target language, None for auto-detect

    Returns:
        翻译后的文本 / Translated text

    Examples:
        >>> _("开始生成...")                    # 中文环境 → "开始生成..."
        >>> _("开始生成...", lang="en-US")      # 英文环境 → "Starting generation..."
        >>> _("未翻译的文本")                   # 无翻译 → "未翻译的文本" (回退到原文)
    """
    translator = get_translator(lang)
    return translator.gettext(text)


def ngettext(singular: str, plural: str, n: int, lang: str | None = None) -> str:
    """复数翻译函数 / Plural translation

    Args:
        singular: 单数形式（中文原文）/ Singular form (Chinese source)
        plural: 复数形式 / Plural form
        n: 数量 / Count
        lang: 目标语言 / Target language

    Returns:
        翻译后的文本 / Translated text

    Examples:
        >>> ngettext("1个项目", "{}个项目", 1)    # → "1个项目" / "1 project"
        >>> ngettext("1个项目", "{}个项目", 5)    # → "5个项目" / "5 projects"
    """
    translator = get_translator(lang)
    return translator.ngettext(singular, plural, n)


# ============================================================================
# 工具函数 / Utility Functions
# ============================================================================

def set_lang(lang: str) -> None:
    """设置全局语言 / Set global language

    通过设置环境变量影响后续所有翻译 / Sets env var affecting all subsequent translations

    Args:
        lang: 语言代码 ("zh-CN" 或 "en-US") / Language code
    """
    normalized = normalize_lang(lang)
    os.environ["G2V_LANG"] = normalized
    # 清除翻译器缓存，强制重新加载 / Clear translator cache to force reload
    _translations.clear()


def is_chinese(lang: str | None = None) -> bool:
    """判断当前语言是否为中文 / Check if current language is Chinese"""
    lang = lang or detect_lang()
    return lang.startswith("zh")


def is_english(lang: str | None = None) -> bool:
    """判断当前语言是否为英文 / Check if current language is English"""
    lang = lang or detect_lang()
    return lang.startswith("en")


def clear_cache() -> None:
    """清除翻译器缓存 / Clear translator cache

    在切换语言或更新翻译文件后调用 / Call after switching language or updating translation files
    """
    _translations.clear()
