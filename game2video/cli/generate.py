"""
game2video.cli.generate - generate / batch 命令 / generate & batch commands

核心生成命令，调用 SDK 生成视频/游戏。
Core generation commands, calling SDK to generate video/game.

用法 / Usage:
    g2v generate "太阳系" -t education/solar_system
    g2v generate "solar system" --video-only --format json
    g2v batch -i prompts.txt -o ./outputs/ --concurrency 2
"""

import asyncio
import json
import sys
import time
from pathlib import Path
from typing import Optional

import typer

from ..models import GenerateRequest
from ..exceptions import Game2VideoError
from .utils import (
    create_client, echo, echo_error, echo_progress,
    echo_info, handle_error, confirm,
)


# ============================================================================
# generate 命令 / generate command
# ============================================================================

def generate(
    prompt: Optional[str] = typer.Argument(
        None,
        help="需求描述（自然语言）/ Requirement description (natural language)",
    ),
    prompt_opt: Optional[str] = typer.Option(
        None, "-p", "--prompt",
        help="需求描述（与位置参数二选一）/ Requirement (alternative to positional arg)",
    ),
    stdin: bool = typer.Option(
        False, "--stdin",
        help="从标准输入读取 prompt / Read prompt from stdin",
    ),
    template: str = typer.Option(
        None, "-t", "--template",
        help="场景模板 ID（如 education/solar_system）/ Scene template ID",
    ),
    output: str = typer.Option(
        "./outputs/", "-o", "--output",
        help="输出目录 / Output directory",
    ),
    modes: str = typer.Option(
        "video,game", "--modes",
        help="输出模式，逗号分隔 / Output modes, comma-separated",
    ),
    video_only: bool = typer.Option(
        False, "--video-only",
        help="仅输出视频 / Video output only",
    ),
    game_only: bool = typer.Option(
        False, "--game-only",
        help="仅输出游戏 / Game output only",
    ),
    resolution: str = typer.Option(
        "1080p", "-r", "--resolution",
        help="分辨率 720p|1080p|4k / Resolution",
    ),
    fps: int = typer.Option(
        30, "--fps",
        help="帧率 / Frame rate",
    ),
    duration: Optional[int] = typer.Option(
        None, "--duration",
        help="目标时长秒（可选）/ Target duration in seconds (optional)",
    ),
    name: Optional[str] = typer.Option(
        None, "--name",
        help="项目名称 / Project name",
    ),
    story: str = typer.Option(
        None, "--story",
        help="故事线（覆盖 prompt 中的故事）/ Storyline (overrides prompt story)",
    ),
    dimension: str = typer.Option(
        "3d", "--dimension",
        help="维度 2d|3d / Dimension 2d|3d",
    ),
    batch_count: int = typer.Option(
        1, "--batch-count",
        help="批量生成版本数 1-5 / Batch variant count 1-5",
    ),
    llm_roles: str = typer.Option(
        None, "--llm-roles",
        help='LLM 角色映射 JSON，如 \'{"engine_code":"glm"}\' / LLM role mapping JSON',
    ),
    skill_config: str = typer.Option(
        None, "--skill-config",
        help="技能配置 JSON / Skill config JSON",
    ),
    asset_config: str = typer.Option(
        None, "--asset-config",
        help="资产配置 JSON / Asset config JSON",
    ),
    render_options: str = typer.Option(
        None, "--render-options",
        help="渲染选项 JSON（TTS/字幕/BGM/CRF）/ Render options JSON",
    ),
    async_mode: bool = typer.Option(
        False, "--async", "--no-wait",
        help="异步模式，立即返回 job_id / Async mode, return job_id immediately",
    ),
    stream: bool = typer.Option(
        False, "--stream",
        help="实时输出进度到 stderr / Stream progress to stderr",
    ),
    dry_run: bool = typer.Option(
        False, "--dry-run",
        help="只生成代码不渲染 / Generate code only, no render",
    ),
    yes: bool = typer.Option(
        False, "--yes", "-y",
        help="跳过确认提示 / Skip confirmation",
    ),
):
    """★ 生成视频/游戏（核心命令）/ Generate video/game (core command)

    根据自然语言需求描述，AI 生成 Godot 代码并输出视频和/或游戏。
    Based on natural language requirement, AI generates Godot code
    and outputs video and/or game.

    示例 / Examples:

        # 基本用法 / Basic
        g2v generate "生成太阳系行星运行科普视频"

        # 指定模板 / With template
        g2v generate "智能手表介绍" -t marketing/product_showcase -o ./marketing/

        # 仅视频，JSON 输出 / Video only, JSON output
        g2v generate "Q3销售数据" --video-only --format json | jq .video_path

        # 从 stdin 读取 / From stdin
        echo "生日祝福" | g2v generate --stdin -t festival/birthday_card

        # 流式进度 / Stream progress
        g2v generate "太阳系" --stream
    """
    # 解析 prompt / Resolve prompt
    final_prompt = _resolve_prompt(prompt, prompt_opt, stdin)
    if not final_prompt:
        echo_error("未提供需求描述 / No prompt provided")
        raise typer.Exit(code=1)

    # 解析输出模式 / Resolve output modes
    output_modes = _resolve_modes(modes, video_only, game_only)

    # 解析 JSON 选项 / Parse JSON options
    llm_roles_dict = _parse_json_opt(llm_roles, "llm-roles")
    skill_config_dict = _parse_json_opt(skill_config, "skill-config")
    asset_config_dict = _parse_json_opt(asset_config, "asset-config")
    render_options_dict = _parse_json_opt(render_options, "render-options")

    # 校验 batch_count 范围 / Validate batch_count range
    if batch_count < 1 or batch_count > 5:
        echo_error("batch-count 必须在 1-5 之间 / batch-count must be between 1 and 5")
        raise typer.Exit(code=1)

    # 构建请求 / Build request
    request = GenerateRequest(
        prompt=final_prompt,
        template_id=template,
        output_modes=output_modes,
        output_dir=output,
        resolution=resolution,
        fps=fps,
        duration=duration,
        name=name,
        dry_run=dry_run,
        story=story,
        dimension=dimension,
        batch_count=batch_count,
        llm_roles=llm_roles_dict,
        skill_config=skill_config_dict,
        asset_config=asset_config_dict,
        render_options=render_options_dict,
    )

    # 创建客户端 / Create client
    client = create_client()

    # 确认提示（非交互式或 --yes 时跳过）/ Confirm (skip if --yes)
    if not yes and not dry_run:
        if not confirm(f"确认生成？模式={output_modes} 分辨率={resolution}", default=True):
            echo_info("[yellow]已取消 / Cancelled[/yellow]")
            raise typer.Exit(code=0)

    try:
        # 单一事件循环执行所有异步操作，避免多次 asyncio.run 破坏事件循环
        # Single event loop for all async ops, avoiding multiple asyncio.run calls
        # that would create separate event loops and break async resources.
        asyncio.run(_run_generate(client, request, stream, async_mode))
    except Game2VideoError as e:
        handle_error(e)
    except Exception as e:
        handle_error(e)


