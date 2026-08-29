# ============================================================================
# cinematic.gd — 视频编排脚本（Movie Maker 模式）
# cinematic.gd — Video Orchestration Script (Movie Maker Mode)
# ============================================================================
# 仅在视频模式（Engine.is_in_movie_maker_mode() == true）下激活
# Active only in video mode (Engine.is_in_movie_maker_mode() == true)
#
# 职责 / Responsibilities:
#   1. 按摄像机角度序列平滑切换 / Switch camera angles smoothly
#   2. 协调卖点文字显示时机 / Coordinate selling point display timing
#   3. 录制结束后自动退出 / Auto-quit after recording completes
# ============================================================================

extends Node

# === 摄像机角度序列 / Camera Angle Sequence ===
# 每个元素: {"position": Vector3, "look_at": Vector3, "duration": float, "label": String}
# Each element: position, look_at target, duration, optional label
var camera_angles: Array = []

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 内部状态 / Internal State ===
var _camera: Camera3D = null


# ============================================================================
# start_sequence(main_node) — 启动视频编排序列
# start_sequence(main_node) — Start the video orchestration sequence
# ============================================================================
# 由 main.gd 在视频模式下调用 / Called by main.gd in video mode
func start_sequence(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera

	# 设置摄像机角度 / Setup camera angles
	_setup_camera_angles()

	# 确保摄像机为当前摄像机 / Ensure camera is current
	_camera.current = true

	# 并行播放：摄像机序列 + 卖点文字 / Parallel: camera sequence + selling points
	# 使用并行 await 同时执行两条时间线 / Use parallel await for two timelines
	var camera_task := _play_camera_sequence()
	var selling_point_task := main._show_selling_points()

	# 等待两者完成 / Wait for both to complete
	await camera_task
	await selling_point_task

	# 录制结束，自动退出 / Recording complete, auto-quit
	print("[cinematic] 录制完成，退出 / Recording complete, quitting")
	get_tree().quit()


# ============================================================================
# _setup_camera_angles() — 设置摄像机角度序列
# _setup_camera_angles() — Setup camera angle sequence
# ============================================================================
# BLOCK: camera_angles
func _setup_camera_angles() -> void:
	# AI_FILL: camera_angles
	# 以下为示例角度，AI 应替换为实际摄像机序列
	# Below are sample angles; AI should replace with actual camera sequence

	camera_angles = [
		{"position": Vector3(0, 2.5, 5), "look_at": Vector3.ZERO, "duration": 4.0, "label": "正面 / Front"},
		{"position": Vector3(4, 1.5, 3), "look_at": Vector3.ZERO, "duration": 4.0, "label": "右侧 / Right Side"},
		{"position": Vector3(0, 5, 0.5), "look_at": Vector3.ZERO, "duration": 3.0, "label": "俯视 / Top View"},
		{"position": Vector3(-4, 1.5, 3), "look_at": Vector3.ZERO, "duration": 4.0, "label": "左侧 / Left Side"},
		{"position": Vector3(2, 1, 4), "look_at": Vector3.ZERO, "duration": 4.0, "label": "特写 / Close-up"},
		{"position": Vector3(0, 2.5, 5), "look_at": Vector3.ZERO, "duration": 3.0, "label": "回归正面 / Return Front"},
	]
# END BLOCK: camera_angles


# ============================================================================
# _play_camera_sequence() — 播放摄像机切换序列
# _play_camera_sequence() — Play camera switching sequence
# ============================================================================
func _play_camera_sequence() -> void:
	for i in range(camera_angles.size()):
		var angle: Dictionary = camera_angles[i]
		var target_pos: Vector3 = angle.get("position", Vector3(0, 2, 5))
		var look_at: Vector3 = angle.get("look_at", Vector3.ZERO)
		var duration: float = angle.get("duration", 3.0)
		var label: String = angle.get("label", "")

		print("[cinematic] 角度 %d: %s / Angle %d: %s" % [i, label, i, label])

		# 平滑移动摄像机到目标位置 / Smoothly move camera to target position
		await _tween_camera_to(target_pos, look_at, duration)


# ============================================================================
# _tween_camera_to(target_pos, look_at, duration) — 平滑移动摄像机
# _tween_camera_to(target_pos, look_at, duration) — Smoothly move camera
# ============================================================================
# 使用 Tween + tween_method 同时插值位置和朝向
# Uses Tween + tween_method to interpolate position and orientation simultaneously
func _tween_camera_to(target_pos: Vector3, look_at: Vector3, duration: float) -> void:
	var start_pos: Vector3 = _camera.global_position
	var start_basis: Basis = _camera.global_transform.basis

	# 计算目标朝向 / Calculate target orientation
	var target_transform := Transform3D()
	target_transform = target_transform.looking_at(target_pos - look_at, Vector3.UP)
	# 注意：looking_at 使 -Z 朝向 look_at 方向，但我们需要从 pos 看向 look_at
	# Note: looking_at orients -Z toward look_at, but we need to look from pos toward look_at
	# 所以用 look_at 函数更直观 / So use look_at function for clarity
	var target_basis := Basis()
	# 临时变换用于计算朝向 / Temp transform for orientation calculation
	var tmp := Transform3D()
	tmp.origin = target_pos
	tmp = tmp.looking_at(look_at, Vector3.UP)
	target_basis = tmp.basis

	# 创建 Tween 插值 / Create Tween interpolation
	var tween := create_tween()
	tween.tween_method(
		_tween_camera_callback,
		0.0,  # 起始进度 / Start progress
		1.0,  # 结束进度 / End progress
		duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 存储插值参数 / Store interpolation parameters
	_tween_data = {
		"start_pos": start_pos,
		"target_pos": target_pos,
		"start_basis": start_basis,
		"target_basis": target_basis,
	}

	await tween.finished


# === Tween 回调数据 / Tween Callback Data ===
var _tween_data: Dictionary = {}

# ============================================================================
# _tween_camera_callback(t) — Tween 回调：更新摄像机位置和朝向
# _tween_camera_callback(t) — Tween callback: update camera position & orientation
# ============================================================================
# t: 0.0 ~ 1.0 插值进度 / interpolation progress
func _tween_camera_callback(t: float) -> void:
	if not _camera or _tween_data.is_empty():
		return

	var start_pos: Vector3 = _tween_data["start_pos"]
	var target_pos: Vector3 = _tween_data["target_pos"]
	var start_basis: Basis = _tween_data["start_basis"]
	var target_basis: Basis = _tween_data["target_basis"]

	# 球面插值朝向 + 线性插值位置 / Slerp orientation + lerp position
	_camera.global_position = start_pos.lerp(target_pos, t)
	_camera.global_transform.basis = start_basis.slerp(target_basis, t)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[cinematic] 清理 / Cleanup")
