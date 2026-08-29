"""
core_engine.services.godot_runner - Godot 本地进程执行器 / Godot Local Process Runner

中文：封装 Godot 命令行调用，提供安全的项目运行/导入/检查/测试接口。
     支持超时控制、环境隔离、输出捕获。
English: Wraps Godot CLI calls, providing safe project run/import/check/test interface.
         Supports timeout, env isolation, output capture.

设计要点 / Design notes:
    - 临时项目目录用完即删（防止累积）/ Temp project dirs deleted after use
    - 超时硬限制（防死循环）/ Hard timeout (prevents infinite loops)
    - 环境变量隔离网络（Godot headless 无需联网）/ Network isolation via env vars
    - 路径用 pathlib 处理跨平台差异 / pathlib for cross-platform paths
"""

import asyncio
import logging
import os
import re
import tempfile
from pathlib import Path
from typing import Any

from ..core.config import get_config
from ..core.paths import get_godot_bin

logger = logging.getLogger(__name__)


# ============================================================================
# GDScript 代码消毒器 / GDScript Sanitizer
# ============================================================================

# 中文：LLM 生成的脚本经常调用 wait() 却忘记定义该函数，运行时报
#      "Identifier not found: wait"，整个时间线直接中断 → 视频黑屏。
#      此处用正则检测"调用了 wait( 但没有 func wait("，自动在文件末尾补上。
# English: LLM-generated scripts often call wait() without defining it, causing
#          "Identifier not found: wait" at runtime, which aborts the whole
#          timeline → black video. Detect "wait( called but no func wait("
#          via regex and auto-append the helper.
_WAIT_CALL_RE = re.compile(r"\bwait\s*\(")
_WAIT_DEF_RE = re.compile(r"func\s+wait\s*\(")


def _detect_indent(content: str) -> str:
    """检测文件现有缩进风格 / Detect the file's existing indentation style

    中文：GDScript 同一文件内必须缩进一致（Tab/空格混用会报
         "Used tab character for indentation instead of space as used before"）。
         LLM 生成的代码多用 4 空格，本仓库素材脚本用 Tab——补充的 wait()
         必须匹配目标文件的既有缩进。
    English: GDScript requires consistent indentation within one file (mixing
             tabs and spaces raises "Used tab character for indentation
             instead of space as used before"). LLM output usually uses 4
             spaces while our asset scripts use tabs — the appended wait()
             must match the target file's existing style.
    """
    for line in content.splitlines():
        stripped = line.lstrip(" \t")
        if stripped:
            lead = line[: len(line) - len(stripped)]
            if lead:
                return "\t" if "\t" in lead else "    "
    return "\t"


def _patch_missing_wait(content: str) -> str:
    """补齐缺失的 wait() 定义 / Append missing wait() definition

    中文：若 .gd 内容调用了 wait(...) 但未定义 func wait(...)，在文件末尾
         追加基于 SceneTreeTimer 的实现（Movie Maker 固定帧率下正常推进）。
         缩进自动匹配目标文件（Tab 或 4 空格），避免解析错误。
    English: If the .gd calls wait(...) without defining func wait(...),
             append a SceneTreeTimer-based implementation (advances correctly
             under Movie Maker's fixed fps). Indentation matches the target
             file (tabs or 4 spaces) to avoid parse errors.
    """
    if _WAIT_CALL_RE.search(content) and not _WAIT_DEF_RE.search(content):
        indent = _detect_indent(content)
        helper = (
            "\n\n"
            "# 中文：自动补充的等待函数（LLM 脚本常调用却未定义）/ "
            "Auto-appended wait helper (LLM scripts call it without defining)\n"
            "func wait(seconds: float) -> void:\n"
            f"{indent}await get_tree().create_timer(seconds).timeout\n"
        )
        logger.info("已自动补充缺失的 wait() 函数 / Auto-appended missing wait()")
        return content.rstrip() + helper
    return content


# 中文：LLM 常把代码包在 Markdown 围栏里（```gdscript ... ```），首行的
#      "```gdscript" 会让 GDScript 解析直接失败。此处匹配围栏开/闭行。
# English: LLMs often wrap code in Markdown fences (```gdscript ... ```);
#          a leading "```gdscript" line breaks GDScript parsing outright.
#          This matches opening/closing fence lines.
_FENCE_OPEN_RE = re.compile(r"^\s*```[a-zA-Z0-9_+-]*\s*$")
_FENCE_CLOSE_RE = re.compile(r"^\s*```\s*$")


