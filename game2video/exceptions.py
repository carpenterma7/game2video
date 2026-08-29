"""
game2video.exceptions - 异常类层次 / Exception Class Hierarchy

定义 game2video SDK 与 CLI 的统一异常体系，每个异常类对应一个退出码。
Defines the unified exception system for game2video SDK and CLI,
each exception class corresponds to an exit code.

设计要点 / Design notes:
    - 所有异常继承 Game2VideoError，便于顶层统一捕获
      All exceptions inherit Game2VideoError for unified top-level catching
    - 每个异常有 exit_code 属性，CLI 据此退出
      Each exception has exit_code attribute for CLI to exit with
    - 消息支持 i18n 中英文双语 / Messages support i18n bilingual
    - detail 字段携带原始错误信息（英文，调试用）
      detail field carries raw error info (English, for debugging)

异常→退出码映射 / Exception → exit code mapping:
    1  Game2VideoError  通用错误 / generic
    2  ConfigError      配置错误 / config error
    3  LLMError         LLM 调用失败 / LLM call failed
    4  GodotError       Godot 执行失败 / Godot execution failed
    5  TimeoutError     操作超时 / operation timeout
    6  AssetError       资产错误 / asset error
    7  TemplateError    模板错误 / template error
    8  NetworkError     网络错误 / network error
    9  CancelledError   任务取消 / task cancelled
"""

from core_engine.core.i18n import _


# ============================================================================
# 基类 / Base Class
# ============================================================================

class Game2VideoError(Exception):
    """所有 game2video 异常的基类 / Base class for all game2video exceptions

    Attributes:
        exit_code: CLI 退出码 / CLI exit code
        message_key: 错误消息键（中文原文，作为 i18n msgid）/ Message key (Chinese, as i18n msgid)
        detail: 错误详情（英文/原始信息）/ Error detail (English/raw info)
        lang: 语言覆盖，None 用全局检测 / Language override, None = global detect
    """

    exit_code: int = 1
    message_key: str = "未知错误"

    def __init__(self, detail: str = "", lang: str | None = None):
        self.lang = lang
        self.detail = detail
        super().__init__(self.message)

    @property
    def message(self) -> str:
        """翻译后的错误消息 / Translated error message

        根据当前语言返回中文或英文。Returns Chinese or English based on current language.
        """
        return _(self.message_key, lang=self.lang)

    def __str__(self) -> str:
        """字符串表示 / String representation

        格式 / Format: "消息: 详情"（有详情时）/ "message: detail" (if detail present)
        """
        if self.detail:
            return f"{self.message}: {self.detail}"
        return self.message


# ============================================================================
# 配置错误 / Configuration Errors
# ============================================================================

class ConfigError(Game2VideoError):
    """配置错误 / Configuration error

    场景 / Scenarios:
        - config.json 解析失败 / config.json parse failed
        - 必填配置缺失（如 API Key）/ Required config missing (e.g. API key)
        - Provider 不存在 / Provider not found
    """
    exit_code = 2
    message_key = "配置错误"


# ============================================================================
# LLM 错误 / LLM Errors
# ============================================================================

class LLMError(Game2VideoError):
    """LLM 调用失败 / LLM call failed

    场景 / Scenarios:
        - API Key 无效 / Invalid API key
        - 额度不足 / Insufficient quota
        - 模型不存在 / Model not found
        - 请求超时 / Request timeout
        - 响应解析失败 / Response parse failed
    """
    exit_code = 3
    message_key = "LLM调用失败"


# ============================================================================
# Godot 错误 / Godot Errors
# ============================================================================

class GodotError(Game2VideoError):
    """Godot 执行失败 / Godot execution failed

    场景 / Scenarios:
        - Godot 未安装或路径错误 / Godot not installed or wrong path
        - GDScript 编译错误 / GDScript compile error
        - 渲染崩溃 / Render crash
        - 导出失败 / Export failed
    """
    exit_code = 4
    message_key = "Godot执行失败"


# ============================================================================
# 超时错误 / Timeout Errors
# ============================================================================

class TimeoutError(Game2VideoError):
    """操作超时 / Operation timeout

    场景 / Scenarios:
        - Godot 渲染超过 timeout_seconds / Godot render exceeds timeout_seconds
        - LLM 调用超时 / LLM call timeout
        - 项目生成整体超时 / Overall project generation timeout

    Note:
        覆盖内置 TimeoutError（在 game2video 命名空间内）
        Shadows built-in TimeoutError (within game2video namespace)
    """
    exit_code = 5
    message_key = "操作超时"


# ============================================================================
# 资产错误 / Asset Errors
# ============================================================================

class AssetError(Game2VideoError):
    """资产错误 / Asset error

    场景 / Scenarios:
        - 资产未找到 / Asset not found
        - 资产格式不支持 / Asset format unsupported
        - 资产加载失败 / Asset load failed
    """
    exit_code = 6
    message_key = "资产错误"


# ============================================================================
# 模板错误 / Template Errors
# ============================================================================

class TemplateError(Game2VideoError):
    """模板错误 / Template error

    场景 / Scenarios:
        - 模板 ID 不存在 / Template ID not found
        - 模板结构不合法 / Template structure invalid
        - 模板填充点缺失 / Template fill point missing
    """
    exit_code = 7
    message_key = "模板错误"


# ============================================================================
# 网络错误 / Network Errors
# ============================================================================

class NetworkError(Game2VideoError):
    """网络连接失败 / Network connection failed

    场景 / Scenarios:
        - 无法连接 LLM API / Cannot connect to LLM API
        - 无法连接远程 game2video 服务 / Cannot connect to remote game2video service
        - 下载资产失败 / Asset download failed
    """
    exit_code = 8
    message_key = "网络连接失败"


# ============================================================================
# 取消错误 / Cancellation Errors
# ============================================================================

class CancelledError(Game2VideoError):
    """任务被取消 / Task cancelled

    场景 / Scenarios:
        - 用户主动取消 / User cancelled manually
        - 超时后强制取消 / Force cancelled after timeout
    """
    exit_code = 9
    message_key = "任务已取消"


# ============================================================================
# 便捷函数 / Convenience Functions
# ============================================================================

def from_exception(e: Exception, lang: str | None = None) -> Game2VideoError:
    """将任意异常转换为 Game2VideoError / Convert any exception to Game2VideoError

    用于在 SDK 边界统一异常类型。Used to unify exception types at SDK boundary.

    Args:
        e: 原始异常 / Original exception
        lang: 语言 / Language

    Returns:
        对应的 Game2VideoError 子类实例 / Corresponding Game2VideoError subclass instance
    """
    # 已是 Game2VideoError，直接返回 / Already Game2VideoError, return directly
    if isinstance(e, Game2VideoError):
        if lang and not e.lang:
            e.lang = lang
        return e

    # 根据异常类型映射 / Map by exception type
    detail = str(e) or type(e).__name__

    # 网络相关 / Network related
    if type(e).__name__ in ("ConnectionError", "OSError", "APIConnectionError"):
        return NetworkError(detail=detail, lang=lang)

    # 超时相关 / Timeout related
    if type(e).__name__ in ("TimeoutError", "asyncio.TimeoutError"):
        return TimeoutError(detail=detail, lang=lang)

    # 默认为通用错误 / Default to generic error
    return Game2VideoError(detail=detail, lang=lang)