# ============================================================================
# batch 命令 / batch command
# ============================================================================

def batch(
    input_file: Optional[Path] = typer.Option(
        None, "-i", "--input",
        help="输入文件（每行一个 prompt，或 JSONL 格式）/ Input file",
    ),
    stdin: bool = typer.Option(
        False, "--stdin",
        help="从 stdin 读取（每行一个 prompt）/ Read from stdin",
    ),
    output_dir: Path = typer.Option(
        Path("./batch_outputs/"), "-o", "--output-dir",
        help="输出目录 / Output directory",
    ),
    template: str = typer.Option(
        None, "-t", "--template",
        help="所有任务用同一模板（可选）/ Same template for all tasks",
    ),
    concurrency: int = typer.Option(
        1, "-c", "--concurrency",
        help="并发数（单机建议 1-2）/ Concurrency (1-2 recommended for single machine)",
    ),
    continue_on_error: bool = typer.Option(
        False, "--continue-on-error",
        help="单个失败不中断整批 / Continue on error",
    ),
    max_retries: int = typer.Option(
        2, "--max-retries",
        help="单任务最大重试 / Max retries per task",
    ),
    delay: float = typer.Option(
        0.0, "--delay",
        help="任务间隔秒（避免 LLM 限流）/ Delay between tasks (avoid rate limit)",
    ),
    report: Optional[Path] = typer.Option(
        None, "--report",
        help="生成批处理报告 / Generate batch report",
    ),
):
    """★ 批量生成 / Batch generation

    从文件或 stdin 读取多个 prompt，批量生成视频/游戏。
    Reads multiple prompts from file or stdin, batch generates video/game.

    输入格式 / Input formats:
        纯文本：每行一个 prompt / Plain text: one prompt per line
        JSONL：每行一个任务 {"prompt": "...", "template": "...", "name": "..."}

    示例 / Examples:
        g2v batch -i prompts.txt -o ./outputs/ -c 2
        g2v batch -i tasks.jsonl --report report.json --continue-on-error
        cat prompts.txt | g2v batch --stdin -o ./outputs/
    """
    # 读取任务 / Read tasks
    tasks = _read_batch_tasks(input_file, stdin)
    if not tasks:
        echo_error("无任务可执行 / No tasks to execute")
        raise typer.Exit(code=1)

    echo_info(f"[cyan]共 {len(tasks)} 个任务，并发 {concurrency}[/cyan]")

    # 执行批处理 / Execute batch
    # 单一事件循环执行所有异步任务 / Single event loop for all async tasks
    # --continue-on-error: 单个失败不中断整批；默认（关闭）首个失败即中断
    # --continue-on-error: single failure doesn't abort; default (off) aborts on first failure
    results = asyncio.run(_run_batch(
        tasks, output_dir, template, concurrency,
        continue_on_error, max_retries, delay,
    ))

    # 输出报告 / Output report
    _output_batch_report(results, report)

    # 统计 / Statistics
    success = sum(1 for r in results if r.get("success"))
    failed = len(results) - success
    total_cost = sum(r.get("cost_cny", 0) for r in results)

    echo(
        {"total": len(results), "success": success, "failed": failed,
         "total_cost_cny": total_cost},
        message=(
            f"[green]✓ 批处理完成 / Batch complete[/green]\n"
            f"  成功 / Success: {success}\n"
            f"  失败 / Failed: {failed}\n"
            f"  总成本 / Total cost: ¥{total_cost:.4f}"
        ),
    )