def _strip_markdown_fences(content: str) -> str:
    """剥离包裹代码的 Markdown 围栏 / Strip Markdown fences wrapping code

    中文：删除成对的 ``` 开头行与 ``` 结尾行（支持 ```gdscript 等语言标注）。
         另外单独处理"孤立尾部围栏"——LLM 有时丢失开头围栏只留结尾 ```，
         该行是非法 GDScript，会让整个脚本编译失败（视频黑屏/静止）。
         仅处理首行/末行的围栏，避免误删代码中间的字符串字面量。
    English: Removes paired ``` opening / closing fence lines (with optional
             language tag like ```gdscript). Also handles an orphan trailing
             fence — the LLM sometimes drops the opening fence but leaves the
             closing ```, which is invalid GDScript and fails the whole script
             compile (black/frozen video). Only touches leading/trailing
             fence lines to avoid deleting string literals inside the code.
    """
    lines = content.splitlines()
    stripped = False
    # 去掉尾部孤立围栏（允许后面有空白行）/ Drop orphan trailing fence
    while lines and not lines[-1].strip():
        lines.pop()
    if lines and _FENCE_CLOSE_RE.match(lines[-1]):
        lines.pop()
        stripped = True
    # 去掉开头围栏 / Drop opening fence
    if lines and _FENCE_OPEN_RE.match(lines[0]):
        lines = lines[1:]
        stripped = True
    if not stripped:
        return content
    logger.info("已剥离 Markdown 代码围栏 / Stripped Markdown code fences")
    return "\n".join(lines) + "\n"


# ============================================================================
# 舞台兜底装置脚本 / Stage Fallback Rig Script
# ============================================================================

