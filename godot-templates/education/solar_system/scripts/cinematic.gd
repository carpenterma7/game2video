# ============================================================================
# cinematic.gd — 视频编排器 / Video Orchestrator
# 负责视频模式下的摄像机巡游、动画播放与旁白时序
# Handles camera tour, animation playback and narration timing in video mode
# ============================================================================
extends Node

# --- 信号 / Signals ---
# 巡游完成信号 / Tour finished signal
signal tour_finished

# --- 内部引用 / Internal references ---
var _camera: Camera3D
var _animation_player: AnimationPlayer
var _planets_container: Node

# 默认巡游时长（秒）/ Default tour duration (seconds)
var tour_duration: float = 60.0


# ============================================================================
# setup() — 初始化编排器 / Initialize orchestrator
# ============================================================================
func setup(camera: Camera3D, anim_player: AnimationPlayer, planets: Node) -> void:
	# 绑定节点引用 / Bind node references
	_camera = camera
	_animation_player = anim_player
	_planets_container = planets


# ============================================================================
# play_tour() — 播放摄像机巡游 / Play camera tour
# 视频模式主入口，AI 填充摄像机路径关键帧
# Video mode main entry, AI fills camera path keyframes
# ============================================================================
func play_tour(camera: Camera3D, anim_player: AnimationPlayer, planets: Node) -> void:
	# 确保引用已绑定 / Ensure references are bound
	_camera = camera
	_animation_player = anim_player
	_planets_container = planets

	# AI_FILL: camera_path — 摄像机巡游路径关键帧
	# AI_FILL: camera_path — camera tour path keyframes
	#
	# BLOCK: camera_path — AI 在此填充摄像机路径数据
	# BLOCK: camera_path — AI fills camera path data here
	#
	# 示例 / Example:
	# var path_points = [
	#     {"pos": Vector3(0, 30, 0), "look_at": Vector3.ZERO, "duration": 3.0},
	#     {"pos": Vector3(10, 5, 10), "look_at": Vector3(3, 0, 0), "duration": 5.0},
	#     {"pos": Vector3(0, 3, 6), "look_at": Vector3(4.5, 0, 0), "duration": 5.0},
	#     ...
	# ]
	# for point in path_points:
	#     await _move_camera_to(point["pos"], point["look_at"], point["duration"])

	# 默认行为：等待巡游时长后结束 / Default: wait for tour duration then finish
	await get_tree().create_timer(tour_duration).timeout

	# 发送完成信号 / Emit finished signal
	tour_finished.emit()


# ============================================================================
# _move_camera_to() — 平滑移动摄像机 / Smoothly move camera
# ============================================================================
func _move_camera_to(target_pos: Vector3, target_look: Vector3, duration: float) -> void:
	# 用 Tween 平滑移动摄像机 / Use Tween to smoothly move camera
	var tween := create_tween()
	tween.set_parallel(true)

	# 移动位置 / Move position
	tween.tween_property(_camera, "global_position", target_pos, duration)
	tween.tween_method(
		func(look_target: Vector3) -> void: _camera.look_at(look_target),
		_camera.global_position + _camera.global_transform.basis.z * -10.0,
		target_look,
		duration
	)

	# 等待 Tween 完成 / Wait for tween to finish
	await tween.finished


# ============================================================================
# play_narration_segment() — 播放旁白片段 / Play narration segment
# ============================================================================
func play_narration_segment(text: String, duration: float) -> void:
	# 在视频模式中显示旁白字幕（用 await 控制时序）
	# Show narration subtitle in video mode (use await for timing)
	# 注意：视频模式不要等待用户输入 / Note: don't wait for user input in video mode

	# TODO: AI 可在此处添加字幕显示逻辑 / AI can add subtitle display logic here
	await get_tree().create_timer(duration).timeout
