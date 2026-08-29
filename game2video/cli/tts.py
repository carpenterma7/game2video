"""
game2video.cli.tts - tts 命令组 / tts commands

TTS 管理：列出引擎、列出语音、预览生成。
TTS management: list engines, list voices, preview generation.

用法 / Usage:
    g2v tts engines
    g2v tts voices edge
    g2v tts voices edge --lang zh
    g2v tts preview "你好世界" --engine edge --voice zh-CN-XiaoxiaoNeural
"""

import asyncio
from typing import Optional

import typer

from .utils import create_client, echo, echo_error, print_table


# ============================================================================
# tts engines —— 列出 TTS 引擎 / List TTS engines
# ============================================================================

def tts_engines():
    """列出 TTS 引擎 / List TTS engines

    显示表格：名称、显示名、是否本地、是否可用。
    Shows table: Name, Display Name, Local, Available.

    JSON 模式输出原始引擎数据。
    JSON mode outputs raw engine data.
    """
    client = create_client()
    try:
        engines = asyncio.run(client.list_tts_engines())
        if not engines:
            echo([], message="[yellow]暂无 TTS 引擎 / No TTS engines[/yellow]")
            return

        rows = [
            [
                e.get("name", ""),
                e.get("display_name", ""),
                "✓" if e.get("is_local") else "✗",
                "[green]✓[/green]" if e.get("is_available") else "[red]✗[/red]",
            ]
            for e in engines
        ]
        print_table(
            "TTS Engines",
            ["Name", "Display Name", "Local", "Available"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# tts voices —— 列出某引擎的语音 / List voices of an engine
# ============================================================================

def tts_voices(
    engine: str = typer.Argument(..., help="引擎名 / Engine name"),
    lang: Optional[str] = typer.Option(
        None, "--lang",
        help="按语言过滤（如 zh、en）/ Filter by language (e.g. zh, en)",
    ),
):
    """列出某引擎的语音 / List voices of an engine

    显示表格：名称、显示名、语言、性别。
    Shows table: Name, Display Name, Language, Gender.

    示例 / Examples:
        g2v tts voices edge
        g2v tts voices edge --lang zh
    """
    client = create_client()
    try:
        voices = asyncio.run(client.list_tts_voices(engine, lang))
        if not voices:
            echo(
                [],
                message=f"[yellow]未找到语音 / No voices found "
                f"(engine={engine}, lang={lang or 'all'})[/yellow]",
            )
            return

        rows = [
            [
                v.get("name", ""),
                v.get("display_name", ""),
                v.get("lang", ""),
                v.get("gender", ""),
            ]
            for v in voices
        ]
        print_table(
            f"Voices ({engine})",
            ["Name", "Display Name", "Language", "Gender"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# tts preview —— TTS 预览 / TTS preview
# ============================================================================

def tts_preview(
    text: str = typer.Argument(..., help="预览文本 / Preview text"),
    engine: Optional[str] = typer.Option(
        None, "--engine",
        help="引擎名，默认用配置中的引擎 / Engine name, default from config",
    ),
    voice: Optional[str] = typer.Option(
        None, "--voice",
        help="语音名，默认用引擎默认语音 / Voice name, default for engine",
    ),
):
    """TTS 预览（生成音频文件）/ TTS preview

    生成一段语音并输出文件路径。
    Generates a short speech and outputs the audio file path.

    示例 / Examples:
        g2v tts preview "你好世界"
        g2v tts preview "Hello" --engine edge --voice en-US-JennyNeural
    """
    client = create_client()
    try:
        result = asyncio.run(client.tts_preview(text, engine, voice))
        if not result:
            echo_error("TTS 预览失败 / TTS preview failed")
            raise typer.Exit(code=1)

        path = result.get("path") or result.get("url") or ""
        echo(
            result,
            message=f"[green]✓ 已生成 / Generated:[/green] [cyan]{path}[/cyan]",
        )
    finally:
        asyncio.run(client.aclose())
