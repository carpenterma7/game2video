# ============================================================================
# cinematic.gd — 视频编排器 / Video Orchestrator
# 负责视频模式下的柱体增长动画、摄像机移动与旁白时序
# Handles bar growth animation, camera movement and narration timing in video mode
# ============================================================================
extends Node

# --- 信号 / Signals ---
# 动画完成信号 / Animation finished signal
signal animation_finished

# --- 内部引用 / Internal references ---
var _bars: Array[Node] = []
var _data: Array = []
var _camera: Camera3D
var _animation_player: AnimationPlayer

# 默认动画时长（秒）/ Default animation duration (seconds)
var total_duration: float = 30.0

# 数值到高度的缩放 / Value to height scale
const HEIGHT_SCALE: float = 0.5


# ============================================================================
# setup() — 初始化编排器 / Initialize orchestrator
# ============================================================================
func setup(bars: Array[Node], data: Array, camera: Camera3D, anim_player: AnimationPlayer) -> void:
	# 绑定引用 / Bind references
	_bars = bars
	_data = data
	_camera = camera
	_animation_player = anim_player


# ============================================================================
# play_growth_animation() — 播放柱体增长动画 / Play bar growth animation
# 视频模式主入口，AI 填充增长动画时序
# Video mode main entry, AI fills growth animation timing
# ============================================================================
func play_growth_animation(bars: Array[Node], data: Array, camera: Camera3D, anim_player: AnimationPlayer) -> void:
	# 确保引用已绑定 / Ensure references are bound
	_bars = bars
	_data = data
	_camera = camera
	_animation_player = anim_player

	# AI_FILL: animation_timing — 增长动画时序
	# AI_FILL: animation_timing — growth animation timing
	#
	# BLOCK: animation_timing — AI 在此填充增长动画时序
	# BLOCK: animation_timing — AI fills growth animation timing here
	#
	# 示例 / Example:
	# var timing = [
	#     {"index": 0, "delay": 0.0, "duration": 1.0},
	#     {"index": 1, "delay": 0.5, "duration": 1.0},
	#     {"index": 2, "delay": 1.0, "duration": 1.0},
	#     {"index": 3, "delay": 1.5, "duration": 1.0},
	#     {"index": 4, "delay": 2.0, "duration": 1.0},
	# ]
	#
	# # 启动所有柱体的增长（带延迟）/ Start all bar growth (with delay)
	# var tweens: Array = []
	# for t in timing:
	#     var idx: int = t["index"]
	#     if idx >= _bars.size():
	#         continue
	#     var bar: Node = _bars[idx]
	#     var value: float = _data[idx]["value"]
	#     var target_height: float = value * HEIGHT_SCALE
	#     var delay: float = t["delay"]
	#     var duration: float = t["duration"]
	#     # 创建增长 Tween / Create growth tween
	#     var tween := create_tween()
	#     tween.tween_interval(delay)
	#     tween.tween_property(bar, "size:y", target_height, duration)
	#     tween.parallel().tween_property(bar, "position:y", target_height / 2.0, duration)
	#     tweens.append(tween)
	#
	# # 等待所有 Tween 完成 / Wait for all tweens to finish
	# for tween in tweens:
	#     await tween.finished

	# 默认行为：等待总时长后结束 / Default: wait for total duration then finish
	await get_tree().create_timer(total_duration).timeout

	# 发送完成信号 / Emit finished signal
	animation_finished.emit()


# ============================================================================
# _grow_bar() — 单个柱体增长动画 / Grow a single bar
# ============================================================================
func _grow_bar(bar: Node, target_height: float, delay: float, duration: float) -> void:
	# 等待延迟 / Wait for delay
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout

	# 用 Tween 平滑增长柱体 / Use Tween to smoothly grow bar
	var tween := create_tween()
	tween.set_parallel(true)

	# 增长高度 / Grow height
	tween.tween_property(bar, "size:y", target_height, duration)
	# 同时调整 Y 位置（使底部贴地）/ Adjust Y position (keep bottom on ground)
	tween.tween_property(bar, "position:y", target_height / 2.0, duration)

	# 设置缓动类型 / Set easing
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)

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


# ============================================================================
# move_camera_overview() — 摄像机全景移动 / Camera overview movement
# ============================================================================
func move_camera_overview(duration: float) -> void:
	# 摄像机从俯视缓慢移动到侧视 / Camera slowly moves from top to side view
	var start_pos := _camera.global_position
	var end_pos := Vector3(0, 8, 15)

	var tween := create_tween()
	tween.tween_property(_camera, "global_position", end_pos, duration)
	tween.parallel().tween_method(
		func(look_target: Vector3) -> void: _camera.look_at(look_target),
		Vector3(0, 3, 0),
		Vector3(0, 2, 0),
		duration
	)

	await tween.finished
