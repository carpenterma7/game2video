"""
game2video.cli.doctor - doctor / version 命令 / doctor & version commands

环境诊断与版本信息。
Environment diagnosis and version info.

用法 / Usage:
    g2v doctor
    g2v version
"""

import asyncio
import platform
import shutil
import sys

from .utils import echo, echo_success, echo_error, echo_info
from core_engine import __version__ as engine_version
from game2video import __version__ as sdk_version
from core_engine.core.paths import get_godot_bin, get_ffmpeg_bin, get_database_path
from core_engine.services.llm import test_provider, list_providers


# ============================================================================
# doctor —— 环境诊断 / Environment diagnosis
# ============================================================================

def doctor():
    """环境诊断 / Environment diagnosis

    检查所有依赖是否就绪：Python、Godot、FFmpeg、LLM API、资产库等。
    Checks all dependencies: Python, Godot, FFmpeg, LLM API, assets, etc.
    """
    checks: list[tuple[str, bool, str]] = []

    # 1. Python 版本 / Python version
    py_ok = sys.version_info >= (3, 10)
    checks.append((
        "Python",
        py_ok,
        f"{sys.version.split()[0]} ({'✓' if py_ok else '✗ 需要 3.10+ / requires 3.10+'})",
    ))

    # 2. game2video 版本 / game2video version
    checks.append(("game2video", True, sdk_version))

    # 3. Godot / Godot
    godot = get_godot_bin()
    godot_ok = bool(godot) and shutil.which(godot) is not None
    checks.append((
        "Godot",
        godot_ok,
        godot if godot_ok else "未找到 / not found (运行 g2v config set paths.godot_bin PATH)",
    ))

    # 4. FFmpeg / FFmpeg
    ffmpeg = get_ffmpeg_bin()
    ffmpeg_ok = bool(ffmpeg) and shutil.which(ffmpeg) is not None
    checks.append((
        "FFmpeg",
        ffmpeg_ok,
        ffmpeg if ffmpeg_ok else "未找到 / not found (可选 / optional)",
    ))

    # 5. LLM Provider / LLM Provider
    providers = list_providers()
    active = [p for p in providers if p["is_active"]]
    if active:
        try:
            ok, msg = asyncio.run(test_provider())
            checks.append(("LLM (" + active[0]["name"] + ")", ok, msg))
        except Exception as e:
            checks.append(("LLM", False, str(e)))
    else:
        checks.append(("LLM", False, "未配置 / not configured"))

    # 6. SQLite 数据库路径 / SQLite database path
    db_path = get_database_path()
    checks.append(("SQLite", True, str(db_path)))

    # 7. 平台信息 / Platform info
    checks.append(("Platform", True, f"{platform.system()} {platform.release()}"))

    # 输出诊断结果 / Output diagnosis
    results = []
    all_ok = True
    for name, ok, detail in checks:
        status = "[green]✓[/green]" if ok else "[red]✗[/red]"
        echo_info(f"  {status} [bold]{name}[/bold]: {detail}")
        results.append({"name": name, "ok": ok, "detail": detail})
        if not ok and name != "FFmpeg":  # FFmpeg 可选 / FFmpeg optional
            all_ok = False

    # 总结 / Summary
    if all_ok:
        echo_success("所有检查通过 / All checks passed")
    else:
        echo_error("部分检查未通过 / Some checks failed")

    # JSON 模式输出结构化结果 / JSON mode outputs structured results
    from .utils import get_context
    if get_context().format == "json":
        echo(results)


# ============================================================================
# version —— 版本信息 / Version info
# ============================================================================

def version():
    """显示版本信息 / Show version info"""
    info = {
        "game2video": sdk_version,
        "engine": engine_version,
        "python": sys.version.split()[0],
        "platform": f"{platform.system()} {platform.release()}",
    }

    # 尝试获取 Godot 版本 / Try getting Godot version
    godot = get_godot_bin()
    if godot and shutil.which(godot):
        info["godot"] = godot
    else:
        info["godot"] = "未安装 / not installed"

    echo(
        info,
        message=(
            f"[bold]game2video[/bold] [cyan]{sdk_version}[/cyan]\n"
            f"  Engine:  {engine_version}\n"
            f"  Python:  {info['python']}\n"
            f"  Godot:   {info['godot']}\n"
            f"  Platform: {info['platform']}"
        ),
    )
