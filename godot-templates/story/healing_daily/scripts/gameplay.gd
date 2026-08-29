# ============================================================================
# gameplay.gd — 交互逻辑脚本（游戏模式）
# gameplay.gd — Interactive Logic Script (Game Mode)
# ============================================================================
# 治愈系日常游戏模式：点击推进场景，享受宁静日常
# Healing daily game mode: click to advance scenes, enjoy peaceful daily life
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 交互参数 / Interaction Parameters ===
var camera_transition: float = 2.0    # 摄像机切换时长 / Camera transition duration
var narration_duration: float = 3.5   # 旁白显示时长 / Narration display duration
var lighting_fade: float = 1.0        # 灯光过渡时长 / Lighting transition duration

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _waiting_for_click: bool = false
var _tween_data: Dictionary = {}


# ============================================================================
# enable_interaction(main_node) — 启用交互（由 main.gd 调用）
# ============================================================================
func enable_interaction(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera
	_camera.current = true
	set_process_input(true)

	# 播放场景（交互模式）/ Play scenes (interactive mode)
	await _play_scenes_interactive()

	# 结束退出 / Complete, quit
	print("[gameplay] 日常结束，退出 / Daily complete, quitting")
	get_tree().quit()


# ============================================================================
# _play_scenes_interactive() — 交互式播放场景
# ============================================================================
func _play_scenes_interactive() -> void:
	var scenes: Array = main.daily_scenes_data
	var narrations: Array = main.narration_data

	for i in range(scenes.size()):
		var scene: Dictionary = scenes[i]
		print("[gameplay] 场景 %d: %s / Scene %d: %s" % [i, scene.get("name", ""), i, scene.get("name", "")])

		# 应用灯光 / Apply lighting
		main._apply_scene_lighting(scene)
		await get_tree().create_timer(lighting_fade).timeout

		# 显示时间标签 / Show time label
		main._show_time(scene.get("time", ""))

		# 移动主角 / Move protagonist
		var char_pos: Vector3 = scene.get("character_position", Vector3.ZERO)
		main._move_character(char_pos, 2.0)

		# 显示情绪视觉元素 / Show mood visual elements
		main._show_mood_items_for_scene(i)

		# 切换摄像机 / Switch camera
		var cam_data: Dictionary = scene.get("camera", {})
		if not cam_data.is_empty():
			var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2, 4))
			var cam_look: Vector3 = cam_data.get("look_at", Vector3(0, 1, 0))
			await _switch_camera(cam_pos, cam_look, camera_transition)

		# 显示旁白 / Show narration
		if i < narrations.size():
			main._show_narration(narrations[i])
			await get_tree().create_timer(narration_duration).timeout
			await main._hide_narration()

		# 等待点击进入下一场景 / Wait for click to proceed
		if i < scenes.size() - 1:
			_show_click_hint()
			await _wait_for_click()


# ============================================================================
# _show_click_hint() — 显示点击提示 / Show click hint
# ============================================================================
func _show_click_hint() -> void:
	main.narration_label.text = "点击继续 / Click to continue"
	main.narration_label.modulate.a = 0.5
	var tween := create_tween()
	tween.set_loops(3)
	tween.tween_property(main.narration_label, "modulate:a", 0.2, 0.6)
	tween.tween_property(main.narration_label, "modulate:a", 0.5, 0.6)


# ============================================================================
# _wait_for_click() — 等待用户点击 / Wait for user click
# ============================================================================
func _wait_for_click() -> void:
	_waiting_for_click = true
	while _waiting_for_click:
		await get_tree().process_frame
	main.narration_label.text = ""
	main.narration_label.modulate.a = 0.0


# ============================================================================
# _input(event) — 处理输入事件 / Handle input events
# ============================================================================
func _input(event: InputEvent) -> void:
	# ESC 退出 / ESC to quit
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return

	# 鼠标点击继续 / Mouse click to continue
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _waiting_for_click:
				_waiting_for_click = false


# ============================================================================
# _switch_camera(pos, look_at, duration) — 切换摄像机
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float) -> void:
	var start_pos: Vector3 = _camera.global_position
	var start_basis: Basis = _camera.global_transform.basis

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
# _camera_tween_callback(t) — 摄像机 Tween 回调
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
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[gameplay] 清理 / Cleanup")
