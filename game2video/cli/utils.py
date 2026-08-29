"""
game2video.cli.utils - CLI 共享工具 / CLI Shared Utilities

提供命令行输出格式化、错误处理、客户端创建等共享功能。
Provides CLI output formatting, error handling, client creation utilities.

设计要点 / Design notes:
    - 输出支持 text / json 两种格式 / Output supports text & json formats
    - text 模式人类可读（用 rich 美化）/ text mode human-readable (rich美化)
    - json 模式程序可解析（stdout 纯 JSON）/ json mode machine-parseable (pure JSON)
    - 错误统一走 Game2VideoError 体系 / Errors unified via Game2VideoError
"""

import json
import os
import sys
from typing import Any

import typer
from rich.console import Console
from rich.table import Table

from ..exceptions import Game2VideoError
from ..client import BaseClient, Client

# 全局 Console 实例（stdout，支持 --no-color）/ Global Console (stdout, supports --no-color)
console: Console = Console()
# stderr Console（错误输出）/ stderr Console (for error output)
_stderr_console: Console = Console(stderr=True)


# ============================================================================
# 输出格式枚举 / Output Format
# ============================================================================

# 输出格式 / Output format
FORMAT_TEXT = "text"
FORMAT_JSON = "json"


# ============================================================================
# 上下文管理 / Context Management
# ============================================================================

class CliContext:
    """CLI 全局上下文 / CLI global context

    存储全局选项的值，供各命令访问。
    Stores global option values for command access.
    """

    def __init__(self):
        self.config_path: str | None = None
        self.remote_url: str | None = None
        self.api_key: str | None = None
        self.verbose: int = 0        # 0=normal, 1=-v, 2=-vv
        self.quiet: bool = False
        self.no_color: bool = False
        self.format: str = FORMAT_TEXT
        self.lang: str | None = None


# 全局上下文单例 / Global context singleton
_ctx = CliContext()


def get_context() -> CliContext:
    """获取 CLI 全局上下文 / Get CLI global context"""
    return _ctx


def init_context(
    config_path: str | None = None,
    remote_url: str | None = None,
    api_key: str | None = None,
    verbose: int = 0,
    quiet: bool = False,
    no_color: bool = False,
    format: str = FORMAT_TEXT,
    lang: str | None = None,
) -> None:
    """初始化 CLI 全局上下文 / Initialize CLI global context

    在 main.py 的全局回调中调用。Called in main.py global callback.
    """
    # 环境变量覆盖 / Environment variable overrides
    _ctx.config_path = config_path or os.environ.get("G2V_CONFIG")
    _ctx.remote_url = remote_url or os.environ.get("G2V_REMOTE")
    _ctx.api_key = api_key or os.environ.get("G2V_API_KEY")
    _ctx.verbose = verbose
    _ctx.quiet = quiet
    _ctx.no_color = no_color or bool(os.environ.get("G2V_NO_COLOR"))
    _ctx.format = format or os.environ.get("G2V_FORMAT", FORMAT_TEXT)
    _ctx.lang = lang or os.environ.get("G2V_LANG")

    # 设置语言 / Set language
    if _ctx.lang:
        os.environ["G2V_LANG"] = _ctx.lang

    # 重新配置 Console / Reconfigure Console
    global console, _stderr_console
    console = Console(no_color=_ctx.no_color, quiet=quiet)
    _stderr_console = Console(stderr=True, no_color=_ctx.no_color)


# ============================================================================
# 客户端创建 / Client Creation
# ============================================================================

def create_client() -> BaseClient:
    """根据全局上下文创建客户端 / Create client based on global context

    根据 --remote 选项决定 embedded 或 remote 模式。
    Decides embedded or remote mode based on --remote option.

    Returns:
        BaseClient 实例 / BaseClient instance
    """
    return Client.auto(
        remote_url=_ctx.remote_url,
        config_path=_ctx.config_path,
        api_key=_ctx.api_key,
    )


# ============================================================================
# 输出函数 / Output Functions
# ============================================================================