# 中文：LLM 生成的 3D 场景经常缺少相机与灯光——无相机的 3D 视口渲染结果
#      为全黑，无灯光则所有标准材质都是黑色。此脚本作为场景子节点挂载，
#      就绪后自动补齐：DirectionalLight3D（顶光）、WorldEnvironment（天空 +
#      环境光）、自动构图 Camera3D（对全部 MeshInstance3D 的 AABB 取景，
#      周期性重新取景以跟随后续生成的角色）。若主脚本自建了 current 相机，
#      兜底相机会自动退让，不会冲突。
# English: LLM-generated 3D scenes often lack camera & light — a 3D viewport
#          without a camera renders solid black, and without light all
#          standard materials are black. This script is attached as a child
#          node and auto-fixes after ready: DirectionalLight3D (top light),
#          WorldEnvironment (sky + ambient), and an auto-framing Camera3D
#          (frames the AABB of all MeshInstance3D, reframing periodically to
#          follow late-spawned characters). If the main script creates its
#          own current camera, the fallback camera yields automatically.
_STAGE_RIG_GD = """\
extends Node3D
## ============================================================
## 舞台兜底装置 / Stage fallback rig（由 game2video 自动注入）
## ============================================================

const REFRAME_INTERVAL := 2.0  # 重新取景周期（秒）/ Reframe period (s)
const MARGIN := 1.35           # 取景留白系数 / Framing margin factor

var _cam: Camera3D

func _ready() -> void:
	# 等两帧让主脚本同步生成的节点先挂树 / Wait 2 frames for main script nodes
	await get_tree().process_frame
	await get_tree().process_frame
	_ensure_light()
	_ensure_environment()
	_ensure_camera()
	if _cam:
		var timer := Timer.new()
		timer.wait_time = REFRAME_INTERVAL
		timer.autostart = true
		timer.timeout.connect(_on_reframe)
		add_child(timer)

func _on_reframe() -> void:
	# 主脚本自建 current 相机 → 兜底相机退让 / Foreign current camera → yield
	if _foreign_camera():
		if _cam and is_instance_valid(_cam):
			_cam.queue_free()
		_cam = null
		return
	_frame_camera()

func _foreign_camera() -> Camera3D:
	# 中文：优先用引擎 "cameras" 分组；但在部分 4.4 环境（GPU 离屏/Movie Maker）
	#      下 Camera3D 的自动分组可能失效（groups 为空），导致本兜底相机检测不到
	#      主脚本相机而反复抢占视角。因此退化为递归扫描场景树找 Camera3D。
	# English: Prefer the engine "cameras" group; but in some 4.4 environments
	#          (offscreen GPU / Movie Maker) the automatic grouping of Camera3D
	#          silently fails (empty groups), making this fallback rig unable to
	#          see the main script's camera and repeatedly steal the view.
	#          So fall back to recursively scanning the scene tree for Camera3D.
	for n in get_tree().get_nodes_in_group("cameras"):
		var c := n as Camera3D
		if c and c != _cam and c.is_inside_tree() and c.current:
			return c
	var scene := get_tree().current_scene
	if scene:
		for n in scene.find_children("*", "Camera3D", true, false):
			var fc := n as Camera3D
			if fc and fc != _cam and fc.is_inside_tree() and fc.current:
				return fc
	return null

func _ensure_light() -> void:
	# Light3D 自动加入 "lights" 分组 / Light3D auto-joins "lights" group
	for n in get_tree().get_nodes_in_group("lights"):
		if n is Light3D:
			return
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	light.light_energy = 1.2
	light.shadow_enabled = false
	get_tree().current_scene.add_child(light)

func _ensure_environment() -> void:
	# WorldEnvironment 自动加入 "world_environment" 分组 / Engine-managed group
	for n in get_tree().get_nodes_in_group("world_environment"):
		return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.56, 0.86)
	sky_mat.sky_horizon_color = Color(0.72, 0.80, 0.90)
	sky_mat.ground_bottom_color = Color(0.32, 0.28, 0.22)
	sky_mat.ground_horizon_color = Color(0.72, 0.80, 0.90)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	get_tree().current_scene.add_child(we)

func _ensure_camera() -> void:
	if _foreign_camera():
		return
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.current = true
	get_tree().current_scene.add_child(_cam)
	_frame_camera()

func _frame_camera() -> void:
	if not _cam or not is_instance_valid(_cam):
		return
	# 收集全部 MeshInstance3D 的世界 AABB / Collect world AABB of all meshes
	var bounds := AABB()
	var has_mesh := false
	for mi in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		var aabb: AABB = mi.get_global_transform() * mi.get_aabb()
		if aabb.size == Vector3.ZERO:
			continue
		if has_mesh:
			bounds = bounds.merge(aabb)
		else:
			bounds = aabb
			has_mesh = true
	if not has_mesh:
		return
	var center := bounds.get_center()
	var radius := maxf(bounds.size.length() * 0.5, 1.0)
	var dist := (radius / tan(deg_to_rad(_cam.fov * 0.5))) * MARGIN
	var dir := Vector3(0.55, 0.42, 0.72).normalized()
	_cam.global_position = center + dir * dist
	_cam.look_at(center, Vector3.UP)
"""

# 兜底装置脚本在项目内的 res:// 路径 / Rig script res:// path inside projects
_STAGE_RIG_RES = "res://scripts/ex_stage_rig.gd"


# ============================================================================
# GodotRunner / Godot 执行器
# ============================================================================

