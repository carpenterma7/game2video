# ============================================================================
# gameplay.gd — 游戏模式交互逻辑 / Game Mode Interaction Logic
# 负责游戏模式下的柱体悬停检测、数值显示与排序切换
# Handles bar hover detection, value display and sort toggle in game mode
# ============================================================================
extends Node

# --- 信号 / Signals ---
# 柱体悬停信号 / Bar hovered signal
signal bar_hovered(bar: Node, value: float)
# 排序请求信号 / Sort requested signal
signal sort_requested(order: String)

# --- 内部引用 / Internal references ---
var _camera: Camera3D
var _bars_container: Node
var _labels_container: Node

# 射线检测距离 / Ray cast distance
var _ray_length: float = 1000.0

# 当前悬停的柱体 / Currently hovered bar
var _hovered_bar: Node = null

# 数值到高度的缩放 / Value to height scale
const HEIGHT_SCALE: float = 0.5


# ============================================================================
# setup() — 初始化交互处理器 / Initialize interaction handler
# ============================================================================
func setup(camera: Camera3D, bars: Node, labels: Node) -> void:
	# 绑定节点引用 / Bind node references
	_camera = camera
	_bars_container = bars
	_labels_container = labels

	# 启用输入处理 / Enable input processing
	set_process_input(true)

	# 创建排序切换 UI / Create sort toggle UI
	_create_sort_ui()


# ============================================================================
# _input() — 处理输入事件 / Handle input events
# ============================================================================
func _input(event: InputEvent) -> void:
	# 鼠标移动：检测悬停 / Mouse motion: detect hover
	if event is InputEventMouseMotion:
		_handle_hover(event.position)

	# 按键 S：切换排序 / Press S: toggle sort
	if event is InputEventKey and event.pressed and event.keycode == KEY_S:
		sort_requested.emit("toggle")


# ============================================================================
# _handle_hover() — 处理悬停检测 / Handle hover detection
# ============================================================================
func _handle_hover(screen_pos: Vector2) -> void:
	# 从屏幕坐标发射射线检测柱体 / Ray cast from screen position to detect bar
	var from := _camera.project_ray_origin(screen_pos)
	var to := from + _camera.project_ray_normal(screen_pos) * _ray_length

	# 物理射线检测 / Physics ray cast
	var space_state := _camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var result := space_state.intersect_ray(query)
	if not result.is_empty():
		var collider := result["collider"]
		# 查找柱体节点 / Find bar node
		var bar := _find_bar_node(collider)
		if bar and bar != _hovered_bar:
			# 新柱体悬停 / New bar hovered
			_clear_hover()
			_hovered_bar = bar
			_highlight_bar(bar)
			# 发送悬停信号（从柱体名解析数值）/ Emit hover signal (parse value from bar name)
			var value := _get_bar_value(bar)
			bar_hovered.emit(bar, value)
	elif _hovered_bar:
		# 鼠标移出柱体 / Mouse left bar
		_clear_hover()


# ============================================================================
# _find_bar_node() — 向上查找柱体节点 / Find bar node upwards
# ============================================================================
func _find_bar_node(node: Node) -> Node:
	# 从碰撞体向上查找，直到找到 bars_container 的子节点
	# Search upwards from collider until finding a child of bars_container
	var current: Node = node
	while current:
		if current.get_parent() == _bars_container:
			return current
		current = current.get_parent()
	return null


# ============================================================================
# _get_bar_value() — 从柱体获取数值 / Get value from bar
# ============================================================================
func _get_bar_value(bar: Node) -> float:
	# 从柱体高度反推数值 / Reverse-calculate value from bar height
	# AI_FILL: colors — 根据柱体数据获取数值与颜色
	# AI_FILL: colors — get value and color based on bar data

	# BLOCK: colors — AI 在此填充颜色方案
	# BLOCK: colors — AI fills color scheme here
	#
	# 示例 / Example:
	# var color_scheme = {
	#     "high": Color(0.2, 0.8, 0.3),    # 高值绿色 / high value green
	#     "medium": Color(0.9, 0.8, 0.2),   # 中值黄色 / medium value yellow
	#     "low": Color(0.9, 0.3, 0.2),      # 低值红色 / low value red
	# }

	if bar is CSGBox3D:
		var height: float = (bar as CSGBox3D).size.y
		return height / HEIGHT_SCALE
	return 0.0


# ============================================================================
# _highlight_bar() — 高亮悬停柱体 / Highlight hovered bar
# ============================================================================
func _highlight_bar(bar: Node) -> void:
	# 高亮悬停的柱体（改变颜色）/ Highlight hovered bar (change color)
	# AI_FILL: colors — 悬停时使用高亮颜色
	# AI_FILL: colors — use highlight color on hover

	if bar is CSGBox3D:
		var box := bar as CSGBox3D
		# 保存原始材质 / Save original material
		box.set_meta("original_material", box.material)
		# 应用高亮材质 / Apply highlight material
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.8, 0.2)  # 高亮黄色 / highlight yellow
		mat.emission_enabled = true
		mat.emission = Color(0.5, 0.4, 0.1)
		box.material = mat


# ============================================================================
# _clear_hover() — 清除悬停状态 / Clear hover state
# ============================================================================
func _clear_hover() -> void:
	# 恢复柱体原始材质 / Restore bar original material
	if _hovered_bar and _hovered_bar is CSGBox3D:
		var box := _hovered_bar as CSGBox3D
		var orig_mat := box.get_meta("original_material")
		if orig_mat:
			box.material = orig_mat
	_hovered_bar = null


# ============================================================================
# _create_sort_ui() — 创建排序切换 UI / Create sort toggle UI
# ============================================================================
func _create_sort_ui() -> void:
	# 创建简单的提示标签 / Create simple hint label
	var hint := Label.new()
	hint.text = "按 S 键切换排序 / Press S to toggle sort"
	hint.position = Vector2(20, 20)
	hint.add_theme_font_size_override("font_size", 18)

	# 添加到场景树 / Add to scene tree
	get_tree().current_scene.add_child(hint)
