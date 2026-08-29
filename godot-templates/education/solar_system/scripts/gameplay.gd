# ============================================================================
# gameplay.gd — 游戏模式交互逻辑 / Game Mode Interaction Logic
# 负责游戏模式下的摄像机自由视角、行星点击检测与信息卡片显示
# Handles camera freelook, planet click detection and info card in game mode
# ============================================================================
extends Node

# --- 信号 / Signals ---
# 行星被点击信号 / Planet clicked signal
signal planet_clicked(planet: Node)

# --- 内部引用 / Internal references ---
var _camera: Camera3D
var _planets_container: Node

# 射线检测距离 / Ray cast distance
var _ray_length: float = 1000.0

# 信息卡片节点（运行时创建）/ Info card node (created at runtime)
var _info_card: Control


# ============================================================================
# setup() — 初始化交互处理器 / Initialize interaction handler
# ============================================================================
func setup(camera: Camera3D, planets: Node) -> void:
	# 绑定节点引用 / Bind node references
	_camera = camera
	_planets_container = planets

	# 启用摄像机自由视角（通过鼠标拖拽旋转）/ Enable camera freelook via mouse drag
	set_process_input(true)


# ============================================================================
# _input() — 处理输入事件 / Handle input events
# ============================================================================
func _input(event: InputEvent) -> void:
	# 鼠标点击：检测是否点击行星 / Mouse click: detect if planet clicked
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click(event.position)

	# 鼠标右键拖拽：旋转摄像机视角 / Right mouse drag: rotate camera view
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_handle_camera_drag(event.relative)


# ============================================================================
# _handle_click() — 处理点击检测 / Handle click detection
# ============================================================================
func _handle_click(screen_pos: Vector2) -> void:
	# 从屏幕坐标发射射线检测行星 / Ray cast from screen position to detect planet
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
		# 如果点击的是行星（或其父节点）/ If clicked object is a planet (or its parent)
		var planet := _find_planet_node(collider)
		if planet:
			planet_clicked.emit(planet)


# ============================================================================
# _find_planet_node() — 向上查找行星节点 / Find planet node upwards
# ============================================================================
func _find_planet_node(node: Node) -> Node:
	# 从碰撞体向上查找，直到找到 planets_container 的子节点
	# Search upwards from collider until finding a child of planets_container
	var current: Node = node
	while current:
		if current.get_parent() == _planets_container:
			return current
		current = current.get_parent()
	return null


# ============================================================================
# _handle_camera_drag() — 摄像机拖拽旋转 / Camera drag rotation
# ============================================================================
func _handle_camera_drag(relative: Vector2) -> void:
	# 简单的轨道摄像机：绕原点旋转 / Simple orbit camera: rotate around origin
	var angle_y := -relative.x * 0.005
	var angle_x := -relative.y * 0.005

	var current_pos := _camera.global_position
	var offset := current_pos - Vector3.ZERO

	# 绕 Y 轴旋转 / Rotate around Y axis
	var rotated := offset.rotated(Vector3.UP, angle_y)
	# 绕 X 轴旋转（限制俯仰角）/ Rotate around X axis (clamp pitch)
	rotated = rotated.rotated(Vector3.RIGHT, angle_x)

	_camera.global_position = Vector3.ZERO + rotated
	_camera.look_at(Vector3.ZERO)


# ============================================================================
# show_info_card() — 显示行星信息卡片 / Show planet info card
# ============================================================================
func show_info_card(planet_name: String, info: String) -> void:
	# AI_FILL: interaction_info — 点击行星显示的信息内容
	# AI_FILL: interaction_info — info content shown when planet clicked
	#
	# BLOCK: interaction_info — AI 在此填充信息卡片内容
	# BLOCK: interaction_info — AI fills info card content here
	#
	# 示例 / Example:
	# var planet_info = {
	#     "Mercury": "水星是太阳系最小的行星 / Mercury is the smallest planet",
	#     "Venus": "金星是太阳系最热的行星 / Venus is the hottest planet",
	#     ...
	# }

	# 创建信息卡片 UI / Create info card UI
	if _info_card:
		_info_card.queue_free()

	_info_card = Control.new()
	_info_card.set_anchors_preset(Control.PRESET_CENTER)

	var label := Label.new()
	label.text = "%s\n%s" % [planet_name, info]
	label.add_theme_font_size_override("font_size", 24)
	_info_card.add_child(label)

	# 添加到场景树 / Add to scene tree
	get_tree().current_scene.add_child(_info_card)

	# 3 秒后自动移除 / Auto-remove after 3 seconds
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if _info_card:
			_info_card.queue_free()
	)
