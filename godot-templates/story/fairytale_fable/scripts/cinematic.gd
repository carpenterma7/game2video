# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 多摄像机机位切换（童话全景/角色特写/分支抉择）
#      Multi-camera switching (wide fairytale / character close-up / choice shot)
#   2. 打字机对话效果（欢快体）/ Typewriter dialogue effect (cheerful style)
#   3. 旁白显示/隐藏 / Narration show/hide
#   4. 动物角色动作执行（蹦跳 hop / 行走 walk / 挥手 wave）
#      Animal actions (hop / walk / wave)
#   5. 分支点自动选择（默认第一个选项=帮助）/ Auto-select at branches (first = help)
#   6. 录制结束后自动退出 / Auto-quit after recording
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.03      # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 0.8    # 摄像机切换时长(秒) / Camera transition duration (sec)
var scene_pause: float = 0.4          # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.2       # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 3.0   # 旁白显示时长(秒) / Narration display duration (sec)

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
# BLOCK: quest
func _setup_cinematic() -> void:
	# AI_FILL: quest
	# AI 可调整视频编排参数（打字机速度、摄像机切换时长等）
	# AI can adjust cinematic parameters (typewriter speed, camera transition, etc.)

	dialogue_speed = 0.03        # 打字机速度：童话欢快稍快 / Typewriter speed: faster for cheerful
	camera_transition = 0.8      # 摄像机切换时长 / Camera transition duration
	scene_pause = 0.4            # 场景间暂停 / Pause between scenes
	dialogue_pause = 1.2         # 对话行间暂停 / Pause between dialogue lines
	narration_duration = 3.0     # 旁白显示时长 / Narration display duration
# END BLOCK: quest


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
			# 视频模式：自动选择第一个选项（帮助）
			# Video mode: auto-select first option (help)
			print("[cinematic] 分支点 %s，自动选择帮助 / Branch %s, auto-select help" % [branch_id, branch_id])

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_scene(scene) — 播放单个场景 / Play a single scene
# ============================================================================
func _play_scene(scene: Dictionary) -> void:
	# 切换摄像机 / Switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 3, 7))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3(0, 1, 0))
		await _switch_camera(cam_pos, cam_look, camera_transition)

	# 显示旁白 / Show narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	# 执行动物动作 / Execute animal actions
	var actions: Array = scene.get("actions", [])
	for action in actions:
		await _execute_action(action)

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
# _execute_action(action) — 执行动物动作 / Execute animal action
# ============================================================================
# 支持动作 / Supported actions: walk(行走) / turn(转身) / wave(挥手) / hop(蹦跳)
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
			var duration: float = action.get("duration", 1.5)
			var tween := create_tween()
			tween.tween_property(char_node, "position", target, duration)
			await tween.finished
		"turn":
			# 转向 / Turn to face direction
			var target_angle: float = action.get("angle", 0.0)
			char_node.rotation.y = target_angle
		"wave":
			# 挥手（简单缩放动画）/ Wave (simple scale animation)
			var tween := create_tween()
			tween.tween_property(char_node, "scale:y", 1.15, 0.15)
			tween.tween_property(char_node, "scale:y", 1.0, 0.15)
			tween.set_loops(3)
		"hop":
			# 蹦跳（Y轴弹跳+水平移动）/ Hop (Y bounce + horizontal move)
			var target: Vector3 = action.get("target", char_node.position)
			var duration: float = action.get("duration", 0.8)
			var start_pos: Vector3 = char_node.position
			var tween := create_tween()
			tween.tween_property(char_node, "position", target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			# 上下弹跳 / Up-down bounce
			tween.set_parallel(true)
			tween.tween_property(char_node, "position:y", start_pos.y + 0.6, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await tween.finished
			# 落地 / Land
			char_node.position.y = target.y


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
