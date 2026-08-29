"""
game2video.cli.config - config 命令 / config commands

配置管理：初始化、读取、设置、列出、显示路径。
Configuration management: init, get, set, list, path.

用法 / Usage:
    g2v config init
    g2v config set llm.providers.glm.api_key "your-key"
    g2v config get llm.provider
    g2v config list
    g2v config path
"""

import typer
from rich.prompt import Prompt

from .utils import echo, echo_success, echo_info, confirm, echo_error
from core_engine.core.config import (
    get_config, save_config, AppConfig,
)
from core_engine.core.paths import get_config_path


# ============================================================================
# config init —— 交互式初始化 / Interactive init
# ============================================================================

def config_init(
    force: bool = typer.Option(
        False, "--force", "-f",
        help="覆盖已存在的配置（无确认）/ Overwrite existing config without confirmation",
    ),
):
    """交互式初始化配置 / Interactive config initialization

    引导用户填写 GLM API Key、Godot 路径等关键配置。
    Guides user to fill GLM API Key, Godot path, etc.

    若配置文件已存在，默认会交互式确认是否覆盖；使用 --force 可跳过确认直接覆盖。
    If the config file already exists, an interactive confirmation is prompted by
    default; use --force to skip confirmation and overwrite directly.
    """
    # 检查配置文件是否已存在 / Check if config file already exists
    config_path = get_config_path()
    if config_path.exists() and not force:
        # 交互式确认是否覆盖 / Interactive confirmation for overwrite
        if not confirm(
            f"配置文件已存在 / Config file already exists: {config_path}\n"
            f"是否覆盖？/ Overwrite?",
            default=False,
        ):
            echo_info("[yellow]已取消，未修改配置 / Cancelled, config unchanged[/yellow]")
            raise typer.Exit(code=0)

    echo_info("[cyan]初始化 game2video 配置 / Initializing game2video config[/cyan]")

    config = AppConfig()

    # 1. LLM Provider 配置 / LLM Provider config
    echo_info("\n[1/3] LLM 配置 / LLM Configuration")
    glm_key = Prompt.ask(
        "GLM API Key（智谱，回车跳过）/ GLM API Key (Zhipu, Enter to skip)",
        default="",
    )
    if glm_key:
        config.llm.providers["glm"].api_key = glm_key
        echo_success("GLM API Key 已设置 / GLM API Key set")

    # 2. Godot 路径 / Godot path
    echo_info("\n[2/3] Godot 路径 / Godot Path")
    godot_path = Prompt.ask(
        "Godot 可执行文件路径（回车自动检测）/ Godot executable path (Enter to auto-detect)",
        default="",
    )
    if godot_path:
        config.paths.godot_bin = godot_path

    # 3. 语言 / Language
    echo_info("\n[3/3] 语言 / Language")
    lang = Prompt.ask(
        "输出语言 / Output language",
        choices=["zh", "en", "auto"],
        default="auto",
    )
    if lang != "auto":
        config.i18n.language = "zh-CN" if lang == "zh" else "en-US"

    # 保存 / Save
    path = save_config(config)
    echo_success(f"配置已保存 / Config saved: {path}")


# ============================================================================
# config set —— 设置单项 / Set single value
# ============================================================================

def config_set(
    key: str = typer.Argument(..., help="配置键（如 llm.providers.glm.api_key）/ Config key"),
    value: str = typer.Argument(..., help="配置值 / Config value"),
):
    """设置单项配置 / Set a single config value

    支持点号分隔的键路径。Supports dot-separated key paths.

    示例 / Examples:
        g2v config set llm.provider glm
        g2v config set llm.providers.glm.api_key "your-key"
        g2v config set paths.godot_bin /usr/local/bin/godot
        g2v config set render.default_resolution 1080p
    """
    config = get_config()

    # 按点号分割键路径 / Split key path by dots
    parts = key.split(".")
    obj = config

    # 遍历到倒数第二层 / Traverse to second-to-last level
    for part in parts[:-1]:
        if hasattr(obj, part):
            obj = getattr(obj, part)
        elif isinstance(obj, dict) and part in obj:
            obj = obj[part]
        else:
            echo_error_key(f"配置键不存在 / Config key not found: {key}")
            raise typer.Exit(code=1)

    # 设置最后一层 / Set last level
    last_key = parts[-1]
    # 尝试类型转换 / Try type conversion
    converted_value = _convert_value(value)
    if hasattr(obj, last_key):
        setattr(obj, last_key, converted_value)
    elif isinstance(obj, dict):
        obj[last_key] = converted_value
    else:
        echo_error_key(f"配置键不存在 / Config key not found: {key}")
        raise typer.Exit(code=1)

    save_config(config)
    echo_success(f"已设置 / Set: {key} = {value}")


