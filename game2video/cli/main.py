"""
game2video.cli.main - CLI 主入口 / CLI Main Entry

g2v 命令行工具的 Typer 应用入口，注册所有子命令。
Typer app entry for the g2v CLI tool, registers all subcommands.

入口点 / Entry point (pyproject.toml):
    g2v = "game2video.cli.main:app"

用法 / Usage:
    g2v generate "太阳系" -t education/solar_system
    g2v config init
    g2v llm test
    g2v doctor
    g2v --lang en generate "solar system"
"""

import logging

import typer

from .utils import init_context, FORMAT_TEXT
from . import generate as generate_cmd
from . import config as config_cmd
from . import llm as llm_cmd
from . import project as project_cmd
from . import render as render_cmd
from . import asset as asset_cmd
from . import template as template_cmd
from . import serve as serve_cmd
from . import doctor as doctor_cmd
# 新增命令组 / New command groups
from . import tts as tts_cmd
from . import bgm as bgm_cmd
from . import skill as skill_cmd
from . import install as install_cmd
from . import distribution as distribution_cmd
from . import voice_clone as voice_clone_cmd
# Ex_IDE 模式（脱离 UI 的纯 CLI 流程）/ Ex_IDE mode (UI-free pure-CLI workflow)
from . import ex_ide as ex_ide_cmd

logger = logging.getLogger(__name__)

# ============================================================================
# Typer 应用 / Typer App
# ============================================================================

app = typer.Typer(
    name="g2v",
    help="game2video - AI驱动的互动内容生成平台 / "
         "AI-driven interactive content generation platform",
    no_args_is_help=True,
    rich_markup_mode="rich",
)


# ============================================================================
# 全局回调 / Global Callback
# ============================================================================

@app.callback()
def main(
    config: str = typer.Option(
        None, "--config",
        help="配置文件路径 / Config file path",
        envvar="G2V_CONFIG",
    ),
    remote: str = typer.Option(
        None, "--remote",
        help="远程服务 URL（切换为远程模式）/ Remote server URL (switch to remote mode)",
        envvar="G2V_REMOTE",
    ),
    api_key: str = typer.Option(
        None, "--api-key",
        help="远程服务认证密钥 / Remote service auth key",
        envvar="G2V_API_KEY",
    ),
    verbose: int = typer.Option(
        0, "-v", "--verbose",
        count=True,
        help="详细日志（-vv 更详细）/ Verbose logging (-vv more verbose)",
    ),
    quiet: bool = typer.Option(
        False, "-q", "--quiet",
        help="静默模式（仅输出结果）/ Quiet mode (output result only)",
    ),
    no_color: bool = typer.Option(
        False, "--no-color",
        help="禁用彩色输出 / Disable colored output",
        envvar="G2V_NO_COLOR",
    ),
    format: str = typer.Option(
        FORMAT_TEXT, "--format",
        help="输出格式 text|json / Output format text|json",
        envvar="G2V_FORMAT",
    ),
    lang: str = typer.Option(
        None, "-L", "--lang",
        help="输出语言 zh|en / Output language zh|en",
        envvar="G2V_LANG",
    ),
):
    """game2video CLI - AI驱动的互动内容生成平台

    AI-driven interactive content generation platform.

    同一份 AI 生成代码，零边际成本输出视频 + 游戏 + 互动叙事。
    One AI-generated codebase, zero marginal cost output: video + game + interactive.
    """
    # 初始化全局上下文 / Initialize global context
    init_context(
        config_path=config,
        remote_url=remote,
        api_key=api_key,
        verbose=verbose,
        quiet=quiet,
        no_color=no_color,
        format=format,
        lang=lang,
    )

    # 配置日志级别 / Configure log level
    if verbose >= 2:
        logging.basicConfig(level=logging.DEBUG)
    elif verbose == 1:
        logging.basicConfig(level=logging.INFO)
    else:
        logging.basicConfig(level=logging.WARNING)


# ============================================================================
# 注册子命令 / Register Subcommands
# ============================================================================

# generate / batch —— 核心生成命令 / Core generation commands
app.command("generate")(generate_cmd.generate)
app.command("batch")(generate_cmd.batch)

# config —— 配置管理 / Configuration management
config_app = typer.Typer(help="配置管理 / Configuration management")
config_app.command("init")(config_cmd.config_init)
config_app.command("set")(config_cmd.config_set)
config_app.command("get")(config_cmd.config_get)
config_app.command("list")(config_cmd.config_list)
config_app.command("path")(config_cmd.config_path)
app.add_typer(config_app, name="config")

# llm —— LLM Provider 管理 / LLM Provider management
llm_app = typer.Typer(help="LLM Provider 管理 / LLM Provider management")
llm_app.command("list")(llm_cmd.llm_list)
llm_app.command("test")(llm_cmd.llm_test)
llm_app.command("use")(llm_cmd.llm_use)
app.add_typer(llm_app, name="llm")

# project —— 项目管理 / Project management
project_app = typer.Typer(help="项目管理 / Project management")
project_app.command("list")(project_cmd.project_list)
project_app.command("show")(project_cmd.project_show)
project_app.command("create")(project_cmd.project_create)
project_app.command("delete")(project_cmd.project_delete)
project_app.command("export")(project_cmd.project_export)
app.add_typer(project_app, name="project")

