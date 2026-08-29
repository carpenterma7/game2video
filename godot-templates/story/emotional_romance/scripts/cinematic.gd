# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 场景地点转换（灯光+氛围色）/ Location transitions (lighting + mood color)
#   2. 多摄像机机位切换 / Multi-camera switching
#   3. 打字机对话效果 / Typewriter dialogue effect
#   4. 旁白显示/隐藏 / Narration show/hide
#   5. 角色动作执行 / Character action execution
#   6. 录制结束后自动退出 / Auto-quit after recording
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.05      # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 1.2    # 摄像机切换时长(秒) / Camera transition duration (sec)
var scene_pause: float = 0.8          # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.5       # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 3.5   # 旁白显示时长(秒) / Narration display duration (sec)

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _tween_data: Dictionary = {}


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
func _setup_cinematic() -> void:
	# 情感爱情节奏：稍慢的打字机，较长的旁白 / Romance pace: slower typewriter, longer narration
	dialogue_speed = 0.05        # 打字机速度：越小越快 / Typewriter speed: smaller = faster
	camera_transition = 1.2      # 摄像机切换时长（柔和过渡）/ Camera transition (smooth)
	scene_pause = 0.8            # 场景间暂停 / Pause between scenes
	dialogue_pause = 1.5         # 对话行间暂停 / Pause between dialogue lines
	narration_duration = 3.5     # 旁白显示时长 / Narration display duration


# ============================================================================
# _play_all_scenes() — 播放所有场景 / Play all scenes
# ============================================================================
func _play_all_scenes() -> void:
	var script_data: Array = main.script_data

	for i in range(script_data.size()):
		var scene: Dictionary = script_data[i]
		print("[cinematic] 场景 %d: %s / Scene %d: %s" % [i, scene.get("scene", ""), i, scene.get("scene", "")])

		# 播放单个场景 / Play single scene
		await _play_scene(scene)

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_scene(scene) — 播放单个场景 / Play a single scene
# ============================================================================
func _play_scene(scene: Dictionary) -> void:
	# 应用场景地点（灯光+氛围）/ Apply location (lighting + atmosphere)
	var location_name: String = scene.get("location", "")
	if not location_name.is_empty():
		main._apply_location(location_name)
		# 灯光过渡暂停 / Brief pause for lighting transition
		await get_tree().create_timer(0.5).timeout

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
			var tween := create_tween()
			tween.tween_property(char_node, "rotation:y", target_angle, 0.8)
		"approach":
			# 靠近另一个角色 / Approach another character
			var target_char: int = action.get("target_char", 1)
			if target_char >= 0 and target_char < main.characters_list.size():
				var other_pos: Vector3 = main.characters_list[target_char].position
				var approach_pos: Vector3 = other_pos + Vector3(0.8, 0, 0)
				var duration: float = action.get("duration", 2.0)
				var tween := create_tween()
				tween.tween_property(char_node, "position", approach_pos, duration)
		"lean":
			# 倾身（轻微前倾）/ Lean forward slightly
			var tween := create_tween()
			tween.tween_property(char_node, "rotation:x", -0.1, 0.5)
			tween.tween_property(char_node, "rotation:x", 0.0, 0.5)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
