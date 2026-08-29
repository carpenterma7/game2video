"""
core_engine.api.middleware - API 中间件 / API Middleware

中文：提供 i18n 中间件（解析 Accept-Language）与统一错误响应构造。
English: Provides i18n middleware (parses Accept-Language) and unified error response builder.
"""

from typing import Any


# ============================================================================
# I18n 中间件 / I18n Middleware
# ============================================================================

try:
    from starlette.middleware.base import BaseHTTPMiddleware
    from starlette.requests import Request
    from starlette.responses import Response

    class I18nMiddleware(BaseHTTPMiddleware):
        """根据 Accept-Language 头设置请求语言 / Set request language from header

        中文：解析 Accept-Language 头，将语言存入 request.state.lang，
             供错误响应与业务逻辑使用。
        English: Parses Accept-Language header, stores language in request.state.lang
                 for error responses and business logic.
        """

        async def dispatch(self, request: Request, call_next) -> Response:
            lang = request.headers.get("Accept-Language", "zh-CN")
            # 简化解析：取第一个语言标签 / Simplified: take first language tag
            request.state.lang = "zh-CN" if lang.startswith("zh") else "en-US"
            response = await call_next(request)
            response.headers["Content-Language"] = request.state.lang
            return response

except ImportError:
    I18nMiddleware = None  # type: ignore[assignment,misc]


# ============================================================================
# 错误响应 / Error Response
# ============================================================================

# HTTP 状态码 → error.code 映射 / HTTP status → error.code mapping
ERROR_CODES: dict[int, str] = {
    400: "INVALID_REQUEST",
    404: "NOT_FOUND",
    409: "CONFLICT",
    422: "VALIDATION_ERROR",
    500: "INTERNAL_ERROR",
    502: "LLM_ERROR",
    504: "TIMEOUT",
}


def error_response(
    code: str,
    message: str,
    detail: Any | None = None,
    suggestion: str | None = None,
) -> dict[str, Any]:
    """构造国际化错误响应 / Build i18n error response

    中文：统一错误 JSON 结构，含 code/message/detail/suggestion。
    English: Unified error JSON structure with code/message/detail/suggestion.

    Args:
        code: 错误代码（如 LLM_ERROR）/ Error code
        message: 错误消息（已翻译）/ Translated error message
        detail: 错误详情 / Error detail
        suggestion: 修复建议 / Fix suggestion

    Returns:
        {"error": {code, message, detail, suggestion}}
    """
    err: dict[str, Any] = {"code": code, "message": message}
    if detail is not None:
        err["detail"] = detail
    if suggestion is not None:
        err["suggestion"] = suggestion
    return {"error": err}


def get_lang(request: Any) -> str:
    """从请求获取语言（中间件设置的）/ Get language from request

    Args:
        request: Starlette Request 对象 / Request object

    Returns:
        语言代码（zh-CN / en-US）/ Language code
    """
    return getattr(getattr(request, "state", None), "lang", "zh-CN") or "zh-CN"