# ============================================================================
# 内部辅助函数 / Internal Helpers
# ============================================================================

def _resolve_prompt(
    positional: str | None,
    opt: str | None,
    use_stdin: bool,
) -> str:
    """解析 prompt 来源 / Resolve prompt source"""
    if use_stdin:
        return sys.stdin.read().strip()
    return (positional or opt or "").strip()


def _resolve_modes(modes: str, video_only: bool, game_only: bool) -> list[str]:
    """解析输出模式 / Resolve output modes"""
    if video_only:
        return ["video"]
    if game_only:
        return ["game"]
    return [m.strip() for m in modes.split(",") if m.strip()]


def _parse_json_opt(value: str | None, name: str) -> dict | None:
    """解析命令行 JSON 选项 / Parse a command-line JSON option

    中文：若 value 为 None 返回 None；若解析失败，输出友好错误并退出。
    English: Returns None if value is None; on parse failure, prints a friendly
             error and exits.
    """
    if not value:
        return None
    try:
        parsed = json.loads(value)
    except json.JSONDecodeError as e:
        echo_error(
            f"--{name} JSON 解析失败 / --{name} JSON parse failed",
            detail=f"{e}",
        )
        raise typer.Exit(code=1)
    if not isinstance(parsed, dict):
        echo_error(
            f"--{name} 必须是 JSON 对象 / --{name} must be a JSON object",
            detail=f"got: {value[:80]}",
        )
        raise typer.Exit(code=1)
    return parsed


