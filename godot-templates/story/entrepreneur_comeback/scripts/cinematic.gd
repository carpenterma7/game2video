# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 多摄像机机位切换（办公室场景切换）/ Multi-camera switching (office scenes)
#   2. 打字机对话效果 / Typewriter dialogue effect
#   3. 旁白显示/隐藏 / Narration show/hide
#   4. 角色动作执行 / Character action execution
#   5. 数据图表柱状图动画（估值上升）/ Bar chart animation (valuation rising)
#   6. 估值显示与阶段标签更新 / Valuation display & phase label update
#   7. 分支点自动选择（默认接受投资）/ Auto-select at branches (accept investment)
#   8. 录制结束后自动退出 / Auto-quit after recording
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.04      # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 1.0    # 摄像机切换时长(秒) / Camera transition duration (sec)
var scene_pause: float = 0.5          # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.5       # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 3.0   # 旁白显示时长(秒) / Narration display duration (sec)
var chart_grow_duration: float = 1.5  # 柱状图增长时长 / Bar chart grow duration (sec)
var max_valuation: float = 200.0      # 最大估值（用于柱高归一化）/ Max valuation (for bar normalization)

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _tween_data: Dictionary = {}
var _bar_index: int = 0               # 当前柱子索引 / Current bar index


# ============================================================================
# start_sequence(main_node) — 启动视频编排序列
# start_sequence(main_node) — Start the video orchestration sequence
# ============================================================================
func start_sequence(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera
	_camera.current = true

	# 设置视频编排参数 / Setup cinematic parameters
	_setup_cinematic()

	# 播放所有场景 / Play all scenes
	await _play_all_scenes()

	# 录制结束，自动退出 / Recording complete, auto-quit
	print("[cinematic] 录制完成，退出 / Recording complete, quitting")
	get_tree().quit()


# ============================================================================
# _setup_cinematic() — 设置视频编排参数 / Setup cinematic parameters
# ============================================================================
# BLOCK: script
func _setup_cinematic() -> void:
	# AI_FILL: script
	# AI 可调整视频编排参数 / AI can adjust cinematic parameters

	dialogue_speed = 0.04            # 打字机速度 / Typewriter speed
	camera_transition = 1.0          # 摄像机切换时长 / Camera transition duration
	scene_pause = 0.5                # 场景间暂停 / Pause between scenes
	dialogue_pause = 1.5             # 对话行间暂停 / Pause between dialogue lines
	narration_duration = 3.0         # 旁白显示时长 / Narration duration
	chart_grow_duration = 1.5        # 柱状图增长时长 / Bar chart grow duration
	max_valuation = 200.0            # 最大估值 / Max valuation
# END BLOCK: script


# ============================================================================
# _play_all_scenes() — 播放所有场景 / Play all scenes
# ============================================================================
func _play_all_scenes() -> void:
	var script_data: Array = main.script_data

	for i in range(script_data.size()):
		var scene: Dictionary = script_data[i]
		print("[cinematic] 场景 %d: %s / Scene %d: %s" % [i, scene.get("scene", ""), i, scene.get("scene", "")])

		# 更新阶段标签 / Update phase label
		var phase_text: String = scene.get("phase", "")
		if not phase_text.is_empty():
			main._update_phase(phase_text)

		# 更新估值并动画柱状图 / Update valuation and animate bar chart
		var valuation: float = scene.get("valuation", 0.0)
		main._update_valuation(valuation)
		if i < main.chart_bars.size():
			await _grow_bar(i, valuation)

		# 播放单个场景 / Play single scene
		await _play_scene(scene)

		# 检查分支点 / Check for branch point
		var branch_id: String = scene.get("branch", "")
		if not branch_id.is_empty():
			# 视频模式：自动选择第一个选项（接受投资A/重组团队）
			# Video mode: auto-select first option (accept A / restructure)
			print("[cinematic] 分支点 %s，自动选择 / Branch %s, auto-select" % [branch_id, branch_id])

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_scene(scene) — 播放单个场景 / Play a single scene
# ============================================================================
func _play_scene(scene: Dictionary) -> void:
	# 切换摄像机 / Switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2, 5))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		await _switch_camera(cam_pos, cam_look, camera_transition)

	# 显示旁白 / Show narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	# 执行角色动作 / Execute character actions
	var actions: Array = scene.get("actions", [])
	for action in actions:
		_execute_action(action)

	# 播放对话 / Play dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	# 清除对话 / Clear dialogue
	main._clear_dialogue()


# ============================================================================
# _grow_bar(index, valuation) — 柱状图柱子增长动画 / Bar chart grow animation
# ============================================================================
func _grow_bar(bar_index: int, valuation: float) -> void:
	if bar_index < 0 or bar_index >= main.chart_bars.size():
		return

	var bar: MeshInstance3D = main.chart_bars[bar_index]
	var box: BoxMesh = bar.mesh as BoxMesh
	if not box:
		return

	# 计算目标高度（归一化到 0-2.0）/ Calculate target height (normalized 0-2.0)
	var target_height: float = max(0.05, (valuation / max_valuation) * 2.0)
	var start_height: float = box.size.y

	# 用 Tween 动画增长 / Animate growth with Tween
	var tween := create_tween()
	# 同时动画 mesh size.y 和 position.y（使柱子从底部向上长）
	# Animate both mesh size.y and position.y (grow from bottom up)
	tween.tween_method(
		func(h: float) -> void:
			box.size.y = h
			bar.position.y = h / 2.0,
		start_height, target_height, chart_grow_duration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished


# ============================================================================
# _switch_camera(pos, look_at, duration) — 切换摄像机位置
# _switch_camera(pos, look_at, duration) — Switch camera position
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float) -> void:
	var start_pos: Vector3 = _camera.global_position
	var start_basis: Basis = _camera.global_transform.basis

	# 计算目标朝向 / Calculate target orientation
	var tmp := Transform3D()
	tmp.origin = target_pos
	tmp = tmp.looking_at(look_at, Vector3.UP)
	var target_basis: Basis = tmp.basis

	_tween_data = {
		"start_pos": start_pos,
		"target_pos": target_pos,
		"start_basis": start_basis,
		"target_basis": target_basis,
	}

	var tween := create_tween()
	tween.tween_method(
		_camera_tween_callback,
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished


# ============================================================================
# _camera_tween_callback(t) — 摄像机 Tween 回调 / Camera Tween callback
# ============================================================================
func _camera_tween_callback(t: float) -> void:
	if not _camera or _tween_data.is_empty():
		return
	var start_pos: Vector3 = _tween_data["start_pos"]
	var target_pos: Vector3 = _tween_data["target_pos"]
	var start_basis: Basis = _tween_data["start_basis"]
	var target_basis: Basis = _tween_data["target_basis"]
	_camera.global_position = start_pos.lerp(target_pos, t)
	_camera.global_transform.basis = start_basis.slerp(target_basis, t)


# ============================================================================
# _typewriter_dialogue(speaker, text) — 打字机对话效果
# _typewriter_dialogue(speaker, text) — Typewriter dialogue effect
# ============================================================================
func _typewriter_dialogue(speaker_index: int, text: String) -> void:
	var name: String = main._get_character_name(speaker_index)
	main.speaker_label.text = name
	main.dialogue_box.text = text
	main.dialogue_box.visible_characters = 0

	# 逐字显示 / Reveal character by character
	for i in range(text.length()):
		main.dialogue_box.visible_characters = i + 1
		await get_tree().create_timer(dialogue_speed).timeout

	# 确保全部显示 / Ensure all text is shown
	main.dialogue_box.visible_characters = -1


# ============================================================================
# _execute_action(action) — 执行角色动作 / Execute character action
# ============================================================================
func _execute_action(action: Dictionary) -> void:
	var char_index: int = action.get("character", 0)
	var action_type: String = action.get("action", "")

	if char_index < 0 or char_index >= main.characters_list.size():
		return

	var char_node: Node3D = main.characters_list[char_index]

	match action_type:
		"walk":
			# 行走到目标位置 / Walk to target position
			var target: Vector3 = action.get("target", Vector3.ZERO)
			var duration: float = action.get("duration", 2.0)
			var tween := create_tween()
			tween.tween_property(char_node, "position", target, duration)
		"turn":
			# 转向 / Turn to face direction
			var target_angle: float = action.get("angle", 0.0)
			char_node.rotation.y = target_angle
		"wave":
			# 挥手（简单缩放动画）/ Wave (simple scale animation)
			var tween := create_tween()
			tween.tween_property(char_node, "scale:y", 1.1, 0.2)
			tween.tween_property(char_node, "scale:y", 1.0, 0.2)
			tween.set_loops(3)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
