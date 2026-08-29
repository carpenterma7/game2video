"""
core_engine.services.repair_loop - 自动修复闭环 / Auto-Repair Loop

中文：渲染失败时自动回传 LLM 修复代码，最多 N 轮。
     组合 Agent（修复）+ GodotRunner（测试）+ error_parser（错误结构化）。
English: Auto-sends failed code back to LLM for repair, up to N rounds.
         Combines Agent (repair) + GodotRunner (test) + error_parser (structure errors).

流程 / Flow:
    写入文件 → 导入项目 → 检查场景 →
    成功？→ 返回 / 失败 → 解析错误 → LLM 修复 → 下一轮
"""

import logging
from typing import Any

from ..schemas.content_graph import ContentGraph
from .agent import Agent
from .error_parser import parse_godot_errors, format_errors_for_llm
from .godot_runner import GodotRunner

logger = logging.getLogger(__name__)


# ============================================================================
# RepairLoop / 修复闭环
# ============================================================================

class RepairLoop:
    """自动修复闭环 / Auto-Repair Loop

    中文：运行 Godot 检查场景，失败则解析错误、调 LLM 修复，最多 max_attempts 轮。
    English: Runs Godot scene check, on failure parses errors, calls LLM to repair,
             up to max_attempts rounds.

    Usage:
        loop = RepairLoop(agent, runner)
        result = await loop.run_with_repair(project_path, files, scene, graph)
        # result = {success, attempts, files, errors}
    """

    def __init__(
        self,
        agent: Agent,
        runner: GodotRunner,
        max_attempts: int = 3,
    ):
        """初始化 / Initialize

        Args:
            agent: Agent 实例（用于 repair）/ Agent instance
            runner: GodotRunner 实例（用于测试）/ GodotRunner instance
            max_attempts: 最大修复轮数（默认3）/ Max repair rounds (default 3)
        """
        self.agent = agent
        self.runner = runner
        self.max_attempts = max_attempts

    async def run_with_repair(
        self,
        project_path: str,
        files: dict[str, str],
        test_scene: str = "res://scenes/main.tscn",
        graph: ContentGraph | None = None,
        dimension: str = "3d",
    ) -> dict[str, Any]:
        """运行测试，失败则修复，最多 max_attempts 轮

        Run tests, repair on failure, up to max_attempts rounds.

        Args:
            project_path: Godot 项目目录 / Godot project directory
            files: 代码文件 {res://path: code} / Code files
            test_scene: 测试场景路径（初始值，实际由 ensure_main_scene 动态确定）
                        Test scene path (initial value; actual determined by ensure_main_scene)
            graph: 关联的 Content Graph（修复上下文）/ Associated ContentGraph
            dimension: 维度 "2d"/"3d"，用于创建默认场景 / Dimension for default scene creation

        Returns:
            {
                "success": bool,           # 是否最终成功 / final success
                "attempts": int,           # 尝试次数 / attempt count
                "files": dict,             # 最终代码文件 / final files
                "errors": list,            # 最后一轮的错误 / last round errors
                "no_progress": bool,       # 是否因无进展提前退出 / exited early due to no progress
            }
        """
        current_files = dict(files)
        last_errors: list[dict] = []
        # 上一轮错误签名，用于无进展检测 / Previous error signature for no-progress detection
        prev_signature: frozenset | None = None
        no_progress = False
        attempt = 0

        for attempt in range(1, self.max_attempts + 1):
            logger.info(f"修复闭环第 {attempt}/{self.max_attempts} 轮 / Repair round {attempt}/{self.max_attempts}")

            # 1. 写入文件到项目（异常兜底，避免写入失败直接崩溃）
            #    Write files to project (wrapped to avoid crash on write failure)
            try:
                await self.runner.write_project_files(project_path, current_files)
            except Exception as e:
                logger.error(f"写入项目文件失败 / Failed to write project files: {e}")
                last_errors = [{
                    "file": None, "line": None, "type": "runtime",
                    "message": f"写入项目文件失败 / Failed to write project files: {e}",
                    "severity": "error",
                }]
                # 写入失败仍尝试修复（可能 LLM 能修正路径等问题）/ Attempt repair anyway
                if attempt < self.max_attempts:
                    current_files = await self._repair(current_files, last_errors, graph, project_path)
                continue

            # 1.5 确保有可用的主场景文件 / Ensure a usable main scene exists
            # 中文：LLM 可能将 .tscn 放在不同位置，或只生成 .gd 不生成 .tscn。
            #      ensure_main_scene 扫描 .tscn/.gd 文件，更新 project.godot 的 main_scene，
            #      并返回实际应测试的场景路径。
            # English: LLM may place .tscn in different locations or only generate .gd.
            #          ensure_main_scene scans .tscn/.gd files, updates project.godot's
            #          main_scene, and returns the actual scene path to test.
            try:
                actual_scene = await self.runner.ensure_main_scene(project_path, dimension)
                test_scene = actual_scene  # 用实际场景路径测试 / Test with actual scene path
            except Exception as e:
                logger.warning(f"ensure_main_scene 失败，使用默认路径 / ensure_main_scene failed, using default: {e}")
                continue

            # 2. 导入项目（生成 .import）/ Import project
            try:
                await self.runner.import_project(project_path)
            except RuntimeError as e:
                logger.warning(f"项目导入失败 / Project import failed: {e}")
                # 导入失败也继续尝试检查 / Continue to check even if import fails

            # 3. 检查场景 / Check scene
            try:
                result = await self.runner.check_scene(project_path, test_scene)
            except RuntimeError as e:
                # 超时等运行时错误 / Runtime error like timeout
                last_errors = [{"file": None, "line": None, "type": "runtime",
                                "message": str(e), "severity": "error"}]
                logger.warning(f"场景检查运行时错误 / Scene check runtime error: {e}")
                # 无进展检测 / No-progress detection
                if self._is_no_progress(last_errors, prev_signature):
                    no_progress = True
                    break
                prev_signature = self._error_signature(last_errors)
                # 尝试修复 / Attempt repair
                if attempt < self.max_attempts:
                    current_files = await self._repair(current_files, last_errors, graph, project_path)
                continue

            stderr = result.get("stderr", "")
            # stdout 暂未用于错误判断，保留以供调试 / stdout not used for error check, kept for debug
            _stdout = result.get("stdout", "")

            # 4. 判断是否成功 / Determine success
            errors = parse_godot_errors(stderr, include_warnings=False)
            last_errors = errors

            # 4.5 空场景检测 / Empty-scene detection
            # 中文：脚本无任何错误但也没有任何 add_child——LLM 生成了"空时间线"
            #      （场景函数只有 await wait(...)），渲染出来是静止的天空。
            #      判为失败并反馈给 LLM 要求真正生成角色/资产。
            # English: No errors yet no add_child anywhere — the LLM produced an
            #          "empty timeline" (scene functions containing only
            #          await wait(...)), which renders as a frozen sky. Treat as
            #          failure and feed back so the LLM actually spawns content.
            if result["returncode"] == 0 and not errors:
                empty_err = self._detect_empty_scenes(current_files)
                if empty_err is not None:
                    logger.warning(
                        "脚本无错误但场景为空（无 add_child），要求 LLM 补全 / "
                        "No errors but scene is empty (no add_child), asking LLM to fill in"
                    )
                    errors = [empty_err]
                    last_errors = errors
                    if self._is_no_progress(errors, prev_signature):
                        no_progress = True
                        break
                    prev_signature = self._error_signature(errors)
                    if attempt < self.max_attempts:
                        current_files = await self._repair(
                            current_files, errors, graph, project_path,
                        )
                    continue

            if result["returncode"] == 0 and not errors:
                logger.info(f"第 {attempt} 轮修复成功 / Repair succeeded on round {attempt}")
                return {
                    "success": True,
                    "attempts": attempt,
                    "files": current_files,
                    "errors": [],
                }

            # 5. 无进展检测：连续两轮错误签名相同则提前退出 / No-progress: identical signature
            if self._is_no_progress(errors, prev_signature):
                logger.warning(
                    f"连续两轮错误签名相同，判定无进展，提前退出 / "
                    f"No progress: identical error signature two rounds in a row, exiting early"
                )
                no_progress = True
                break
            prev_signature = self._error_signature(errors)

            # 6. 失败则解析错误并修复 / Parse errors and repair on failure
            logger.info(
                f"第 {attempt} 轮发现 {len(errors)} 个错误，准备修复 / "
                f"Round {attempt}: {len(errors)} errors found, preparing repair"
            )
            if attempt < self.max_attempts:
                current_files = await self._repair(current_files, errors, graph, project_path)

        # 所有轮次均失败 / All rounds failed
        suffix = "（无进展退出）/ exited due to no progress" if no_progress else ""
        logger.warning(
            f"修复闭环失败，共尝试 {attempt} 轮 {suffix} / "
            f"Repair loop failed after {attempt} rounds {suffix}"
        )
        return {
            "success": False,
            "attempts": attempt,
            "files": current_files,
            "errors": last_errors,
            "no_progress": no_progress,
        }

    @staticmethod
    def _error_signature(errors: list[dict]) -> frozenset:
        """计算错误签名（file,line,message 集合）/ Compute error signature

        中文：用 (file, line, message) 元组集合作为签名，判断两轮错误是否相同。
        English: Uses a set of (file, line, message) tuples as signature to
                 compare errors across rounds.
        """
        return frozenset(
            (e.get("file"), e.get("line"), e.get("message")) for e in errors
        )

    @staticmethod
    def _is_no_progress(errors: list[dict], prev_signature: frozenset | None) -> bool:
        """判断是否无进展（与上一轮签名相同且非空）/ Check no-progress vs previous signature

        中文：仅当存在上一轮签名、且当前签名非空并与上一轮完全相同时判定无进展。
        English: No progress only when a previous signature exists, the current
                 signature is non-empty, and equals the previous one.
        """
        if prev_signature is None:
            return False
        cur = RepairLoop._error_signature(errors)
        # 空错误不视为"无进展"（空通常意味着成功，不应在此分支）/ Empty is not no-progress
        if not cur:
            return False
        return cur == prev_signature

    @staticmethod
    def _detect_empty_scenes(files: dict[str, str]) -> dict | None:
        """检测"空时间线"脚本 / Detect an "empty timeline" script

        中文：若所有 .gd 文件里没有一处 add_child（生成角色/资产/节点都
             离不开它），说明 LLM 只写了空壳函数（例如 func _scene_1():
             await wait(30.0)），画面将是静止背景。返回一个错误反馈供
             修复闭环使用；内容非空则返回 None。
        English: If no .gd file contains a single add_child (spawning
                 characters/assets/nodes all require it), the LLM wrote only
                 empty stubs (e.g. func _scene_1(): await wait(30.0)) and the
                 picture will be a frozen background. Returns an error dict
                 for the repair loop; returns None when content exists.
        """
        gd_contents = [
            c for path, c in files.items()
            if str(path).endswith(".gd")
        ]
        if not gd_contents:
            return None  # 无 .gd 文件交给正常错误路径处理 / no .gd → normal path
        for c in gd_contents:
            if "add_child" in c:
                return None  # 有实际内容 / has real content
        return {
            "file": "scripts/main.gd",
            "line": None,
            "type": "runtime",
            "message": (
                "脚本编译通过但场景完全为空：所有场景函数没有任何 add_child 调用，"
                "没有任何角色、资产或节点被生成，画面将是静止背景。"
                "请根据 Content Graph 的每个场景，用 preload(...).new() 创建"
                "代码素材实例（角色/武器/建筑），设置 position 后 add_child 到"
                "场景，并给出相机取景与动作编排。/ Scripts compile but the "
                "scene is completely empty: no add_child call anywhere, so no "
                "character, asset or node is ever spawned and the picture is a "
                "frozen background. For every scene in the Content Graph, "
                "instantiate code assets (characters/weapons/buildings) via "
                "preload(...).new(), set position, add_child them, and add "
                "camera framing and action choreography."
            ),
            "severity": "error",
        }

    async def _repair(
        self,
        files: dict[str, str],
        errors: list[dict],
        graph: ContentGraph | None,
        project_path: str | None = None,
    ) -> dict[str, str]:
        """调 Agent 修复代码 / Call Agent to repair code

        Args:
            files: 当前代码文件 / Current code files
            errors: 错误列表 / Error list
            graph: Content Graph 上下文 / ContentGraph context
            project_path: Godot 项目路径（用于列出可用素材）/ Godot project path
                (used to list available assets for the repair LLM)

        Returns:
            修复后的代码文件 / Repaired code files
        """
        error_log = format_errors_for_llm(errors)
        # 校验 error_log 非空：空日志或"无错误"占位时用默认提示，避免给 LLM 传空内容
        # Validate error_log non-empty: use default prompt when empty or placeholder
        if not error_log or not error_log.strip() or error_log.strip() == "无错误 / No errors":
            logger.warning(
                "错误日志为空，使用默认提示 / Empty error log, using default prompt"
            )
            error_log = (
                "未知错误，请检查 GDScript 语法 / "
                "Unknown error, please check GDScript syntax"
            )

        # ------------------------------------------------------------------
        # 中文：附上项目内真实存在的代码素材路径。修复 LLM 最常见的幻觉就是
        #      编造 preload 路径（res://characters/hero.gd 之类根本不存在），
        #      并漏写 var 声明。给出真实素材清单与规则可显著提高修复成功率。
        # English: Attach the real code-asset paths inside the project. The
        #          repair LLM's most common hallucinations are inventing
        #          preload paths (nonexistent res://characters/hero.gd) and
        #          omitting var declarations. Supplying the real asset list
        #          plus rules greatly improves repair success.
        # ------------------------------------------------------------------
        if project_path:
            try:
                from pathlib import Path as _Path
                proj = _Path(project_path)
                asset_files = sorted(
                    p.relative_to(proj).as_posix()
                    for p in (proj / "assets").rglob("*.gd")
                )
            except Exception:  # noqa: BLE001 - 素材列表失败不阻断修复 / listing failure is non-fatal
                asset_files = []
            if asset_files:
                error_log += (
                    "\n\n## 可用代码素材（只能 preload 以下真实路径）"
                    " / Available code assets (preload ONLY these real paths)\n"
                    + "\n".join(f"res://{p}" for p in asset_files)
                    + "\n\n## GDScript 硬性规则 / Hard GDScript rules\n"
                    "- 变量赋值前必须先声明：var x = ... ，不能直接 x = ... / "
                    "Declare variables before assignment: use `var x = ...`, never bare `x = ...`\n"
                    "- preload 路径必须逐字符使用上面清单中的路径 / "
                    "preload paths must exactly match the list above\n"
                    "- 场景函数必须实际生成角色/资产（preload(...).new() + add_child）并设置 position / "
                    "Scene functions must actually spawn assets (preload(...).new() + add_child) and set position"
                )
        try:
            repaired = await self.agent.repair(files, error_log, graph)
            return repaired
        except Exception as e:
            logger.error(f"LLM 修复调用失败 / LLM repair call failed: {e}")
            return files  # 修复失败则返回原文件 / Return original on failure


# ============================================================================
# 模块级工厂 / Module-level Factory
# ============================================================================

def create_repair_loop(agent: Agent | None = None, runner: GodotRunner | None = None) -> RepairLoop:
    """创建修复闭环 / Create a repair loop

    Args:
        agent: Agent 实例，None 用全局单例 / Agent, None for global
        runner: GodotRunner 实例，None 用全局单例 / Runner, None for global

    Returns:
        RepairLoop 实例 / RepairLoop instance
    """
    from .agent import get_agent
    from .godot_runner import get_godot_runner
    a = agent or get_agent()
    r = runner or get_godot_runner()
    return RepairLoop(a, r)
