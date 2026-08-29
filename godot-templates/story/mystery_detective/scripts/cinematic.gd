# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 现场全景机位 / Scene panorama camera
#   2. 证据特写镜头 / Evidence close-up shots
#   3. 嫌疑人逐一审视机位 / Suspect review camera
#   4. 推理揭示机位 / Deduction reveal camera
#   5. 冷静旁白显示 / Calm narration display
#   6. 打字机对话效果 / Typewriter dialogue effect
#   7. 录制结束后自动退出 / Auto-quit after recording
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.04       # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 1.5     # 摄像机切换时长(秒) / Camera transition duration (sec)
var scene_pause: float = 0.8           # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.5        # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 4.0    # 旁白显示时长(秒) / Narration display duration (sec)
var evidence_closeup_duration: float = 3.0  # 证据特写时长(秒) / Evidence close-up duration (sec)
var suspect_review_duration: float = 3.0   # 嫌疑人审视时长(秒) / Suspect review duration (sec)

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
	# AI 可调整视频编排参数
	# AI can adjust cinematic parameters

	dialogue_speed = 0.04             # 打字机速度 / Typewriter speed
	camera_transition = 1.5           # 摄像机切换时长 / Camera transition duration
	scene_pause = 0.8                 # 场景间暂停 / Pause between scenes
	dialogue_pause = 1.5              # 对话行间暂停 / Pause between dialogue lines
	narration_duration = 4.0          # 旁白显示时长 / Narration display duration
	evidence_closeup_duration = 3.0   # 证据特写时长 / Evidence close-up duration
	suspect_review_duration = 3.0     # 嫌疑人审视时长 / Suspect review duration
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
			# 视频模式：自动选择第一个选项（正确指控）/ Video mode: auto-select first option (correct)
			print("[cinematic] 分支点 %s，自动选择 / Branch %s, auto-select" % [branch_id, branch_id])

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_scene(scene) — 播放单个场景 / Play a single scene
# ============================================================================
func _play_scene(scene: Dictionary) -> void:
	# 检查是否为推理揭示场景 / Check if this is a deduction reveal scene
	var is_deduction: bool = scene.get("deduction_reveal", false)
	if is_deduction:
		await _play_deduction_reveal(scene)
		return

	# 检查是否为证据特写场景 / Check if this is an evidence close-up scene
	var ev_index: int = scene.get("evidence_focus", -1)
	if ev_index >= 0:
		await _play_evidence_closeup(scene, ev_index)
		return

	# 检查是否为嫌疑人审视场景 / Check if this is a suspect review scene
	var suspect_index: int = scene.get("suspect_review", -1)
	if suspect_index >= 0:
		await _play_suspect_review(scene, suspect_index)
		return

	# 普通场景：切换摄像机 / Normal scene: switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 3, 7))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 50.0)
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
# _play_evidence_closeup(scene, ev_index) — 证据特写镜头 / Evidence close-up shot
# ============================================================================
func _play_evidence_closeup(scene: Dictionary, ev_index: int) -> void:
	# 切换到证据特写机位（窄 FOV）/ Switch to evidence close-up camera (narrow FOV)
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1, 1.5))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 25.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示证据旁白 / Show evidence narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)

	# 特写停留 / Hold close-up
	await get_tree().create_timer(evidence_closeup_duration).timeout

	# 隐藏旁白 / Hide narration
	await main._hide_narration()

	# 视频模式自动收集证据 / Video mode auto-collects evidence
	if ev_index < main.evidence_list.size():
		main._collect_evidence(main.evidence_list[ev_index])


# ============================================================================
# _play_suspect_review(scene, suspect_index) — 嫌疑人审视镜头 / Suspect review shot
# ============================================================================
func _play_suspect_review(scene: Dictionary, suspect_index: int) -> void:
	# 切换到嫌疑人审视机位 / Switch to suspect review camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1.8, 2))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 35.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示嫌疑人信息旁白 / Show suspect info narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)

	# 播放嫌疑人对话 / Play suspect dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	# 嫌疑人审视停留 / Hold suspect review
	await get_tree().create_timer(suspect_review_duration).timeout

	await main._hide_narration()
	main._clear_dialogue()


# ============================================================================
# _play_deduction_reveal(scene) — 推理揭示场景 / Deduction reveal scene
# ============================================================================
func _play_deduction_reveal(scene: Dictionary) -> void:
	# 推理揭示：缓慢推进到中景 / Deduction reveal: slow push to medium shot
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 2.5, 5))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 45.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示推理旁白 / Show deduction narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	# 播放推理对话 / Play deduction dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	# 显示完整真相推理 / Show full truth deduction
	if not main.truth_text.is_empty():
		main._show_narration(main.truth_text)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	main._clear_dialogue()


# ============================================================================
# _switch_camera(pos, look_at, duration, fov) — 切换摄像机位置与FOV
# _switch_camera(pos, look_at, duration, fov) — Switch camera position and FOV
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float, fov: float = 50.0) -> void:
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
		"point":
			# 指向（推理时指向凶手）/ Point (point at killer during deduction)
			var target_angle: float = action.get("angle", 0.0)
			char_node.rotation.y = target_angle
			var tween := create_tween()
			tween.tween_property(char_node, "scale", Vector3(1.05, 1.05, 1.05), 0.3)
			tween.tween_property(char_node, "scale", Vector3.ONE, 0.3)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
