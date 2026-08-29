# ============================================================================
# gameplay.gd — 交互逻辑（游戏模式）/ Interactive logic (game mode)
# 玩法：点击蜡烛吹灭 → 触发烟花 → 显示祝福
# Gameplay: click candle to blow → trigger fireworks → show blessing
# ============================================================================

extends Node

var _main: Node3D
# 蜡烛是否已吹灭 / Whether candles are blown out
var _blown: bool = false


# ============================================================================
# enable — 启用游戏模式交互 / Enable game mode interaction
# ============================================================================
func enable(main: Node3D) -> void:
	_main = main
	set_process_unhandled_input(true)
	# 初始点燃蜡烛 / Light candles initially
	_main._light_candles()
	# 显示操作提示 / Show operation hint
	_show_hint("点击蜡烛吹灭它们！ / Click candles to blow them out!")


# ============================================================================
# _unhandled_input — 处理点击输入 / Handle click input
# ============================================================================
func _unhandled_input(event: InputEvent) -> void:
	# 仅处理鼠标左键点击 / Only handle left mouse click
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_candle_clicked(event)
	elif event is InputEventScreenTouch and event.pressed:
		_on_candle_clicked(event)


# ============================================================================
# _on_candle_clicked — 点击蜡烛吹灭 / Click candle to blow out
# ============================================================================
func _on_candle_clicked(event: InputEvent) -> void:
	# 已吹灭则不再处理 / Skip if already blown
	if _blown:
		return
	var pos: Vector2 = _event_position(event)
	# 屏幕空间拾取蜡烛 / Screen-space pick candle
	var candle_node: Node = _pick_candle(pos)
	if candle_node:
		# 吹灭蜡烛 → 烟花 → 祝福 / Blow candles → fireworks → blessing
		_blow_and_celebrate()


# ============================================================================
# _pick_candle — 屏幕空间拾取蜡烛 / Screen-space pick candle
# ============================================================================
func _pick_candle(screen_pos: Vector2) -> Node:
	# AI_FILL: blessing_text - 此处可扩展点击反馈 / Extendable click feedback
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var best: Node = null
	# 屏幕像素阈值 / Screen pixel threshold
	var best_dist: float = 60.0
	for candle in _main.candles.get_children():
		# 蜡烛火焰位置 / Candle flame position
		var world_pos: Vector3 = candle.global_position + Vector3(0, 0.15, 0)
		# 跳过摄像机后方的节点 / Skip nodes behind camera
		if camera.is_position_behind(world_pos):
			continue
		var proj: Vector2 = camera.unproject_position(world_pos)
		var dist: float = proj.distance_to(screen_pos)
		if dist < best_dist:
			best_dist = dist
			best = candle
	return best


# ============================================================================
# _blow_and_celebrate — 吹灭蜡烛并庆祝 / Blow candles and celebrate
# ============================================================================
func _blow_and_celebrate() -> void:
	_blown = true
	# 吹灭蜡烛 / Blow out candles
	_main._blow_candles()
	# 短暂停顿后触发烟花 / Brief delay then trigger fireworks
	await get_tree().create_timer(0.4).timeout
	_main._trigger_fireworks()
	# 烟花后显示祝福 / Show blessing after fireworks
	await get_tree().create_timer(1.2).timeout
	_main._show_blessing()
	# AI_FILL: blessing_text - 祝福语在 _show_blessing 中显示
	# Blessing text is shown in _show_blessing


# ============================================================================
# _event_position — 获取事件屏幕坐标 / Get event screen position
# ============================================================================
func _event_position(event: InputEvent) -> Vector2:
	if event is InputEventMouseButton:
		return event.position
	elif event is InputEventScreenTouch:
		return event.position
	return Vector2.ZERO


# ============================================================================
# _show_hint — 显示操作提示 / Show operation hint
# ============================================================================
func _show_hint(text: String) -> void:
	# 创建临时提示标签 / Create temporary hint label
	var label := Label.new()
	label.text = text
	label.position = Vector2(40, 40)
	label.add_theme_font_size_override("font_size", 28)
	_main.add_child(label)
	# 3秒后淡出 / Fade out after 3 seconds
	var tween: Tween = get_tree().create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)