async def _run_generate(
    client,
    request: GenerateRequest,
    stream: bool,
    async_mode: bool,
) -> None:
    """在单一事件循环中执行生成任务 / Run generation in a single event loop

    中文：统一处理流式/异步/同步三种模式，确保 client.aclose() 在同一事件循环内执行，
         避免多次 asyncio.run() 创建多个事件循环导致资源破坏。
    English: Unifies stream/async/sync modes, ensuring client.aclose() runs in the
             same event loop, avoiding multiple asyncio.run() calls that break resources.
    """
    # 记录开始时间用于计算耗时 / Record start time for duration calculation
    start_time = time.time()
    try:
        if stream:
            # 流式模式 / Stream mode
            async for event in client.generate_stream(request):
                echo_progress(event.stage, event.progress, event.message)
        elif async_mode:
            # 异步模式 / Async mode
            job_id = await client.generate_async(request)
            echo({"job_id": job_id, "status": "queued"},
                 message=f"[cyan]已提交任务 / Job submitted: {job_id}[/cyan]")
        else:
            # 同步模式（默认）/ Sync mode (default)
            if request.batch_count and request.batch_count > 1:
                # 批量生成：循环调用 batch_count 次 / Batch: loop batch_count times
                render_ids: list[str] = []
                total_cost = 0.0
                tokens_in = 0
                tokens_out = 0
                for i in range(request.batch_count):
                    echo_info(
                        f"[cyan]生成第 {i+1}/{request.batch_count} 个版本... / "
                        f"Generating variant {i+1}/{request.batch_count}...[/cyan]"
                    )
                    result = await client.generate(request)
                    render_ids.append(result.render_id)
                    total_cost += result.cost_cny
                    tokens_in += result.tokens.get("input", 0)
                    tokens_out += result.tokens.get("output", 0)
                duration = time.time() - start_time
                echo(
                    {
                        "batch_count": len(render_ids),
                        "render_ids": render_ids,
                        "total_cost_cny": total_cost,
                        "tokens": {"input": tokens_in, "output": tokens_out},
                        "duration_seconds": duration,
                    },
                    message=(
                        f"[green]✓ 批量生成完成 / Batch generation complete[/green]\n"
                        f"  版本数 / Versions: {len(render_ids)}\n"
                        f"  render_ids: {render_ids}\n"
                        f"  总成本 / Total cost: ¥{total_cost:.4f}\n"
                        f"  耗时 / Duration: {duration:.1f}s"
                    ),
                )
            else:
                # 单次生成 / Single generation
                echo_info(f"[cyan]开始生成 / Starting generation...[/cyan]")
                result = await client.generate(request)
                # 正确记录耗时（之前 duration_seconds 永远为 0）/ Record duration correctly
                result.duration_seconds = time.time() - start_time
                # 输出结果 / Output result
                echo(
                    result,
                    message=(
                        f"[green]✓ 生成完成 / Generation complete[/green]\n"
                        f"  项目 / Project: {result.project_id}\n"
                        f"  视频 / Video: {result.video_path or '未生成 / N/A'}\n"
                        f"  游戏 / Game: {result.game_path or '未生成 / N/A'}\n"
                        f"  成本 / Cost: ¥{result.cost_cny:.4f}\n"
                        f"  耗时 / Duration: {result.duration_seconds:.1f}s"
                    ),
                )
    finally:
        # 同一事件循环内释放资源 / Release resources in the same loop
        await client.aclose()


def _read_batch_tasks(input_file: Path | None, use_stdin: bool) -> list[dict]:
    """读取批处理任务列表 / Read batch task list

    Returns:
        任务列表 [{"prompt": "...", "template": "...", "name": "..."}, ...]
    """
    if use_stdin:
        content = sys.stdin.read()
    elif input_file:
        content = Path(input_file).read_text(encoding="utf-8")
    else:
        return []

    tasks: list[dict] = []
    for line in content.strip().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        # 尝试解析 JSONL / Try parsing as JSONL
        if line.startswith("{"):
            try:
                tasks.append(json.loads(line))
                continue
            except json.JSONDecodeError:
                pass
        # 纯文本 prompt / Plain text prompt
        tasks.append({"prompt": line})

    return tasks