class GodotRunner:
    """Godot 本地进程执行器 / Godot Local Process Runner

    中文：封装 Godot 4.4 命令行调用，所有方法异步执行。
    English: Wraps Godot 4.4 CLI calls, all methods async.

    Usage:
        runner = GodotRunner()
        result = await runner.run_command(project_path, ["--import"])
        ok = await runner.import_project(project_path)
        test_result = await runner.run_tests(project_path)
    """

    def __init__(self, godot_bin: str | None = None, timeout: int | None = None):
        """初始化 / Initialize

        Args:
            godot_bin: Godot 可执行文件路径，None 从配置读取 / Godot binary path, None from config
            timeout: 执行超时（秒），None 从配置读取 / Timeout in seconds, None from config
        """
        cfg = get_config()
        self.godot_bin = godot_bin or get_godot_bin()
        self.timeout = timeout or cfg.render.timeout_seconds

    # ===== 核心执行 / Core Execution =====

    async def run_command(
        self,
        project_path: str,
        args: list[str],
        timeout: int | None = None,
        headless: bool = True,
    ) -> dict[str, Any]:
        """运行 Godot 命令，返回结果 / Run a Godot command, returns result

        中文：默认组装 `godot --headless --path {project} {args}` 命令并异步执行。
             但 Movie Maker 模式（--write-movie）需要渲染后端渲染每一帧，
             不能与 --headless（dummy 渲染后端）同时使用，否则 movie writer
             在 texture_2d_get 时崩溃（signal 11）。因此录制视频时传 headless=False。
        English: By default assembles `godot --headless --path {project} {args}`.
                 But Movie Maker mode (--write-movie) requires a rendering backend to
                 render each frame; it is incompatible with --headless (dummy backend),
                 which causes movie writer to crash at texture_2d_get (signal 11).
                 Pass headless=False when recording video.

        Args:
            project_path: Godot 项目目录 / Godot project directory
            args: 额外命令行参数 / Extra CLI args
            timeout: 本次超时（秒），None 用默认 / Timeout, None for default
            headless: 是否使用 --headless（默认 True），录制视频传 False
                      Whether to use --headless (default True); False for video recording

        Returns:
            {returncode, stdout, stderr}
        """
        # 中文：headless=False 时不加 --headless，让 Godot 使用 GPU 渲染（Movie Maker 必需）
        # English: When headless=False, omit --headless so Godot uses GPU rendering (required for Movie Maker)
        if headless:
            cmd = [self.godot_bin, "--headless", "--path", project_path] + args
        else:
            cmd = [self.godot_bin, "--path", project_path] + args
        effective_timeout = timeout or self.timeout
        logger.info(f"执行 Godot 命令 / Running Godot: {' '.join(cmd)}")

        proc = await asyncio.create_subprocess_exec(
            *cmd,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
            env=self._sandbox_env(),
        )
        try:
            stdout, stderr = await asyncio.wait_for(
                proc.communicate(),
                timeout=effective_timeout,
            )
            return {
                "returncode": proc.returncode,
                "stdout": stdout.decode("utf-8", errors="replace"),
                "stderr": stderr.decode("utf-8", errors="replace"),
            }
        except asyncio.TimeoutError:
            # 超时则 kill 进程 / Kill on timeout
            proc.kill()
            await proc.wait()
            raise RuntimeError(
                f"Godot 执行超时（{effective_timeout}秒）/ "
                f"Godot execution timeout ({effective_timeout}s)"
            )

    def _sandbox_env(self) -> dict[str, str]:
        """限制环境变量，避免访问敏感目录 / Sandbox env vars

        中文：禁用网络代理（Godot headless 无需联网），保留必要路径变量。
             同时将 HOME 重定向到可写临时目录：沙箱环境下
             ~/Library/Application Support 可能不可写，Godot 创建用户数据
             目录失败后会在 RotatedFileLogger 中段错误崩溃（signal 11）。
        English: Disable network proxy (Godot headless needs no network), keep path vars.
                 Also redirect HOME to a writable temp dir: in sandboxed envs
                 ~/Library/Application Support may be unwritable; Godot then
                 segfaults (signal 11) in RotatedFileLogger when the user-data
                 dir cannot be created.
        """
        env = os.environ.copy()
        # 禁用网络访问（Godot headless 不需要）/ Disable network
        env["http_proxy"] = "invalid"
        env["https_proxy"] = "invalid"
        env["no_proxy"] = "*"
        # HOME 重定向到可写临时目录，避免用户数据目录创建失败崩溃
        # Redirect HOME to a writable temp dir to avoid user-data-dir crash
        godot_home = Path(tempfile.gettempdir()) / "g2v_godot_home"
        try:
            godot_home.mkdir(parents=True, exist_ok=True)
            env["HOME"] = str(godot_home)
        except OSError:
            # 临时目录不可用时保持原 HOME / Keep original HOME if temp dir unusable
            pass
        return env

    # ===== 高级接口 / High-level Interface =====

    async def check_version(self) -> str | None:
        """检查 Godot 版本 / Check Godot version

        Returns:
            版本字符串，失败返回 None / Version string, None on failure
        """
        try:
            proc = await asyncio.create_subprocess_exec(
                self.godot_bin, "--version",
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.PIPE,
            )
            stdout, _ = await asyncio.wait_for(proc.communicate(), timeout=30)
            return stdout.decode("utf-8", errors="replace").strip()
        except (asyncio.TimeoutError, FileNotFoundError, OSError) as e:
            logger.warning(f"获取 Godot 版本失败 / Failed to get Godot version: {e}")
            return None

    async def import_project(self, project_path: str) -> bool:
        """导入项目（生成 .import 文件）/ Import project (generates .import files)

        Args:
            project_path: Godot 项目目录 / Godot project directory

        Returns:
            是否导入成功 / Whether import succeeded
        """
        r = await self.run_command(project_path, ["--import"])
        return r["returncode"] == 0

    async def check_scene(self, project_path: str, scene: str) -> dict[str, Any]:
        """检查场景能否正常加载 / Check if a scene loads correctly

        中文：运行指定场景若干帧后自动退出，通过 returncode 与 stderr 判断是否有错误。
             使用 --quit-after 30（约1秒@30fps）确保快速退出，避免游戏模式的无限循环
             导致超时。同时缩短超时至 60 秒（场景检查不需要 600 秒）。
        English: Runs the scene for a few frames then auto-quits, judges errors by
                 returncode and stderr. Uses --quit-after 30 (~1s@30fps) for quick exit,
                 avoiding infinite game-mode loops causing timeout. Also shortens timeout
                 to 60s (scene check doesn't need 600s).
        """
        # 中文：--quit-after 30 = 运行30帧后自动退出（约1秒）
        # English: --quit-after 30 = auto-quit after 30 frames (~1 second)
        return await self.run_command(
            project_path,
            ["--quit-after", "30", scene],
            timeout=60,
        )

    async def run_tests(self, project_path: str) -> dict[str, Any]:
        """运行 GdUnit4 测试，返回结构化结果 / Run GdUnit4 tests, returns structured result

        中文：执行项目内的测试套件，解析通过/失败数。
             GdUnit4 命令行：godot --headless --script res://tests/run_tests.gd
        English: Runs project test suite, parses pass/fail counts.

        Args:
            project_path: Godot 项目目录 / Godot project directory

        Returns:
            {total, passed, failed, failures, raw}
        """
        # GdUnit4 测试命令 / GdUnit4 test command
        # 注意：--headless --path 已由 run_command 前置，此处仅传脚本参数
        # Note: --headless --path are prepended by run_command; pass script only
        cmd = [
            "--script", "res://tests/run_tests.gd",
        ]
        result = await self.run_command(project_path, cmd)
        return self._parse_test_output(result["stdout"], result["stderr"])

    def _parse_test_output(self, stdout: str, stderr: str) -> dict[str, Any]:
        """解析 GdUnit4 测试输出 / Parse GdUnit4 test output

        中文：支持文本格式 "Tests: 5, Passed: 4, Failed: 1" 与失败用例名提取。
        English: Supports text format "Tests: 5, Passed: 4, Failed: 1" and failure extraction.

        Args:
            stdout: 标准输出 / stdout
            stderr: 标准错误 / stderr

        Returns:
            {total, passed, failed, failures, raw}
        """
        import re
        combined = stdout + "\n" + stderr
        # GdUnit4 文本输出格式 / Text output format
        summary = re.search(
            r"Tests:\s*(\d+).*?Passed:\s*(\d+).*?Failed:\s*(\d+)",
            combined,
        )
        if summary:
            return {
                "total": int(summary.group(1)),
                "passed": int(summary.group(2)),
                "failed": int(summary.group(3)),
                "failures": [],
                "raw": combined,
            }
        # 解析失败的测试用例名（供修复参考）/ Parse failed test case names
        failures = re.findall(r"FAILED:\s*(.+?)(?:\n|$)", combined)
        return {
            "total": 0,
            "passed": 0,
            "failed": len(failures),
            "failures": failures,
            "raw": combined,
        }

    # ===== 项目文件操作 / Project File Operations =====

    async def write_project_files(
        self,
        project_path: str,
        files: dict[str, str],
    ) -> None:
        """将代码文件写入 Godot 项目目录 / Write code files into Godot project

        中文：files 的 key 为 res:// 路径，映射到项目目录的实际路径。
        English: files keys are res:// paths, mapped to actual project dir paths.

        Args:
            project_path: Godot 项目根目录 / Godot project root
            files: {res://path: content} / file mapping
        """
        root = Path(project_path).resolve()
        root.mkdir(parents=True, exist_ok=True)
        written = 0
        for res_path, content in files.items():
            # res://scripts/main.gd → {project}/scripts/main.gd
            rel = res_path.replace("res://", "", 1)
            target = (root / rel).resolve()
            # 安全校验：防止路径遍历越权写入项目目录之外
            # Security: prevent path traversal writing outside project dir
            try:
                target.relative_to(root)
            except ValueError:
                logger.warning(
                    f"拒绝写入项目目录外的文件 / Refusing to write outside project dir: {res_path}"
                )
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            # 中文：.gd 文件经过消毒——先剥离 Markdown 围栏，再自动补上
            #      缺失的 wait() 定义。围栏首行会让脚本解析直接失败；
            #      wait 缺失会让时间线运行时报错中断 → 视频黑屏/静止。
            # English: sanitize .gd files — first strip Markdown fences, then
            #          auto-append missing wait(). A leading fence line breaks
            #          parsing outright; missing wait() aborts the timeline at
            #          runtime → black / frozen video.
            if target.suffix == ".gd":
                content = _strip_markdown_fences(content)
                content = _patch_missing_wait(content)
            target.write_text(content, encoding="utf-8")
            written += 1
        logger.info(f"已写入 {written}/{len(files)} 个文件到项目 / Wrote {written}/{len(files)} files to project")

    async def create_project_godot(
        self,
        project_path: str,
        name: str = "game2video-render",
        resolution: tuple[int, int] = (1920, 1080),
        fps: int = 30,
    ) -> None:
        """创建 project.godot 配置文件 / Create project.godot config

        中文：配置 movie mode、gl_compatibility 渲染器、分辨率等录制必需项。
        English: Configures movie mode, gl_compatibility renderer, resolution etc.
        """
        w, h = resolution
        content = f"""\
; game2video 自动生成的项目配置 / Auto-generated project config
config_version=5

[application]
config/name="{name}"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.4", "GL Compatibility")

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
environment/defaults/default_clear_color=Color(0, 0, 0, 1)

[display]
window/size/width={w}
window/size/height={h}

[movie]
movies/mode=1
movies/fps={fps}
movies/output_format="avi"
"""
        root = Path(project_path)
        root.mkdir(parents=True, exist_ok=True)
        (root / "project.godot").write_text(content, encoding="utf-8")

    async def create_default_scene(
        self,
        project_path: str,
        dimension: str = "3d",
        main_script: str = "res://scripts/main.gd",
    ) -> None:
        """创建默认主场景文件 scenes/main.tscn / Create default main scene

        中文：LLM 通常只生成 .gd 脚本文件，不生成 .tscn 场景文件。
             但 project.godot 的 run/main_scene 指向 res://scenes/main.tscn，
             若不创建该文件，Godot 启动时会报 "Cannot open file" 错误。
             本方法创建一个基本场景：根节点（Node3D/Node2D）+ 挂载主脚本；
             3D 场景额外注入舞台兜底装置（自动相机/灯光/环境光，见
             _STAGE_RIG_GD 注释），防止 LLM 忘建相机导致黑屏。
             若 LLM 已生成 scenes/main.tscn 则跳过（不覆盖）。
        English: LLM typically generates only .gd script files, not .tscn scene files.
                 But project.godot's run/main_scene points to res://scenes/main.tscn;
                 without this file, Godot reports "Cannot open file" on startup.
                 This method creates a basic scene: root node (Node3D/Node2D)
                 + main script attached; 3D scenes additionally get the stage
                 fallback rig (auto camera/light/environment, see _STAGE_RIG_GD)
                 to prevent black video when the LLM forgets the camera.
                 Skips if LLM already generated scenes/main.tscn.
        """
        root = Path(project_path)
        scene_dir = root / "scenes"
        scene_file = scene_dir / "main.tscn"

        # 若 LLM 已生成 main.tscn 则不覆盖 / Don't overwrite if LLM generated it
        if scene_file.exists():
            logger.info(f"main.tscn 已存在，跳过默认场景创建 / main.tscn exists, skipping default scene creation")
            return

        scene_dir.mkdir(parents=True, exist_ok=True)

        # 根据维度选择节点类型 / Choose node type by dimension
        if dimension == "2d":
            root_type = "Node2D"
        else:
            root_type = "Node3D"

        # Godot 4.4 .tscn 格式 / Godot 4.4 .tscn format
        # 中文：最小场景——根节点 + 挂载主脚本。3D 时注入舞台兜底装置：
        #      装置仅在无相机/无灯光时自动补齐，脚本自建相机时自动退让。
        # English: Minimal scene—root node + main script. For 3D, inject the
        #          stage fallback rig: it only fills in missing camera/light
        #          and yields to any script-created current camera.
        if root_type == "Node3D":
            self._write_stage_rig(root)
            scene_content = f"""\
[gd_scene load_steps=3 format=3 uid="uid://b1defaultscene1"]

[ext_resource type="Script" path="{main_script}" id="1_main"]
[ext_resource type="Script" path="{_STAGE_RIG_RES}" id="2_rig"]

[node name="Main" type="Node3D"]
script = ExtResource("1_main")

[node name="ExStageRig" type="Node3D" parent="."]
script = ExtResource("2_rig")
"""
        else:
            scene_content = f"""\
[gd_scene load_steps=2 format=3 uid="uid://b1defaultscene1"]

[ext_resource type="Script" path="{main_script}" id="1_main"]

[node name="Main" type="{root_type}"]
script = ExtResource("1_main")
"""
        scene_file.write_text(scene_content, encoding="utf-8")
        logger.info(
            f"已创建默认场景 / Created default scene: {scene_file} "
            f"(dimension={dimension}, root={root_type})"
        )

    def _write_stage_rig(self, root: Path) -> None:
        """写入舞台兜底装置脚本到项目 / Write stage fallback rig script into project

        中文：将 _STAGE_RIG_GD 写入 <项目>/scripts/ex_stage_rig.gd。
             已存在时不覆盖（保留可能经过修复闭环修改的版本）。
        English: Writes _STAGE_RIG_GD to <project>/scripts/ex_stage_rig.gd.
                 Does not overwrite if present (keeps versions possibly
                 modified by the repair loop).
        """
        rig_file = root / "scripts" / "ex_stage_rig.gd"
        if rig_file.exists():
            return
        rig_file.parent.mkdir(parents=True, exist_ok=True)
        rig_file.write_text(_STAGE_RIG_GD, encoding="utf-8")
        logger.info(f"已写入舞台兜底装置 / Wrote stage rig: {rig_file}")

    async def ensure_main_scene(
        self,
        project_path: str,
        dimension: str = "3d",
    ) -> str:
        """确保项目有可用的主场景文件，返回 main_scene 路径 / Ensure project has a usable main scene

        中文：LLM 可能将场景文件放在不同位置（res://main.tscn 或 res://scenes/main.tscn），
             也可能只生成 .gd 不生成 .tscn。本方法：
             1. 扫描项目中所有 .tscn 文件
             2. 若找到，更新 project.godot 的 run/main_scene 指向它
             3. 若未找到，扫描 .gd 文件，创建默认 .tscn 指向第一个 .gd
             4. 返回最终的 main_scene res:// 路径
        English: LLM may place scene files in different locations (res://main.tscn or
                 res://scenes/main.tscn), or only generate .gd without .tscn. This method:
                 1. Scans for all .tscn files in project
                 2. If found, updates project.godot's run/main_scene to point to it
                 3. If not found, scans .gd files, creates default .tscn pointing to first .gd
                 4. Returns the final main_scene res:// path
        """
        root = Path(project_path)

        # 1. 扫描 .tscn 文件（排除 .godot 内部目录）/ Scan for .tscn files
        tscn_files = []
        for f in root.rglob("*.tscn"):
            # 跳过 .godot 内部目录 / Skip .godot internal directory
            if ".godot" in f.parts:
                continue
            tscn_files.append(f)

        if tscn_files:
            # 找到 .tscn 文件——用第一个更新 project.godot / Found .tscn—update project.godot
            scene_file = tscn_files[0]
            res_path = "res://" + str(scene_file.relative_to(root)).replace("\\", "/")
            logger.info(f"找到场景文件 / Found scene file: {res_path}")
            self._update_main_scene(project_path, res_path)
            return res_path

        # 2. 未找到 .tscn——扫描 .gd 文件创建默认场景 / No .tscn—scan .gd and create default
        gd_files = []
        for f in root.rglob("*.gd"):
            if ".godot" in f.parts:
                continue
            # 优先选 main.gd / Prefer main.gd
            if f.stem == "main":
                gd_files.insert(0, f)
            else:
                gd_files.append(f)

        if not gd_files:
            logger.warning(
                "项目中没有 .gd 或 .tscn 文件 / No .gd or .tscn files in project"
            )
            # 创建最小占位场景 / Create minimal placeholder scene
            await self.create_default_scene(project_path, dimension)
            self._update_main_scene(project_path, "res://scenes/main.tscn")
            return "res://scenes/main.tscn"

        # 用第一个 .gd 文件创建默认场景 / Create default scene with first .gd file
        gd_file = gd_files[0]
        gd_res_path = "res://" + str(gd_file.relative_to(root)).replace("\\", "/")
        logger.info(f"用脚本创建默认场景 / Creating default scene with script: {gd_res_path}")

        # 根据维度选择根节点类型 / Choose root type by dimension
        root_type = "Node2D" if dimension == "2d" else "Node3D"
        scene_dir = root / "scenes"
        scene_dir.mkdir(parents=True, exist_ok=True)
        scene_file = scene_dir / "main.tscn"
        # 中文：3D 时注入舞台兜底装置（自动相机/灯光/环境光），防黑屏
        # English: For 3D, inject the stage fallback rig (auto camera/light/env)
        if root_type == "Node3D":
            self._write_stage_rig(root)
            scene_content = f"""\
[gd_scene load_steps=3 format=3 uid="uid://b1defaultscene1"]

[ext_resource type="Script" path="{gd_res_path}" id="1_main"]
[ext_resource type="Script" path="{_STAGE_RIG_RES}" id="2_rig"]

[node name="Main" type="Node3D"]
script = ExtResource("1_main")

[node name="ExStageRig" type="Node3D" parent="."]
script = ExtResource("2_rig")
"""
        else:
            scene_content = f"""\
[gd_scene load_steps=2 format=3 uid="uid://b1defaultscene1"]

[ext_resource type="Script" path="{gd_res_path}" id="1_main"]

[node name="Main" type="{root_type}"]
script = ExtResource("1_main")
"""
        scene_file.write_text(scene_content, encoding="utf-8")
        self._update_main_scene(project_path, "res://scenes/main.tscn")
        logger.info(
            f"已创建默认场景 / Created default scene: {scene_file} -> {gd_res_path}"
        )
        return "res://scenes/main.tscn"

    def _update_main_scene(self, project_path: str, main_scene: str) -> None:
        """更新 project.godot 中的 run/main_scene / Update run/main_scene in project.godot

        中文：读取 project.godot，替换 run/main_scene 行，写回。
        English: Reads project.godot, replaces run/main_scene line, writes back.
        """
        godot_file = Path(project_path) / "project.godot"
        if not godot_file.exists():
            return
        content = godot_file.read_text(encoding="utf-8")
        import re
        # 替换 run/main_scene="..." 行 / Replace run/main_scene="..." line
        new_content = re.sub(
            r'run/main_scene="[^"]*"',
            f'run/main_scene="{main_scene}"',
            content,
        )
        if new_content != content:
            godot_file.write_text(new_content, encoding="utf-8")
            logger.info(f"已更新 project.godot main_scene → {main_scene} / Updated project.godot main_scene")


# ============================================================================
# 模块级单例 / Module-level Singleton
# ============================================================================

_runner: GodotRunner | None = None


def get_godot_runner() -> GodotRunner:
    """获取全局 GodotRunner 单例 / Get global GodotRunner singleton"""
    global _runner
    if _runner is None:
        _runner = GodotRunner()
    return _runner
