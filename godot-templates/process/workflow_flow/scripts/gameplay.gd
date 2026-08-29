# ============================================================================
# gameplay.gd — 交互逻辑（游戏模式）/ Interactive logic (game mode)
# 玩法：点击流程节点 → 显示该节点详情（名称/描述）
# Gameplay: click a flow node → show node details (name/desc)
# ============================================================================

extends Node

var _main: Node3D
# 当前选中的节点 id / Currently selected node id
var _selected_id: String = ""


# ============================================================================
# enable — 启用游戏模式交互 / Enable game mode interaction
# ============================================================================
func enable(main: Node3D) -> void:
	_main = main
	set_process_unhandled_input(true)
	# 显示操作提示 / Show operation hint
	_show_hint("点击任意节点查看详情 / Click any node to view details")


# ============================================================================
# _unhandled_input — 处理点击输入 / Handle click input
# ============================================================================
func _unhandled_input(event: InputEvent) -> void:
	# 仅处理鼠标左键点击 / Only handle left mouse click
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_node_clicked(event)
	elif event is InputEventScreenTouch and event.pressed:
		_on_node_clicked(event)


# ============================================================================
# _on_node_clicked — 点击节点查看详情 / Click node to view details
# ============================================================================
func _on_node_clicked(event: InputEvent) -> void:
	# AI_FILL: nodes - 节点详情内容来自 nodes 数据 / Node detail content from nodes data
	var pos: Vector2 = _event_position(event)
	# 屏幕空间拾取节点 / Screen-space pick node
	var node_id: String = _pick_node(pos)
	if node_id != "":
		_select_node(node_id)


# ============================================================================
# _pick_node — 屏幕空间拾取流程节点 / Screen-space pick flow node
# ============================================================================
func _pick_node(screen_pos: Vector2) -> String:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return ""
	var best_id: String = ""
	# 屏幕像素阈值 / Screen pixel threshold
	var best_dist: float = 80.0
	for node_id in _main._node_instances.keys():
		var node_inst: MeshInstance3D = _main._node_instances[node_id]
		var world_pos: Vector3 = node_inst.global_position
		# 跳过摄像机后方的节点 / Skip nodes behind camera
		if camera.is_position_behind(world_pos):
			continue
		var proj: Vector2 = camera.unproject_position(world_pos)
		var dist: float = proj.distance_to(screen_pos)
		if dist < best_dist:
			best_dist = dist
			best_id = node_id
	return best_id


# ============================================================================
# _select_node — 选中节点并显示详情 / Select node and show details
# ============================================================================
func _select_node(node_id: String) -> void:
	# 恢复上一个选中节点颜色 / Reset previous selected node color
	if _selected_id != "" and _selected_id != node_id:
		_main._reset_node_color(_selected_id)
	_selected_id = node_id
	# 高亮当前节点 / Highlight current node
	_main._highlight_node(node_id)
	# 显示节点详情 / Show node details
	# AI_FILL: nodes - 详情内容来自 nodes 数据 / Detail content from nodes data
	var data: Dictionary = _main._get_node_data(node_id)
	var name: String = data.get("name", node_id)
	var desc: String = data.get("desc", "")
	var display: String = "%s\n%s" % [name, desc]
	_main.detail_label.text = display
	_main.detail_label.visible = true
	# 详情淡入 / Fade in detail
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(_main.detail_label, "modulate", Color(1, 1, 1, 1), 0.3) \
		.from(Color(1, 1, 1, 0))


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
	label.add_theme_font_size_override("font_size", 26)
	_main.add_child(label)
	# 3秒后淡出 / Fade out after 3 seconds
	var tween: Tween = get_tree().create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)
