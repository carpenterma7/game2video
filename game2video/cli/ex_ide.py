"""
game2video.cli.ex_ide - Ex_IDE 模式（脱离 UI 的纯 CLI 快速验证流程）
                          / Ex_IDE mode (UI-free pure-CLI quick validation workflow)

中文：Ex_IDE 模式是一条"手写故事 → 手写代码 → TTS → 成品视频"的纯 CLI 流水线，
     完全不依赖图形界面，也不使用系统配置的 LLM——代码一律手写，零 LLM 成本。
     工作路径：
       1. Ex_IDE/stories/       存放故事线（*.md，用户手写投放）
       2. Ex_IDE/handwritten/   手写代码（必填）：每个故事一个目录
                                 （main.gd + storyboard.json，可选 main.tscn）；
                                 无手写代码的故事将被跳过
       3. Ex_IDE/projects/      每个故事的 Godot 代码项目（含代码素材）
       4. Ex_IDE/tts/           TTS 音频与字幕等中间产物
       5. Ex_IDE/videos/        最终成品视频
     专属配置 Ex_IDE/ex_ide_config.json 仅包含 render/tts 段（初始化时从项目根
     config.json 复制一次），不含 LLM 配置。
English: Ex_IDE mode is a pure-CLI pipeline "hand-written story → hand-written
         code → TTS → final video", fully independent of the GUI and WITHOUT
         any system-configured LLM — code is always hand-written at zero LLM
         cost. Layout:
           1. Ex_IDE/stories/       storylines (*.md, hand-written by user)
           2. Ex_IDE/handwritten/   hand-written code (required): one dir per
                                     story (main.gd + storyboard.json,
                                     optional main.tscn); stories without it
                                     are skipped
           3. Ex_IDE/projects/      per-story Godot code projects (with code assets)
           4. Ex_IDE/tts/           TTS audio, subtitles and other intermediates
           5. Ex_IDE/videos/        final videos
         Dedicated config Ex_IDE/ex_ide_config.json holds only render/tts
         sections (copied once from the project root config.json at init),
         with no LLM configuration.

用法 / Usage:
    g2v ex-ide init                      # 初始化目录与专属配置 / init dirs & config
    g2v ex-ide run                       # 处理全部故事线 / process all stories
    g2v ex-ide run --story 三英战吕布     # 只处理一个故事 / process one story
    g2v ex-ide list                      # 查看故事与产物状态 / status overview
"""

import asyncio
import json
import shutil
import time
from datetime import datetime
from pathlib import Path

import typer

from ..models import GenerateRequest
from ..client import EmbeddedClient
from .utils import echo, echo_error, echo_info, echo_success

# ============================================================================
# 常量 / Constants
# ============================================================================

# Ex_IDE 默认根目录名（相对当前工作目录）/ Default Ex_IDE root dir name (relative to cwd)
EX_IDE_DIR_NAME = "Ex_IDE"

# 中文：Ex_IDE 仅手写代码模式，不使用 LLM；此占位提示词仅用于满足
#      GenerateRequest.prompt 必填约束，不参与任何 LLM 调用。
# English: Ex_IDE is hand-written-code-only and never calls an LLM; this
#          placeholder prompt merely satisfies GenerateRequest.prompt's
#          required field and is never sent to any LLM.
HANDWRITTEN_PROMPT_PLACEHOLDER = "Ex_IDE 手写代码模式（无 LLM）/ hand-written mode (no LLM)"

