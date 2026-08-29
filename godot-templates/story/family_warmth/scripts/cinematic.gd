# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 亲情温暖视频编排：回忆场景（怀旧色调）→ 情感反转（全彩揭示）→ 关键台词
# Family warmth video: memory scenes (sepia) → emotional twist (full color) → key lines
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var dialogue_speed: float = 0.05      # 打字机每字延迟(秒) / Typewriter char delay (sec)
var camera_transition: float = 1.5    # 摄像机切换时长(秒) / Camera transition (sec)
var scene_pause: float = 1.0          # 场景间暂停(秒) / Pause between scenes (sec)
var dialogue_pause: float = 1.8       # 对话行间暂停(秒) / Pause between dialogue lines (sec)
var narration_duration: float = 4.0   # 旁白显示时长(秒) / Narration display duration (sec)
var lighting_fade: float = 1.5        # 灯光过渡时长(秒) / Lighting transition (sec)

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _tween_data: Dictionary = {}


# ============================================================================
# start_sequence(main_node) — 启动视频编排序列
# ============================================================================
func start_sequence(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera
	_camera.current = true

	# 第一阶段：播放回忆场景 / Phase 1: play memory scenes
	await _play_memory_scenes()

	# 第二阶段：情感反转 / Phase 2: emotional twist
	await _play_twist()

	# 第三阶段：关键情感台词 / Phase 3: key emotion lines
	await _play_emotion_lines()

	# 录制结束，自动退出 / Recording complete, auto-quit
	print("[cinematic] 录制完成，退出 / Recording complete, quitting")
	get_tree().quit()


# ============================================================================
# _play_memory_scenes() — 播放回忆场景 / Play memory scenes
# ============================================================================
func _play_memory_scenes() -> void:
	var scenes: Array = main.memory_scenes_data

	for i in range(scenes.size()):
		var scene: Dictionary = scenes[i]
		print("[cinematic] 回忆场景 %d: %s / Memory %d: %s" % [i, scene.get("name", ""), i, scene.get("name", "")])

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

		main._clear_dialogue()
		await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_twist() — 播放情感反转 / Play emotional twist
# ============================================================================
func _play_twist() -> void:
	var twist: Dictionary = main.twist_data
	print("[cinematic] 情感反转: %s / Twist: %s" % [twist.get("scene_name", ""), twist.get("scene_name", "")])

	# 清除年代标签 / Clear era label
	main._show_era("")

	# 反转前暂停 / Pause before reveal
	var pause_before: float = twist.get("pause_before_reveal", 2.0)
	await get_tree().create_timer(pause_before).timeout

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

	# 生成揭示物（信件）/ Spawn reveal object (letter)
	var visual_effect: String = twist.get("visual_effect", "")
	if visual_effect == "letter_appear":
		var letter: Node3D = main._spawn_reveal_object()
		main.add_child(letter)
		await get_tree().create_timer(3.0).timeout

	# 显示揭示文字 / Show reveal text
	var reveal_text: String = twist.get("reveal_text", "")
	if not reveal_text.is_empty():
		main._show_narration(reveal_text)
		await get_tree().create_timer(narration_duration).timeout
		await main._hide_narration()

	await get_tree().create_timer(scene_pause).timeout


# ============================================================================
# _play_emotion_lines() — 播放关键情感台词 / Play key emotion lines
# ============================================================================
func _play_emotion_lines() -> void:
	var lines: Array = main.emotion_lines_data
	print("[cinematic] 播放情感台词 / Playing emotion lines: %d 条" % lines.size())

	for line in lines:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		var emotion: String = line.get("emotion", "")
		print("[cinematic] 情感台词 [%s] / Emotion line [%s]: %s" % [emotion, emotion, text])
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	main._clear_dialogue()


# ============================================================================
# _switch_camera(pos, look_at, duration) — 切换摄像机位置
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
# _typewriter_dialogue(speaker, text) — 打字机对话效果
# ============================================================================
func _typewriter_dialogue(speaker_index: int, text: String) -> void:
	var name: String = main._get_character_name(speaker_index)
	main.speaker_label.text = name
	main.dialogue_box.text = text
	main.dialogue_box.visible_characters = 0

	for i in range(text.length()):
		main.dialogue_box.visible_characters = i + 1
		await get_tree().create_timer(dialogue_speed).timeout

	main.dialogue_box.visible_characters = -1


# ============================================================================
# _execute_action(action) — 执行角色动作
# ============================================================================
func _execute_action(action: Dictionary) -> void:
	var char_index: int = action.get("character", 0)
	var action_type: String = action.get("action", "")

	if char_index < 0 or char_index >= main.characters_list.size():
		return

	var char_node: Node3D = main.characters_list[char_index]

	match action_type:
		"walk":
			var target: Vector3 = action.get("target", Vector3.ZERO)
			var duration: float = action.get("duration", 2.0)
			var tween := create_tween()
			tween.tween_property(char_node, "position", target, duration)
		"turn":
			var target_angle: float = action.get("angle", 0.0)
			var tween := create_tween()
			tween.tween_property(char_node, "rotation:y", target_angle, 1.0)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
