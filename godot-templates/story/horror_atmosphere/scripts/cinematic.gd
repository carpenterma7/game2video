# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 第一人称缓推镜头 / First-person slow push camera
#   2. 闪烁灯光集成 / Flickering light integration
#   3. 惊吓触发场景播放（调用 main._trigger_scare）/ Scare trigger playback
#   4. 真相揭示场景播放（显示 main.reveal_text）/ Reveal scene playback
#   5. 打字机对话效果 / Typewriter dialogue effect
#   6. 旁白显示/隐藏 / Narration show/hide
#   7. 分支点自动选择（默认第一个选项）/ Auto-select at branches (first option)
#   8. 录制结束后自动退出 / Auto-quit after recording
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.05       # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 1.5     # 摄像机切换时长(秒) / Camera transition duration (sec)
var scene_pause: float = 0.8           # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.8        # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 3.5    # 旁白显示时长(秒) / Narration display duration (sec)
var scare_push_duration: float = 2.0   # 惊吓缓推时长(秒) / Scare slow-push duration (sec)
var scare_hold_duration: float = 1.5   # 惊吓停留时长(秒) / Scare hold duration (sec)
var reveal_duration: float = 4.0       # 真相揭示时长(秒) / Reveal display duration (sec)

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
# BLOCK: script
func _setup_cinematic() -> void:
	# AI_FILL: script
	# AI 可调整视频编排参数（打字机速度、摄像机切换时长、惊吓缓推等）
	# AI can adjust cinematic parameters (typewriter speed, camera transition, scare push, etc.)

	dialogue_speed = 0.05           # 打字机速度：越小越快 / Typewriter speed: smaller = faster
	camera_transition = 1.5         # 摄像机切换时长 / Camera transition duration
	scene_pause = 0.8               # 场景间暂停 / Pause between scenes
	dialogue_pause = 1.8            # 对话行间暂停 / Pause between dialogue lines
	narration_duration = 3.5        # 旁白显示时长 / Narration display duration
	scare_push_duration = 2.0       # 惊吓缓推时长 / Scare slow-push duration
	scare_hold_duration = 1.5       # 惊吓停留时长 / Scare hold duration
	reveal_duration = 4.0           # 真相揭示时长 / Reveal display duration
# END BLOCK: script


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

		# 检查分支点 / Check for branch point
		var branch_id: String = scene.get("branch", "")
		if not branch_id.is_empty():
			# 视频模式：自动选择第一个选项 / Video mode: auto-select first option
			print("[cinematic] 分支点 %s，自动选择 / Branch %s, auto-select" % [branch_id, branch_id])

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_scene(scene) — 播放单个场景 / Play a single scene
# ============================================================================
func _play_scene(scene: Dictionary) -> void:
	# 检查是否为真相揭示场景 / Check if this is a reveal scene
	var is_reveal: bool = scene.get("reveal_scene", false)
	if is_reveal:
		await _play_reveal_scene(scene)
		return

	# 检查是否为惊吓触发场景 / Check if this is a scare trigger scene
	var scare_index: int = scene.get("scare_trigger", -1)
	if scare_index >= 0:
		await _play_scare_scene(scene, scare_index)
		return

	# 普通场景：切换摄像机 / Normal scene: switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1.6, 4))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3(0, 1.6, 0))
		var cam_fov: float = cam_data.get("fov", 60.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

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
# _play_scare_scene(scene, scare_index) — 惊吓触发场景 / Scare trigger scene
# ============================================================================
# 第一人称缓推接近惊吓点，到达后触发惊吓效果
# First-person slow push toward scare point, then trigger scare effect on arrival
func _play_scare_scene(scene: Dictionary, scare_index: int) -> void:
	# 获取惊吓点位置 / Get scare point position
	var scare_pos: Vector3 = Vector3.ZERO
	if scare_index < main.scare_points_list.size():
		scare_pos = main.scare_points_list[scare_index].global_position

	# 切换到场景摄像机机位 / Switch to scene camera position
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1.6, 2))
		var cam_look: Vector3 = cam_data.get("look_at", scare_pos)
		var cam_fov: float = cam_data.get("fov", 50.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示惊吓旁白（营造紧张）/ Show scare narration (build tension)
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)

	# 第一人称缓推：缓慢推向惊吓点 / First-person slow push toward scare point
	var push_target: Vector3 = scare_pos + Vector3(0, 0.6, 1.5)
	await _switch_camera(push_target, scare_pos, scare_push_duration, 45.0)

	# 停留一拍（悬念最大化）/ Hold for maximum suspense
	await get_tree().create_timer(0.3).timeout

	# 触发惊吓效果 / Trigger scare effect
	if scare_index < main.scare_points_list.size():
		main._trigger_scare(main.scare_points_list[scare_index])

	# 惊吓停留 / Hold scare
	await get_tree().create_timer(scare_hold_duration).timeout

	# 隐藏旁白 / Hide narration
	await main._hide_narration()

	# 播放惊吓后对话 / Play post-scare dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	main._clear_dialogue()


# ============================================================================
# _play_reveal_scene(scene) — 真相揭示场景 / Reveal scene
# ============================================================================
# 天亮视角（拉高拉远），显示真相揭示文本
# Dawn view (pull up and back), show reveal truth text
func _play_reveal_scene(scene: Dictionary) -> void:
	# 切换到揭示机位（高位俯视，象征天亮）/ Switch to reveal camera (high angle, symbolizing dawn)
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2, 6))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 50.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示揭示旁白 / Show reveal narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	# 播放揭示对话 / Play reveal dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	# 显示完整真相揭示文本 / Show full reveal truth text
	if not main.reveal_text.is_empty():
		main._show_narration(main.reveal_text)
		await get_tree().create_timer(reveal_duration).timeout
		await main._hide_narration()

	main._clear_dialogue()


# ============================================================================
# _switch_camera(pos, look_at, duration, fov) — 切换摄像机位置与FOV
# _switch_camera(pos, look_at, duration, fov) — Switch camera position and FOV
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float, fov: float = 60.0) -> void:
	var start_pos: Vector3 = _camera.global_position
	var start_basis: Basis = _camera.global_transform.basis
	var start_fov: float = _camera.fov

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
		"start_fov": start_fov,
		"target_fov": fov,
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
	var start_fov: float = _tween_data["start_fov"]
	var target_fov: float = _tween_data["target_fov"]
	_camera.global_position = start_pos.lerp(target_pos, t)
	_camera.global_transform.basis = start_basis.slerp(target_basis, t)
	_camera.fov = lerpf(start_fov, target_fov, t)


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
		"tremble":
			# 颤抖（恐惧效果）/ Tremble (fear effect)
			var tween := create_tween()
			for j in range(6):
				tween.tween_property(char_node, "position:x", char_node.position.x + 0.06, 0.04)
				tween.tween_property(char_node, "position:x", char_node.position.x - 0.06, 0.04)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
