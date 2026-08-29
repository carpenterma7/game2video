"""
game2video.cli.llm - llm 命令 / llm commands

LLM Provider 管理：列出、测试连接、切换默认。
LLM Provider management: list, test connection, switch default.

用法 / Usage:
    g2v llm list
    g2v llm test
    g2v llm test glm
    g2v llm test --all
    g2v llm use deepseek
"""

import asyncio
from typing import Optional

import typer

from .utils import echo, echo_success, echo_error, echo_info, print_table
from core_engine.services.llm import list_providers, test_provider, use_provider
from core_engine.services.llm.pricing import is_local_model


# ============================================================================
# llm list —— 列出已配置的 Provider / List configured providers
# ============================================================================

def llm_list():
    """列出已配置的 LLM Provider / List configured LLM providers

    显示表格：Provider、Model、状态、是否激活。
    Shows table: Provider, Model, Status, Active.

    JSON 模式输出原始 Provider 数据（含 name/model/type/has_key/is_active 等字段）。
    JSON mode outputs raw provider data (with name/model/type/has_key/is_active fields).
    """
    providers = list_providers()

    # JSON 模式：直接输出原始数据 / JSON mode: output raw data directly
    from .utils import get_context
    if get_context().format == "json":
        echo(providers)
        return

    # text 模式：表格输出 / text mode: table output
    rows = []
    for p in providers:
        # 状态判断 / Determine status
        if not p["has_key"] and not is_local_model(p["model"]):
            status = "[yellow]⚠ 未配置 Key / no key[/yellow]"
        elif is_local_model(p["model"]):
            status = "[blue]本地模型 / local[/blue]"
        else:
            status = "[green]✓ 已配置 / configured[/green]"

        active = "★" if p["is_active"] else ""
        rows.append([
            p["name"],
            p["model"],
            p["type"],
            status,
            active,
        ])

    if rows:
        print_table(
            "LLM Providers",
            ["Provider", "Model", "Type", "Status", "Active"],
            rows,
        )
    else:
        echo([], message="[yellow]未配置任何 Provider / No providers configured[/yellow]")


# ============================================================================
# llm test —— 测试连接 / Test connection
# ============================================================================

def llm_test(
    name: Optional[str] = typer.Argument(
        None, help="Provider 名称（默认测试当前激活的）/ Provider name (default: active)"
    ),
    all: bool = typer.Option(
        False, "--all",
        help="测试全部 Provider / Test all providers",
    ),
):
    """测试 LLM Provider 连接 / Test LLM provider connection

    发送一个简单消息验证 API Key 和网络是否正常。
    Sends a simple message to verify API key and network.

    示例 / Examples:
        g2v llm test              # 测试当前 Provider
        g2v llm test glm          # 测试指定 Provider
        g2v llm test --all        # 测试全部
    """
    if all:
        # 测试全部 / Test all
        providers = list_providers()
        results = []
        for p in providers:
            echo_info(f"测试 / Testing {p['name']}...")
            ok, msg = asyncio.run(test_provider(p["name"]))
            results.append({"name": p["name"], "success": ok, "message": msg})
            if ok:
                echo_success(f"{p['name']}: {msg}")
            else:
                echo_error(f"{p['name']}: {msg}")

        success_count = sum(1 for r in results if r["success"])
        echo(results, message=f"\n[bold]结果 / Result: {success_count}/{len(results)} 通过 / passed[/bold]")
    else:
        # 测试单个 / Test single
        ok, msg = asyncio.run(test_provider(name))
        if ok:
            echo_success(msg)
        else:
            echo_error(msg)
            raise typer.Exit(code=1)


# ============================================================================
# llm use —— 切换默认 Provider / Switch default provider
# ============================================================================

def llm_use(
    name: str = typer.Argument(..., help="Provider 名称 / Provider name"),
):
    """切换默认 LLM Provider / Switch default LLM provider

    示例 / Examples:
        g2v llm use deepseek
        g2v llm use claude
    """
    try:
        use_provider(name)
        echo_success(f"已切换 / Switched to: {name}")
    except ValueError as e:
        echo_error(str(e))
        raise typer.Exit(code=1)