# ============================================================================
# config get —— 读取单项 / Get single value
# ============================================================================

def config_get(
    key: str = typer.Argument(..., help="配置键 / Config key"),
):
    """读取单项配置 / Get a single config value

    示例 / Examples:
        g2v config get llm.provider
        g2v config get paths.godot_bin
    """
    config = get_config()
    value = _get_nested(config, key)
    if value is None:
        echo_error_key(f"配置键不存在 / Config key not found: {key}")
        raise typer.Exit(code=1)

    echo({"key": key, "value": value},
         message=f"{key} = [cyan]{_mask_secret(key, value)}[/cyan]")


# ============================================================================
# config list —— 列出全部 / List all
# ============================================================================

def config_list():
    """列出全部配置（脱敏显示 API Key）/ List all config (API keys masked)"""
    config = get_config()
    data = config.model_dump()

    # 脱敏 API Key / Mask API keys
    _mask_secrets(data)

    echo(data, message=_format_config_display(data))


# ============================================================================
# config path —— 显示配置文件路径 / Show config file path
# ============================================================================

def config_path():
    """显示配置文件路径 / Show config file path"""
    path = get_config_path()
    echo({"config_path": str(path)},
         message=f"[cyan]配置文件 / Config file: {path}[/cyan]")


# ============================================================================
# 内部辅助函数 / Internal Helpers
# ============================================================================

def echo_error_key(message: str) -> None:
    """输出配置错误 / Output config error"""
    from .utils import echo_error
    echo_error(message)


def _get_nested(obj: object, key: str):
    """按点号键路径获取嵌套值 / Get nested value by dot key path"""
    parts = key.split(".")
    for part in parts:
        if hasattr(obj, part):
            obj = getattr(obj, part)
        elif isinstance(obj, dict) and part in obj:
            obj = obj[part]
        else:
            return None
    return obj


def _convert_value(value: str):
    """尝试将字符串值转换为合适的类型 / Try converting string to appropriate type"""
    # 布尔值 / Boolean
    if value.lower() in ("true", "yes", "1"):
        return True
    if value.lower() in ("false", "no", "0"):
        return False
    # 数字 / Number
    try:
        return int(value)
    except ValueError:
        pass
    try:
        return float(value)
    except ValueError:
        pass
    return value


def _mask_secret(key: str, value) -> str:
    """脱敏敏感值 / Mask sensitive values"""
    if "api_key" in key.lower() and isinstance(value, str) and value:
        return value[:4] + "*" * (len(value) - 8) + value[-4:] if len(value) > 8 else "****"
    return str(value)


def _mask_secrets(obj, parent_key: str = "") -> None:
    """递归脱敏 / Recursive masking"""
    if isinstance(obj, dict):
        for k, v in obj.items():
            full_key = f"{parent_key}.{k}" if parent_key else k
            if "api_key" in k.lower() and isinstance(v, str) and v:
                obj[k] = v[:4] + "*" * (len(v) - 8) + v[-4:] if len(v) > 8 else "****"
            elif isinstance(v, (dict, list)):
                _mask_secrets(v, full_key)
    elif isinstance(obj, list):
        for item in obj:
            _mask_secrets(item, parent_key)


def _format_config_display(data: dict, indent: int = 0) -> str:
    """格式化配置为可读显示 / Format config for readable display"""
    lines = []
    prefix = "  " * indent
    for k, v in data.items():
        if isinstance(v, dict):
            lines.append(f"{prefix}[bold]{k}[/bold]:")
            lines.append(_format_config_display(v, indent + 1))
        elif isinstance(v, list):
            lines.append(f"{prefix}[bold]{k}[/bold]: {', '.join(map(str, v))}")
        else:
            lines.append(f"{prefix}{k}: [cyan]{v}[/cyan]")
    return "\n".join(lines)