# 默认 TTS / 字幕 / BGM / 视频编码配置 / Default TTS / subtitle / BGM / video options
# 中文：font_size=56 适配 1080p（24px 以下肉眼难以阅读）；PingFang SC 为
#      macOS 内置中文字体，libass 找不到时会自动回退其他中文字体。
# English: font_size=56 fits 1080p output (anything under 24px is hard to read);
#          PingFang SC is the built-in macOS Chinese font; libass falls back to
#          another Chinese font when unavailable.
DEFAULT_RENDER_OPTIONS = {
    # 中文：默认语音 zh-CN-YunjianNeural（男·浑厚，适合旁白/战争戏）
    # English: default voice zh-CN-YunjianNeural (deep male, ideal for narration & war scenes)
    "tts": {"engine": "edge_tts", "voice": "zh-CN-YunjianNeural", "rate": "+8%"},
    "subtitle": {"enabled": True, "font": "PingFang SC", "font_size": 56, "max_chars": 24},
    "video": {"crf": 20, "preset": "medium"},
}


# ============================================================================
# 目录与配置辅助 / Directory & Config Helpers
# ============================================================================

def _ex_root(root: str | None) -> Path:
    """解析 Ex_IDE 根目录 / Resolve Ex_IDE root directory

    中文：未指定 root 时使用 <当前目录>/Ex_IDE。始终 resolve() 为绝对路径：
         build 子目录会写入 G2V_PROJECTS_DIR / G2V_OUTPUTS_DIR 环境变量，
         Godot 的 --write-movie 若收到相对路径会相对"项目目录"解析（而非
         当前目录），导致 MJPEG writer 打不开输出文件并静默产生 0 字节
         "成功"录制（exit 0 但无 raw.avi）。
    English: Uses <cwd>/Ex_IDE when root is not specified. Always resolves to
             an absolute path: the build sub-dirs are exported via
             G2V_PROJECTS_DIR / G2V_OUTPUTS_DIR env vars, and Godot's
             --write-movie resolves relative paths against the *project dir*
             (not the cwd), which makes the MJPEG writer fail to open the
             output file and silently produce a 0-byte "successful" recording
             (exit 0 with no raw.avi).
    """
    base = Path(root) if root else Path.cwd() / EX_IDE_DIR_NAME
    return base.resolve()


def _ex_layout(root: Path) -> dict[str, Path]:
    """返回 Ex_IDE 目录布局 / Return Ex_IDE directory layout

    中文：统一集中定义各子目录路径，避免散落硬编码。
    English: Centralizes all sub-directory paths to avoid scattered hardcoding.
    """
    return {
        "root": root,
        "stories": root / "stories",          # 故事线 / storylines
        "projects": root / "projects",        # Godot 代码项目 / code projects
        "tts": root / "tts",                  # TTS 与字幕 / TTS & subtitles
        "videos": root / "videos",            # 成品视频 / final videos
        "build": root / "build",              # 管线工作区 / pipeline workspace
        "config": root / "ex_ide_config.json",  # 专属配置 / dedicated config
        "manifest": root / "manifest.json",   # 生成记录 / generation records
    }


def _load_manifest(path: Path) -> dict:
    """加载生成记录 manifest / Load generation manifest

    中文：manifest 记录每个故事最近一次生成的 render_id、视频路径、成本等。
    English: Manifest records each story's latest render_id, video path, cost, etc.
    """
    if path.exists():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            return {}
    return {}


def _save_manifest(path: Path, manifest: dict) -> None:
    """保存生成记录 manifest / Save generation manifest"""
    path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )


def _pick_bgm() -> str | None:
    """自动挑选一个 BGM 文件 / Auto-pick a BGM file

    中文：从项目 assets/bgm/ 中取第一个 mp3；无则返回 None（不加 BGM）。
    English: Picks the first mp3 under project assets/bgm/; returns None if absent.
    """
    bgm_dir = Path(__file__).resolve().parents[2] / "assets" / "bgm"
    if bgm_dir.is_dir():
        for mp3 in sorted(bgm_dir.glob("*.mp3")):
            return str(mp3)
    return None


