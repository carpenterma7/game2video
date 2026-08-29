# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 治愈系日常视频编排：场景流转 + 治愈旁白 + 情绪视觉元素
# Healing daily video: scene transitions + healing narration + mood visuals
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 视频编排参数 / Cinematic Parameters ===
var camera_transition: float = 2.0    # 摄像机切换时长(秒) / Camera transition (sec)
var scene_pause: float = 1.0          # 场景间暂停(秒) / Pause between scenes (sec)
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

	# 播放所有日常场景 / Play all daily scenes
	await _play_all_scenes()

	# 录制结束，自动退出 / Recording complete, auto-quit
	print("[cinematic] 录制完成，退出 / Recording complete, quitting")
	get_tree().quit()


# ============================================================================
# _play_all_scenes() — 播放所有日常场景 / Play all daily scenes
# ============================================================================
func _play_all_scenes() -> void:
	var scenes: Array = main.daily_scenes_data
	var narrations: Array = main.narration_data

	for i in range(scenes.size()):
		var scene: Dictionary = scenes[i]
		print("[cinematic] 场景 %d: %s / Scene %d: %s" % [i, scene.get("name", ""), i, scene.get("name", "")])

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
			var narration_text: String = narrations[i]
			main._show_narration(narration_text)
			await get_tree().create_timer(narration_duration).timeout
			await main._hide_narration()

		# 场景间暂停 / Pause between scenes
		await get_tree().create_timer(scene_pause).timeout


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
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
