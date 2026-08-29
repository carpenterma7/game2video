# ============================================================================
# gameplay.gd — 交互逻辑脚本（游戏模式）
# gameplay.gd — Interactive Logic Script (Game Mode)
# ============================================================================
# 亲情温暖游戏模式：点击推进回忆场景，体验情感反转
# Family warmth game mode: click to advance memory scenes, experience emotional twist
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 交互参数 / Interaction Parameters ===
var dialogue_speed: float = 0.05
var fast_dialogue_speed: float = 0.01
var camera_transition: float = 1.5
var dialogue_pause: float = 1.2
var narration_duration: float = 3.5
var lighting_fade: float = 1.0

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _is_typing: bool = false
var _skip_typing: bool = false
var _waiting_for_click: bool = false
var _tween_data: Dictionary = {}


# ============================================================================
# enable_interaction(main_node) — 启用交互
# ============================================================================
func enable_interaction(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera
	_camera.current = true
	set_process_input(true)

	# 第一阶段：回忆场景 / Phase 1: memory scenes
	await _play_memory_scenes_interactive()

	# 第二阶段：情感反转 / Phase 2: emotional twist
	await _play_twist_interactive()

	# 第三阶段：关键情感台词 / Phase 3: key emotion lines
	await _play_emotion_lines_interactive()

	print("[gameplay] 故事结束，退出 / Story complete, quitting")
	get_tree().quit()


# ============================================================================
# _play_memory_scenes_interactive() — 交互式回忆场景
# ============================================================================
func _play_memory_scenes_interactive() -> void:
	var scenes: Array = main.memory_scenes_data

	for i in range(scenes.size()):
		var scene: Dictionary = scenes[i]
		print("[gameplay] 回忆场景 %d: %s / Memory %d: %s" % [i, scene.get("name", ""), i, scene.get("name", "")])

		# 应用怀旧灯光 / Apply sepia lighting
		main._apply_memory_lighting(scene)
		await get_tree().create_timer(lighting_fade).timeout

		# 显示年代标签 / Show era label
		main._show_era(scene.get("era", ""))

		# 切换摄像机 / Switch camera
		var cam_data: Dictionary = scene.get("camera", {})
		if not cam_data.is_empty():
			var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2, 4))
			var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
			await _switch_camera(cam_pos, cam_look, camera_transition)

		# 显示旁白 / Show narration
		var narration: String = scene.get("narration", "")
		if not narration.is_empty():
			main._show_narration(narration)
			await get_tree().create_timer(narration_duration).timeout
			await main._hide_narration()

		# 播放对话 / Play dialogue
		var dialogues: Array = scene.get("dialogue", [])
		for line in dialogues:
			var speaker: int = line.get("speaker", 0)
			var text: String = line.get("text", "")
			await _typewriter_dialogue(speaker, text)
			await get_tree().create_timer(dialogue_pause).timeout

		main._clear_dialogue()

		# 等待点击进入下一场景 / Wait for click to proceed
		if i < scenes.size() - 1:
			_show_click_hint()
			await _wait_for_click()


# ============================================================================
# _play_twist_interactive() — 交互式情感反转
# ============================================================================
func _play_twist_interactive() -> void:
	var twist: Dictionary = main.twist_data
	print("[gameplay] 情感反转 / Twist")

	# 提示点击揭示反转 / Prompt click to reveal twist
	_show_click_hint("点击揭开真相 / Click to reveal")
	await _wait_for_click()

	# 清除年代标签 / Clear era label
	main._show_era("")

	# 切换到全彩灯光 / Switch to full color lighting
	main._apply_twist_lighting()
	await get_tree().create_timer(lighting_fade).timeout

	# 切换摄像机 / Switch camera
	var cam_data: Dictionary = twist.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2, 3))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		await _switch_camera(cam_pos, cam_look, camera_transition)

	# 显示反转旁白 / Show twist narration
	var narration: String = twist.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	# 生成揭示物 / Spawn reveal object
	var visual_effect: String = twist.get("visual_effect", "")
	if visual_effect == "letter_appear":
		var letter: Node3D = main._spawn_reveal_object()
		main.add_child(letter)
		await get_tree().create_timer(2.5).timeout

	# 显示揭示文字 / Show reveal text
	var reveal_text: String = twist.get("reveal_text", "")
	if not reveal_text.is_empty():
		main._show_narration(reveal_text)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()


# ============================================================================
# _play_emotion_lines_interactive() — 交互式情感台词
# ============================================================================
func _play_emotion_lines_interactive() -> void:
	var lines: Array = main.emotion_lines_data

	for line in lines:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	main._clear_dialogue()


# ============================================================================
# _show_click_hint(text) — 显示点击提示
# ============================================================================
func _show_click_hint(text: String = "点击继续 / Click to continue") -> void:
	main.narration_label.text = text
	main.narration_label.modulate.a = 0.6
	var tween := create_tween()
	tween.set_loops(3)
	tween.tween_property(main.narration_label, "modulate:a", 0.25, 0.6)
	tween.tween_property(main.narration_label, "modulate:a", 0.6, 0.6)


# ============================================================================
# _wait_for_click() — 等待用户点击
# ============================================================================
func _wait_for_click() -> void:
	_waiting_for_click = true
	while _waiting_for_click:
		await get_tree().process_frame
	main.narration_label.text = ""
	main.narration_label.modulate.a = 0.0


# ============================================================================
# _input(event) — 处理输入事件
# ============================================================================
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return

	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _is_typing:
				_skip_typing = true
			elif _waiting_for_click:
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
# _typewriter_dialogue(speaker, text) — 打字机对话（可加速）
# ============================================================================
func _typewriter_dialogue(speaker_index: int, text: String) -> void:
	var name: String = main._get_character_name(speaker_index)
	main.speaker_label.text = name
	main.dialogue_box.text = text
	main.dialogue_box.visible_characters = 0

	_is_typing = true
	_skip_typing = false
	var speed: float = dialogue_speed

	for i in range(text.length()):
		if _skip_typing:
			main.dialogue_box.visible_characters = -1
			_skip_typing = false
			_is_typing = false
			return
		main.dialogue_box.visible_characters = i + 1
		await get_tree().create_timer(speed).timeout

	main.dialogue_box.visible_characters = -1
	_is_typing = false


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[gameplay] 清理 / Cleanup")