async def _run_batch(
    tasks: list[dict],
    output_dir: Path,
    template: str | None,
    concurrency: int,
    continue_on_error: bool,
    max_retries: int,
    delay: float,
) -> list[dict]:
    """执行批处理 / Execute batch processing

    使用信号量控制并发。Uses semaphore to control concurrency.
    """
    sem = asyncio.Semaphore(concurrency)
    results: list[dict] = []

    async def _run_one(task: dict, idx: int) -> dict:
        prompt = task["prompt"]
        tpl = task.get("template", template)
        name = task.get("name", f"task_{idx}")
        # 记录单任务开始时间 / Record per-task start time
        task_start = time.time()

        async with sem:
            # 重试循环 / Retry loop
            for attempt in range(max_retries + 1):
                try:
                    client = create_client()
                    try:
                        request = GenerateRequest(
                            prompt=prompt,
                            template_id=tpl,
                            name=name,
                            output_dir=str(output_dir),
                        )
                        result = await client.generate(request)
                        return {
                            "index": idx,
                            "name": name,
                            "prompt": prompt,
                            "success": True,
                            "video_path": result.video_path,
                            "game_path": result.game_path,
                            "cost_cny": result.cost_cny,
                            "attempts": attempt + 1,
                            "duration_seconds": round(time.time() - task_start, 2),
                        }
                    finally:
                        await client.aclose()
                except Exception as e:
                    if attempt < max_retries:
                        echo_info(f"[yellow]任务 {name} 第 {attempt+1} 次失败，重试... / "
                                  f"Task {name} attempt {attempt+1} failed, retrying...[/yellow]")
                        await asyncio.sleep(delay)
                    else:
                        return {
                            "index": idx,
                            "name": name,
                            "prompt": prompt,
                            "success": False,
                            "error": str(e),
                            "attempts": attempt + 1,
                            "duration_seconds": round(time.time() - task_start, 2),
                        }

            return {"index": idx, "name": name, "success": False,
                    "error": "unreachable",
                    "duration_seconds": round(time.time() - task_start, 2)}

    # 并发执行 / Execute concurrently
    # 显式创建 Task 以便在严格模式下可取消剩余任务 / Create explicit Tasks for cancellation
    pending = [asyncio.ensure_future(_run_one(t, i)) for i, t in enumerate(tasks)]
    if continue_on_error:
        # 容错模式：单个失败不中断，收集全部结果（含失败）
        # Tolerant mode: single failure doesn't abort, collect all results (incl. failures)
        for fut in asyncio.as_completed(pending):
            result = await fut
            results.append(result)
            status = "[green]✓[/green]" if result["success"] else "[red]✗[/red]"
            echo_info(f"{status} [{result['index']+1}/{len(tasks)}] {result['name']}")
    else:
        # 严格模式：首个失败即中断整批，取消尚未完成的任务
        # Strict mode: abort the whole batch on first failure, cancel pending tasks
        for fut in asyncio.as_completed(pending):
            result = await fut
            results.append(result)
            status = "[green]✓[/green]" if result["success"] else "[red]✗[/red]"
            echo_info(f"{status} [{result['index']+1}/{len(tasks)}] {result['name']}")
            if not result["success"]:
                # 取消尚未完成的任务 / Cancel remaining pending tasks
                for t in pending:
                    if not t.done():
                        t.cancel()
                # 等待取消完成，吞掉 CancelledError / Await cancellation, swallow CancelledError
                await asyncio.gather(*pending, return_exceptions=True)
                echo_info("[yellow]任务失败，已中断整批 / "
                          "Task failed, batch aborted "
                          "(use --continue-on-error to continue)[/yellow]")
                break

    # 按索引排序 / Sort by index
    results.sort(key=lambda r: r["index"])

    return results


def _output_batch_report(results: list[dict], report_path: Path | None) -> None:
    """输出批处理报告 / Output batch report"""
    if not report_path:
        return
    report_path = Path(report_path)
    report_path.parent.mkdir(parents=True, exist_ok=True)
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(results, f, ensure_ascii=False, indent=2)
    echo_info(f"[dim]报告已保存 / Report saved: {report_path}[/dim]")
