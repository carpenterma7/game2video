"""
game2video.cli.voice_clone - voice-clone 命令组 / voice-clone commands

语音克隆：查看后端状态、列出克隆音色、上传参考音频、删除克隆音色。
Voice cloning: show backend status, list cloned voices,
upload reference audio, delete cloned voice.

用法 / Usage:
    g2v voice-clone status
    g2v voice-clone list
    g2v voice-clone upload ./sample.wav -n "My Voice"
    g2v voice-clone delete <voice_id>
"""

import asyncio

import typer

from .utils import (
    create_client,
    echo,
    echo_error,
    echo_info,
    echo_success,
    print_table,
    confirm,
)


# ============================================================================
# voice-clone status —— 查看后端状态 / Show backend status
# ============================================================================

def voice_clone_status():
    """查看语音克隆后端状态 / Show voice clone backend status

    输出后端类型、是否可用、配置信息。
    Outputs backend type, availability, and configuration info.
    """
    client = create_client()
    try:
        status = asyncio.run(client.get_voice_clone_status())
        if not status:
            echo([], message="[yellow]无法获取后端状态 / No backend status[/yellow]")
            return

        available = status.get("available") or status.get("is_available")
        backend = status.get("backend") or status.get("type") or "unknown"
        msg = (
            f"[green]✓ 可用 / Available[/green]: {backend}"
            if available
            else f"[yellow]⚠ 不可用 / Unavailable[/yellow]: {backend}"
        )
        echo(status, message=f"[bold]语音克隆后端 / Voice Clone Backend[/bold]\n{msg}")
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# voice-clone list —— 列出克隆音色 / List cloned voices
# ============================================================================

def voice_clone_list():
    """列出克隆音色 / List cloned voices

    显示表格：ID、名称、状态、创建时间。
    Shows table: ID, Name, Status, Created.
    """
    client = create_client()
    try:
        voices = asyncio.run(client.list_cloned_voices())
        if not voices:
            echo([], message="[yellow]暂无克隆音色 / No cloned voices[/yellow]")
            return

        rows = [
            [
                v.get("id", "") or v.get("voice_id", ""),
                v.get("name", ""),
                v.get("status", "") or "-",
                v.get("created_at", "") or "-",
            ]
            for v in voices
        ]
        print_table(
            "Cloned Voices",
            ["ID", "Name", "Status", "Created"],
            rows,
        )
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# voice-clone upload —— 上传参考音频 / Upload reference audio
# ============================================================================

def voice_clone_upload(
    file: str = typer.Argument(..., help="参考音频文件路径 / Reference audio path"),
    name: str = typer.Option(..., "--name", "-n", help="音色名称 / Voice name"),
    description: str = typer.Option(
        "", "--description",
        help="描述（可选）/ Description (optional)",
    ),
):
    """上传参考音频创建克隆音色 / Upload reference audio to create cloned voice

    示例 / Example:
        g2v voice-clone upload ./sample.wav -n "My Voice" --description "测试音色"
    """
    client = create_client()
    try:
        result = asyncio.run(client.upload_reference_audio(file, name, description))
        if not result:
            echo_error("上传失败 / Upload failed")
            raise typer.Exit(code=1)

        voice_id = result.get("id") or result.get("voice_id") or ""
        echo_success(f"已创建克隆音色 / Created cloned voice: {name} (id={voice_id})")
        echo(result)
    finally:
        asyncio.run(client.aclose())


# ============================================================================
# voice-clone delete —— 删除克隆音色 / Delete cloned voice
# ============================================================================

def voice_clone_delete(
    voice_id: str = typer.Argument(..., help="克隆音色 ID / Voice ID"),
    yes: bool = typer.Option(False, "--yes", "-y", help="跳过确认 / Skip confirmation"),
):
    """删除克隆音色 / Delete cloned voice

    示例 / Example:
        g2v voice-clone delete <voice_id>
        g2v voice-clone delete <voice_id> -y
    """
    if not yes:
        if not confirm(
            f"确认删除克隆音色 {voice_id}？/ Confirm delete cloned voice {voice_id}?"
        ):
            echo_info("[yellow]已取消 / Cancelled[/yellow]")
            raise typer.Exit(code=0)

    client = create_client()
    try:
        ok = asyncio.run(client.delete_cloned_voice(voice_id))
        if ok:
            echo_success(f"已删除 / Deleted: {voice_id}")
        else:
            echo_error(f"删除失败 / Delete failed: {voice_id}")
            raise typer.Exit(code=1)
    finally:
        asyncio.run(client.aclose())