def _fix_macos_godot_modal() -> None:
    """修复 macOS Godot headless 模态挂起 / Fix macOS Godot headless modal hang

    中文：macOS AppKit 在检测到崩溃历史时，会通过 Apple Event 弹出
         "忽略恢复状态"模态对话框（NSAlert runModal）。headless 的 Godot
         无法响应该对话框，导致进程在 OS_MacOS 构造阶段永久挂起
         （表现为 96%+ CPU 空转、--version 都不输出）。
         写入 ApplePersistenceIgnoreState 用户默认值即可彻底禁用状态恢复，
         绕过该模态弹窗。仅 macOS 生效，失败不影响主流程。
    English: When AppKit detects crash history, it pops a modal
             "ignore persistent state" alert (NSAlert runModal) via Apple
             Event. Headless Godot can never dismiss it, so the process hangs
             forever inside the OS_MacOS constructor (96%+ CPU spin, even
             --version prints nothing). Writing the ApplePersistenceIgnoreState
             user default disables state restoration entirely, bypassing the
             modal. macOS only; failures are non-fatal.
    """
    import platform
    import subprocess

    if platform.system() != "Darwin":
        return
    try:
        subprocess.run(
            ["defaults", "write", "org.godotengine.godot",
             "ApplePersistenceIgnoreState", "-bool", "YES"],
            check=True, capture_output=True, timeout=10,
        )
    except Exception as e:  # noqa: BLE001 - 非致命自愈 / non-fatal self-heal
        echo_info(f"[yellow]Godot macOS 模态修复跳过 / Skip Godot macOS modal fix: {e}[/yellow]")


# ============================================================================
# ex-ide init 命令 / ex-ide init command
# ============================================================================