# render —— 渲染任务 / Render tasks
render_app = typer.Typer(help="渲染任务管理 / Render task management")
render_app.command("status")(render_cmd.render_status)
render_app.command("list")(render_cmd.render_list)
render_app.command("cancel")(render_cmd.render_cancel)
render_app.command("download")(render_cmd.render_download)
render_app.command("events")(render_cmd.render_events)
render_app.command("result")(render_cmd.render_result)
app.add_typer(render_app, name="render")

# asset —— 资产库 / Asset library
asset_app = typer.Typer(help="资产库 / Asset library")
asset_app.command("search")(asset_cmd.asset_search)
asset_app.command("list")(asset_cmd.asset_list)
asset_app.command("info")(asset_cmd.asset_info)
app.add_typer(asset_app, name="asset")

# template —— 模板 / Templates
template_app = typer.Typer(help="场景模板 / Scene templates")
template_app.command("list")(template_cmd.template_list)
template_app.command("show")(template_cmd.template_show)
template_app.command("validate")(template_cmd.template_validate)
app.add_typer(template_app, name="template")

# serve —— 启动 HTTP 服务 / Start HTTP server
app.command("serve")(serve_cmd.serve)

# doctor —— 环境诊断 / Environment diagnosis
app.command("doctor")(doctor_cmd.doctor)

# version —— 版本信息 / Version info
app.command("version")(doctor_cmd.version)

# ============================================================================
# 新增命令组 / New Command Groups
# ============================================================================

# tts —— TTS 引擎与语音管理 / TTS engine & voice management
tts_app = typer.Typer(help="TTS 引擎与语音管理 / TTS engine & voice management")
tts_app.command("engines")(tts_cmd.tts_engines)
tts_app.command("voices")(tts_cmd.tts_voices)
tts_app.command("preview")(tts_cmd.tts_preview)
app.add_typer(tts_app, name="tts")

# bgm —— BGM 库管理 / BGM library management
bgm_app = typer.Typer(help="BGM 库管理 / BGM library management")
bgm_app.command("list")(bgm_cmd.bgm_list)
bgm_app.command("info")(bgm_cmd.bgm_info)
bgm_app.command("import")(bgm_cmd.bgm_import)
bgm_app.command("delete")(bgm_cmd.bgm_delete)
app.add_typer(bgm_app, name="bgm")

# skill —— Skill 管理 / Skill management
skill_app = typer.Typer(help="Skill 管理 / Skill management")
skill_app.command("list")(skill_cmd.skill_list)
skill_app.command("info")(skill_cmd.skill_info)
skill_app.command("delete")(skill_cmd.skill_delete)
app.add_typer(skill_app, name="skill")

# install —— 资源下载 / Resource download
install_app = typer.Typer(help="下载运行时/BGM / Download runtime/BGM")
install_app.command("runtime")(install_cmd.install_runtime)
install_app.command("bgm")(install_cmd.install_bgm)
install_app.command("sources")(install_cmd.install_sources)
app.add_typer(install_app, name="install")

# distribution —— 分发（剪映导出 + 平台发布）/ Distribution
distribution_app = typer.Typer(help="视频分发（剪映导出 + 平台发布）/ Video distribution")
distribution_app.command("jianying")(distribution_cmd.distribution_jianying)
distribution_app.command("platforms")(distribution_cmd.distribution_platforms)
distribution_app.command("publish")(distribution_cmd.distribution_publish)
app.add_typer(distribution_app, name="distribution")

# voice-clone —— 语音克隆 / Voice cloning
voice_clone_app = typer.Typer(help="语音克隆（CosyVoice 零样本）/ Voice cloning")
voice_clone_app.command("status")(voice_clone_cmd.voice_clone_status)
voice_clone_app.command("list")(voice_clone_cmd.voice_clone_list)
voice_clone_app.command("upload")(voice_clone_cmd.voice_clone_upload)
voice_clone_app.command("delete")(voice_clone_cmd.voice_clone_delete)
app.add_typer(voice_clone_app, name="voice-clone")

# ex-ide —— Ex_IDE 模式（脱离 UI 的纯 CLI 快速验证流程）
#           / Ex_IDE mode (UI-free pure-CLI quick validation workflow)
ex_ide_app = typer.Typer(
    help="Ex_IDE 模式：故事线→代码→TTS→成品视频的纯 CLI 流程 / "
         "Ex_IDE mode: story→code→TTS→video pure-CLI workflow",
)
ex_ide_app.command("init")(ex_ide_cmd.ex_ide_init)
ex_ide_app.command("run")(ex_ide_cmd.ex_ide_run)
ex_ide_app.command("list")(ex_ide_cmd.ex_ide_list)
app.add_typer(ex_ide_app, name="ex-ide")


# ============================================================================
# 入口 / Entry Point
# ============================================================================

def run() -> None:
    """CLI 入口函数 / CLI entry function

    被 pyproject.toml 的 entry point 调用。
    Called by pyproject.toml entry point.
    """
    app()


if __name__ == "__main__":
    run()