def echo(data: Any, message: str | None = None) -> None:
    """统一输出函数 / Unified output function

    根据当前格式（text/json）输出到 stdout。
    Outputs to stdout based on current format (text/json).

    Args:
        data: 要输出的数据（text 模式用 message，json 模式序列化 data）
              Data to output (message in text mode, serialized data in json mode)
        message: text 模式的消息（可包含 rich 标记）/ Message for text mode
    """
    if _ctx.format == FORMAT_JSON:
        # JSON 模式：纯 JSON 到 stdout / JSON mode: pure JSON to stdout
        if hasattr(data, "model_dump"):
            output = data.model_dump()
        elif isinstance(data, (list, tuple)) and data and hasattr(data[0], "model_dump"):
            output = [item.model_dump() for item in data]
        else:
            output = data
        typer.echo(json.dumps(output, ensure_ascii=False, default=str))
    else:
        # text 模式：人类可读 / text mode: human-readable
        if message:
            console.print(message)
        elif data is not None:
            console.print(data)


def echo_error(message: str, detail: str | None = None) -> None:
    """输出错误消息到 stderr / Output error message to stderr

    Args:
        message: 错误消息 / Error message
        detail: 错误详情 / Error detail
    """
    if _ctx.format == FORMAT_JSON:
        error_obj = {"error": {"message": message}}
        if detail:
            error_obj["error"]["detail"] = detail
        typer.echo(json.dumps(error_obj, ensure_ascii=False), err=True)
    else:
        _stderr_console.print(f"[red]✗ {message}[/red]")
        if detail:
            _stderr_console.print(f"  [dim]详情 / Detail: {detail}[/dim]")


def echo_success(message: str) -> None:
    """输出成功消息 / Output success message"""
    if _ctx.format == FORMAT_JSON:
        # JSON 模式成功消息由具体命令的 echo() 处理 / Handled by command's echo()
        return
    console.print(f"[green]✓ {message}[/green]")


def echo_info(message: str) -> None:
    """输出信息消息 / Output info message"""
    if not _ctx.quiet and _ctx.format == FORMAT_TEXT:
        console.print(message)


def echo_progress(stage: str, progress: float, message: str) -> None:
    """输出进度信息到 stderr / Output progress to stderr

    流式生成时用，不污染 stdout 的 JSON 输出。
    Used during streaming, doesn't pollute stdout JSON output.
    """
    if _ctx.format == FORMAT_JSON:
        # JSON 模式进度到 stderr / JSON mode progress to stderr
        typer.echo(json.dumps({
            "stage": stage, "progress": progress, "message": message
        }, ensure_ascii=False), err=True)
    else:
        bar_len = 20
        filled = int(bar_len * progress)
        bar = "█" * filled + "░" * (bar_len - filled)
        _stderr_console.print(
            f"[cyan][{bar}][/cyan] {progress*100:.0f}% [{stage}] {message}"
        )


# ============================================================================
# 表格输出 / Table Output
# ============================================================================

def print_table(title: str, columns: list[str], rows: list[list[Any]]) -> None:
    """打印表格 / Print table

    Args:
        title: 表格标题 / Table title
        columns: 列名列表 / Column names
        rows: 行数据列表 / Row data list
    """
    if _ctx.format == FORMAT_JSON:
        # JSON 模式：输出对象数组 / JSON mode: output array of objects
        output = [dict(zip(columns, row)) for row in rows]
        typer.echo(json.dumps(output, ensure_ascii=False, default=str))
        return

    table = Table(title=title, show_lines=False)
    for col in columns:
        table.add_column(col)
    for row in rows:
        table.add_row(*[str(c) for c in row])
    console.print(table)


# ============================================================================
# 错误处理 / Error Handling
# ============================================================================

def handle_error(e: Exception) -> None:
    """统一错误处理 / Unified error handling

    捕获异常，输出错误消息，以对应退出码退出。
    Catches exception, outputs error message, exits with corresponding exit code.

    Args:
        e: 捕获的异常 / Caught exception
    """
    from ..exceptions import from_exception

    # 转换为 Game2VideoError / Convert to Game2VideoError
    if not isinstance(e, Game2VideoError):
        e = from_exception(e, lang=_ctx.lang)

    # 输出错误 / Output error
    echo_error(e.message, e.detail)

    # 退出 / Exit
    raise typer.Exit(code=e.exit_code)


# ============================================================================
# 确认提示 / Confirmation Prompt
# ============================================================================

def confirm(message: str, default: bool = False) -> bool:
    """确认提示 / Confirmation prompt

    Args:
        message: 提示消息 / Prompt message
        default: 默认值 / Default value

    Returns:
        用户是否确认 / Whether user confirmed
    """
    if _ctx.format == FORMAT_JSON:
        # JSON 模式不交互，直接用默认值 / JSON mode no interaction, use default
        return default
    return typer.confirm(message, default=default)