def ex_ide_init(
    root: str = typer.Option(
        None, "--root",
        help="Ex_IDE 根目录（默认 ./Ex_IDE）/ Ex_IDE root dir (default ./Ex_IDE)",
    ),
    force: bool = typer.Option(
        False, "--force",
        help="覆盖已有专属配置 / Overwrite existing dedicated config",
    ),
):
    """初始化 Ex_IDE 目录结构与专属配置 / Init Ex_IDE dirs & dedicated config

    中文：创建 stories/handwritten/projects/tts/videos/build 子目录；若专属配置
         不存在（或 --force），从项目根 config.json 复制 render/tts/i18n 段一份
         （不含 llm 段——Ex_IDE 不使用任何 LLM），之后 Ex_IDE 与 UI 配置完全独立。
    English: Creates stories/handwritten/projects/tts/videos/build sub-dirs; if
             the dedicated config is absent (or --force), copies render/tts/i18n
             sections from the project root config.json once (the llm section is
             excluded — Ex_IDE never uses any LLM); afterwards Ex_IDE is fully
             independent from the UI configuration.
    """
    layout = _ex_layout(_ex_root(root))

    # 1. 创建目录结构 / Create directory structure
    for key in ("stories", "projects", "tts", "videos", "build"):
        layout[key].mkdir(parents=True, exist_ok=True)
    # 中文：手写代码根目录也一并创建，提示用户往里放 main.gd/storyboard.json
    # English: Also create the hand-written code root so users know where to
    #          drop main.gd/storyboard.json
    (layout["root"] / "handwritten").mkdir(parents=True, exist_ok=True)

    # 2. 生成专属配置 / Generate dedicated config
    # 中文：仅复制 render/tts/i18n 段——不含 llm 段（Ex_IDE 不使用 LLM）；
    #      paths 段交由环境变量控制，不复制。
    # English: Copy only render/tts/i18n sections — no llm section (Ex_IDE
    #          uses no LLM); paths are controlled via env vars.
    if not layout["config"].exists() or force:
        project_cfg_path = Path(__file__).resolve().parents[2] / "config.json"
        config_data: dict = {}
        if project_cfg_path.exists():
            try:
                raw = json.loads(project_cfg_path.read_text(encoding="utf-8"))
                config_data = {
                    k: raw[k] for k in ("render", "tts", "i18n") if k in raw
                }
            except (json.JSONDecodeError, OSError) as e:
                echo_error(f"读取项目配置失败 / Failed to read project config: {e}")
        layout["config"].write_text(
            json.dumps(config_data, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        echo_success(
            f"专属配置已创建（仅 render/tts，无 LLM）/ "
            f"Dedicated config created (render/tts only, no LLM): {layout['config']}"
        )
    else:
        echo_info(
            f"[dim]专属配置已存在（--force 覆盖）/ Config exists (--force to overwrite): "
            f"{layout['config']}[/dim]"
        )

    # 3. 初始化 manifest / Init manifest
    if not layout["manifest"].exists():
        _save_manifest(layout["manifest"], {})

    echo(
        {"root": str(layout["root"]), "config": str(layout["config"])},
        message=(
            f"[green]✓ Ex_IDE 初始化完成（仅手写模式，无 LLM）/ "
            f"Ex_IDE initialized (hand-written only, no LLM)[/green]\n"
            f"  根目录 / Root: {layout['root']}\n"
            f"  故事线 / Stories: {layout['stories']} (投放 *.md 故事线)\n"
            f"  手写代码 / Hand-written: {layout['root'] / 'handwritten'} "
            f"(每个故事: <故事名>/main.gd + storyboard.json)\n"
            f"  代码 / Projects: {layout['projects']}\n"
            f"  TTS: {layout['tts']}\n"
            f"  成品 / Videos: {layout['videos']}"
        ),
    )


# ============================================================================
# ex-ide run 命令 / ex-ide run command
# ============================================================================

def ex_ide_run(
    root: str = typer.Option(
        None, "--root",
        help="Ex_IDE 根目录（默认 ./Ex_IDE）/ Ex_IDE root dir (default ./Ex_IDE)",
    ),
    story: str = typer.Option(
        None, "--story",
        help="只处理指定故事（文件名去扩展名）/ Process one story (filename stem)",
    ),
    duration: int = typer.Option(
        150, "--duration",
        help="目标视频时长秒 / Target video duration in seconds",
    ),
    resolution: str = typer.Option(
        "1080p", "-r", "--resolution",
        help="分辨率 720p|1080p|4k / Resolution",
    ),
    fps: int = typer.Option(
        30, "--fps",
        help="帧率 / Frame rate",
    ),
    voice: str = typer.Option(
        "zh-CN-YunjianNeural", "--voice",
        help="TTS 语音（默认男·浑厚，适合旁白/战争戏）/ TTS voice (default: deep male, ideal for narration & war scenes)",
    ),
    bgm: str = typer.Option(
        None, "--bgm",
        help="BGM 文件路径（默认自动挑选）/ BGM path (auto-picked by default)",
    ),
    bgm_volume: float = typer.Option(
        0.18, "--bgm-volume",
        help="BGM 音量 0.0-1.0 / BGM volume 0.0-1.0",
    ),
    dry_run: bool = typer.Option(
        False, "--dry-run",
        help="只生成代码不渲染 / Generate code only, no render",
    ),
    force: bool = typer.Option(
        False, "--force",
        help="已有成品也重新生成 / Regenerate even if video exists",
    ),
):
    """★ Ex_IDE 核心命令：手写故事 → 手写代码 → TTS → 成品视频 / Core: story → hand-written code → TTS → video

    中文：扫描 Ex_IDE/stories/*.md，逐个故事用手写代码（Ex_IDE/handwritten/
         <故事名>/main.gd + storyboard.json）执行渲染管线，全程不调用 LLM；
         缺少手写代码的故事会被跳过。产物归档到 Ex_IDE 对应子目录，
         并在 manifest.json 记录结果。
    English: Scans Ex_IDE/stories/*.md; renders each story with its
             hand-written code (Ex_IDE/handwritten/<story>/main.gd +
             storyboard.json) with zero LLM calls; stories missing
             hand-written code are skipped. Artifacts are archived into
             Ex_IDE sub-dirs and results recorded in manifest.json.
    """
    layout = _ex_layout(_ex_root(root))

    # 1. 前置校验 / Pre-checks
    if not layout["stories"].is_dir():
        echo_error(
            "Ex_IDE 未初始化，请先执行 / Ex_IDE not initialized, run first: g2v ex-ide init"
        )
        raise typer.Exit(code=1)
    if not layout["config"].exists():
        # 自动补建专属配置（幂等）/ Auto-create dedicated config (idempotent)
        _bootstrap_config(layout)

    stories = sorted(
        p for p in layout["stories"].glob("*.md")
        if not p.name.startswith("_")
    )
    if story:
        stories = [p for p in stories if p.stem == story]
        if not stories:
            echo_error(
                f"未找到故事线 / Storyline not found: {story} "
                f"（请放入 {layout['stories']}）"
            )
            raise typer.Exit(code=1)
    if not stories:
        echo_error(
            f"无故事线，请将 *.md 文件放入 / No storylines, put *.md files into: "
            f"{layout['stories']}"
        )
        raise typer.Exit(code=1)

    # 2. 解析 BGM / Resolve BGM
    bgm_path = bgm or _pick_bgm()
    render_options = json.loads(json.dumps(DEFAULT_RENDER_OPTIONS))  # 深拷贝 / deep copy
    render_options["tts"]["voice"] = voice
    if bgm_path and Path(bgm_path).exists():
        render_options["bgm"] = {"path": bgm_path, "volume": bgm_volume}

    # 3. 隔离管线目录：Godot 项目与原始输出直接落 Ex_IDE/build
    #    Isolate pipeline dirs: Godot projects & raw outputs land in Ex_IDE/build
    # 中文：先修复 macOS Godot headless 模态挂起（自愈，见函数注释），再通过
    #      环境变量重定向全局 projects/outputs 目录（嵌入式管线遵循这两个变量）
    # English: First apply the macOS Godot headless modal-hang self-heal (see
    #          function docstring), then redirect global projects/outputs dirs
    #          via env vars (embedded pipeline honors both)
    _fix_macos_godot_modal()
    build_projects = layout["build"] / "projects"
    build_outputs = layout["build"] / "outputs"
    build_projects.mkdir(parents=True, exist_ok=True)
    build_outputs.mkdir(parents=True, exist_ok=True)
    import os
    os.environ["G2V_PROJECTS_DIR"] = str(build_projects)
    os.environ["G2V_OUTPUTS_DIR"] = str(build_outputs)

    # 4. 逐故事执行 / Run per story
    manifest = _load_manifest(layout["manifest"])
    echo_info(
        f"[cyan]共 {len(stories)} 个故事待处理 / {len(stories)} story(ies) to process[/cyan]"
    )

    try:
        asyncio.run(_run_all_stories(
            layout, stories, manifest, {
                "duration": duration,
                "resolution": resolution,
                "fps": fps,
                "render_options": render_options,
                "dry_run": dry_run,
                "force": force,
                "bgm_path": bgm_path,
            },
        ))
    except Exception as e:  # noqa: BLE001 - CLI 统一报错 / unified CLI error
        echo_error(f"Ex_IDE 运行失败 / Ex_IDE run failed: {e}")
        raise typer.Exit(code=1)


async def _run_all_stories(
    layout: dict[str, Path],
    stories: list[Path],
    manifest: dict,
    opts: dict,
) -> None:
    """串行处理所有故事线 / Process all storylines sequentially

    中文：每个故事独立调用一次完整管线；单个失败不中断后续故事。
    English: Runs the full pipeline once per story; one failure doesn't
             abort the remaining stories.
    """
    # 嵌入式客户端使用 Ex_IDE 专属配置 / Embedded client uses Ex_IDE dedicated config
    client = EmbeddedClient(config_path=str(layout["config"]))
    results: list[dict] = []

    try:
        for idx, story_path in enumerate(stories, 1):
            stem = story_path.stem
            echo_info(
                f"[cyan]({idx}/{len(stories)}) 处理故事 / Processing story: {stem}[/cyan]"
            )

            # 已有成品且未 --force 则跳过 / Skip if video exists and no --force
            final_video = layout["videos"] / f"{stem}.mp4"
            if final_video.exists() and not opts["force"]:
                echo_info(
                    f"  [yellow]成品已存在，跳过（--force 重新生成）/ "
                    f"Video exists, skipped (--force to regenerate): {final_video}[/yellow]"
                )
                results.append({"story": stem, "status": "skipped"})
                continue

            # 手写代码模式（Ex_IDE 唯一模式）/ Hand-written code mode (Ex_IDE's ONLY mode)
            # 中文：Ex_IDE 不使用任何 LLM。每个故事必须在
            #      Ex_IDE/handwritten/<故事名>/ 下提供 main.gd + storyboard.json
            #      （可选 main.tscn）；缺少手写代码的故事直接跳过并提示。
            #      main.gd 为完整电影时间线（运镜/转场/角色动画），
            #      storyboard.json 为 Content Graph JSON（含每场旁白，
            #      供 TTS 与字幕使用）。
            # English: Ex_IDE never uses any LLM. Each story MUST provide
            #          main.gd + storyboard.json (optional main.tscn) under
            #          Ex_IDE/handwritten/<story>/; stories missing hand-written
            #          code are skipped with a hint. main.gd is the full
            #          cinematic timeline (camera moves / transitions /
            #          character animation); storyboard.json is a Content Graph
            #          JSON with per-scene narration for TTS & subtitles.
            hw_dir = layout["root"] / "handwritten" / stem
            hw_main = hw_dir / "main.gd"
            hw_board = hw_dir / "storyboard.json"
            if not (hw_main.exists() and hw_board.exists()):
                echo_error(
                    f"  [yellow]跳过 / Skipped: {stem} — "
                    f"缺少手写代码（Ex_IDE 不使用 LLM），请在 / missing hand-written "
                    f"code (Ex_IDE uses no LLM), create: {hw_dir}/ "
                    f"(main.gd + storyboard.json)[/yellow]"
                )
                results.append({
                    "story": stem,
                    "status": "skipped",
                    "reason": "缺少手写代码 / missing hand-written code",
                })
                continue

            hw_files: dict[str, str] = {"res://scripts/main.gd": hw_main.read_text(encoding="utf-8")}
            hw_scene = hw_dir / "main.tscn"
            if hw_scene.exists():
                # 中文：可选的手写主场景文件，免注入自动生成 / optional hand-written main scene
                hw_files["res://scenes/main.tscn"] = hw_scene.read_text(encoding="utf-8")
            hw_graph = json.loads(hw_board.read_text(encoding="utf-8"))
            echo_info(
                f"  [magenta]手写代码模式（无 LLM）/ Hand-written code mode (no LLM): {hw_dir}[/magenta]"
            )

            request = GenerateRequest(
                prompt=HANDWRITTEN_PROMPT_PLACEHOLDER,
                output_modes=["video"],
                output_dir=str(layout["videos"]),
                resolution=opts["resolution"],
                fps=opts["fps"],
                duration=opts["duration"],
                name=stem,
                story=None,  # 旁白来自 storyboard.json / narration comes from storyboard.json
                dimension="3d",
                dry_run=opts["dry_run"],
                render_options=opts["render_options"],
            )

            start = time.time()
            try:
                result = await client.generate(
                    request,
                    handwritten_files=hw_files,
                    handwritten_graph=hw_graph,
                )
                elapsed = time.time() - start

                # 归档产物 / Archive artifacts
                record = _archive_artifacts(layout, stem, result)
                record.update({
                    "story": stem,
                    "status": "done",
                    "cost_cny": result.cost_cny,
                    "tokens": result.tokens,
                    "elapsed_seconds": round(elapsed, 1),
                    "generated_at": datetime.now().isoformat(),
                })
                manifest[stem] = record
                _save_manifest(layout["manifest"], manifest)
                results.append(record)

                # 中文：区分三种结果：成品视频 / dry-run 仅代码 / 视频生成失败
                # English: Distinguish three outcomes: final video / dry-run code only / video failure
                if record.get("video"):
                    video_msg = record["video"]
                elif opts["dry_run"]:
                    video_msg = "仅代码（dry-run）/ code only (dry-run)"
                else:
                    video_msg = "视频未生成（查看日志）/ video not produced (check log)"
                echo_success(
                    f"故事完成 / Story done: {stem} → {video_msg} "
                    f"(¥{result.cost_cny:.4f}, {elapsed:.1f}s)"
                )
            except Exception as e:  # noqa: BLE001 - 单故事失败继续 / per-story failure continues
                echo_error(f"故事失败 / Story failed: {stem}: {e}")
                manifest[stem] = {
                    "story": stem,
                    "status": "failed",
                    "error": str(e),
                    "generated_at": datetime.now().isoformat(),
                }
                _save_manifest(layout["manifest"], manifest)
                results.append({"story": stem, "status": "failed", "error": str(e)})
    finally:
        await client.aclose()

    # 汇总 / Summary
    done = sum(1 for r in results if r.get("status") == "done")
    skipped = sum(1 for r in results if r.get("status") == "skipped")
    failed = sum(1 for r in results if r.get("status") == "failed")
    total_cost = sum(float(r.get("cost_cny", 0)) for r in results)
    echo(
        {"done": done, "skipped": skipped, "failed": failed, "total_cost_cny": total_cost},
        message=(
            f"[green]✓ Ex_IDE 批次完成 / Ex_IDE batch complete[/green]\n"
            f"  成功 / Done: {done}  跳过 / Skipped: {skipped}  失败 / Failed: {failed}\n"
            f"  成本 / Cost: ¥{total_cost:.4f}\n"
            f"  成品目录 / Videos: {layout['videos']}"
        ),
    )


def _archive_artifacts(
    layout: dict[str, Path],
    stem: str,
    result,
) -> dict:
    """归档单故事产物到 Ex_IDE 目录 / Archive one story's artifacts into Ex_IDE

    中文：将 build/ 下的管线产物整理到规范位置：
         - build/outputs/<render_id>/video.mp4 → videos/<stem>.mp4
         - build/outputs/<render_id>/ 其余文件（TTS/字幕等）→ tts/<stem>/
         - build/projects/<render_id>/ → projects/<stem>/（替换旧目录）
    English: Normalizes pipeline artifacts from build/ into canonical places:
             - build/outputs/<render_id>/video.mp4 → videos/<stem>.mp4
             - remaining files (TTS/subtitles) → tts/<stem>/
             - build/projects/<render_id>/ → projects/<stem>/ (replaces old)
    """
    import os
    record: dict = {"render_id": result.render_id}

    raw_out = Path(os.environ["G2V_OUTPUTS_DIR"]) / result.render_id
    raw_proj = Path(os.environ["G2V_PROJECTS_DIR"]) / result.render_id

    # 1. 成品视频 → videos/<stem>.mp4 / Final video → videos/<stem>.mp4
    if result.video_path and Path(result.video_path).exists():
        final_video = layout["videos"] / f"{stem}.mp4"
        shutil.copy2(result.video_path, final_video)
        record["video"] = str(final_video)

    # 2. TTS / 字幕等中间产物 → tts/<stem>/ / TTS & subtitles → tts/<stem>/
    if raw_out.is_dir():
        tts_dir = layout["tts"] / stem
        if tts_dir.exists():
            shutil.rmtree(tts_dir)
        tts_dir.mkdir(parents=True, exist_ok=True)
        for f in raw_out.iterdir():
            # raw.avi 太大不入档；video.mp4 已复制到 videos/ / Skip huge raw.avi & final mp4
            if f.name in ("raw.avi", "video.mp4"):
                continue
            shutil.copy2(f, tts_dir / f.name)
        record["tts_dir"] = str(tts_dir)

    # 3. Godot 代码项目 → projects/<stem>/ / Code project → projects/<stem>/
    if raw_proj.is_dir():
        proj_dir = layout["projects"] / stem
        if proj_dir.exists():
            shutil.rmtree(proj_dir)
        shutil.copytree(raw_proj, proj_dir)
        record["project_dir"] = str(proj_dir)

    return record


def _bootstrap_config(layout: dict[str, Path]) -> None:
    """补建专属配置（不建目录，仅配置）/ Bootstrap dedicated config (config only)

    中文：ex-ide run 发现配置缺失时的自动补救，等价于 ex-ide init 的配置部分。
         仅复制 render/tts/i18n 段，不含 llm（Ex_IDE 不使用 LLM）。
    English: Auto-remedy when ex-ide run finds the config missing; equivalent
             to the config part of ex-ide init. Copies only render/tts/i18n
             sections — no llm (Ex_IDE uses no LLM).
    """
    project_cfg_path = Path(__file__).resolve().parents[2] / "config.json"
    config_data: dict = {}
    if project_cfg_path.exists():
        try:
            raw = json.loads(project_cfg_path.read_text(encoding="utf-8"))
            config_data = {
                k: raw[k] for k in ("render", "tts", "i18n") if k in raw
            }
        except (json.JSONDecodeError, OSError):
            pass
    layout["config"].write_text(
        json.dumps(config_data, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    echo_info(f"[dim]已自动创建专属配置（仅 render/tts，无 LLM）/ Auto-created dedicated config (render/tts only, no LLM): {layout['config']}[/dim]")


# ============================================================================
# ex-ide list 命令 / ex-ide list command
# ============================================================================

def ex_ide_list(
    root: str = typer.Option(
        None, "--root",
        help="Ex_IDE 根目录（默认 ./Ex_IDE）/ Ex_IDE root dir (default ./Ex_IDE)",
    ),
):
    """查看故事线与产物状态 / List storylines and artifact status

    中文：显示每个故事的手写代码、代码项目、TTS、成品视频是否已生成，
         以及最近一次生成的成本与时间。
    English: Shows per-story status of hand-written code, code project, TTS,
             final video, plus latest generation cost and time.
    """
    from .utils import print_table

    layout = _ex_layout(_ex_root(root))
    if not layout["root"].is_dir():
        echo_error("Ex_IDE 不存在，请先执行 / Ex_IDE missing, run first: g2v ex-ide init")
        raise typer.Exit(code=1)

    manifest = _load_manifest(layout["manifest"])
    stories = sorted(layout["stories"].glob("*.md")) if layout["stories"].is_dir() else []

    rows: list[list] = []
    for s in stories:
        rec = manifest.get(s.stem, {})
        hw_dir = layout["root"] / "handwritten" / s.stem
        has_hw = (hw_dir / "main.gd").exists() and (hw_dir / "storyboard.json").exists()
        has_code = (layout["projects"] / s.stem).is_dir()
        has_tts = (layout["tts"] / s.stem).is_dir()
        video = layout["videos"] / f"{s.stem}.mp4"
        status = "✓" if video.exists() else (rec.get("status") or "未生成 / pending")
        cost = f"¥{rec.get('cost_cny', 0):.4f}" if rec else "-"
        rows.append([
            s.stem,
            "✓" if has_hw else "✗",
            "✓" if has_code else "✗",
            "✓" if has_tts else "✗",
            "✓" if video.exists() else "✗",
            status,
            cost,
        ])

    if not rows:
        echo_info(
            f"[yellow]暂无故事线，请将 *.md 文件放入 / No storylines yet, put *.md into: "
            f"{layout['stories']}[/yellow]"
        )
        return

    print_table(
        "Ex_IDE 故事线状态（仅手写模式，无 LLM）/ Ex_IDE Story Status (hand-written only, no LLM)",
        columns=[
            "故事 / Story",
            "手写 / Handwritten",
            "代码 / Code",
            "TTS",
            "视频 / Video",
            "状态 / Status",
            "成本 / Cost",
        ],
        rows=rows,
    )
