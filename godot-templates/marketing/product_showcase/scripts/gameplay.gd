# ============================================================================
# gameplay.gd — 交互逻辑脚本（游戏模式）
# gameplay.gd — Interactive Logic Script (Game Mode)
# ============================================================================
# 仅在游戏模式（Engine.is_in_movie_maker_mode() == false）下激活
# Active only in game mode (Engine.is_in_movie_maker_mode() == false)
#
# 职责 / Responsibilities:
#   1. 鼠标拖拽旋转产品 / Mouse drag to rotate product
#   2. 点击热点显示卖点 / Click hotspots to show selling points
#   3. ESC 键退出 / ESC to quit
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 拖拽状态 / Drag State ===
var is_dragging: bool = false           # 是否正在拖拽 / Is dragging
var last_mouse_pos: Vector2 = Vector2.ZERO  # 上次鼠标位置 / Last mouse position
var rotation_y: float = 0.0             # 产品 Y 轴旋转 / Product Y rotation
var rotation_x: float = 0.0             # 产品 X 轴旋转（限制范围）/ Product X rotation (clamped)

# === 热点列表 / Hotspot List ===
var hotspots: Array = []                # 热点 Area3D 节点列表 / Hotspot Area3D node list

# === 旋转限制 / Rotation Limits ===
const ROTATE_SPEED: float = 0.008       # 拖拽旋转速度 / Drag rotation speed
const MAX_X_ROTATION: float = 1.2       # X 轴最大旋转（弧度）/ Max X rotation (radians)
const HOTSPOT_RADIUS: float = 0.4       # 热点碰撞球半径 / Hotspot collision sphere radius


# ============================================================================
# enable_interaction(main_node) — 启用交互（由 main.gd 调用）
# enable_interaction(main_node) — Enable interaction (called by main.gd)
# ============================================================================
func enable_interaction(main_node: Node3D) -> void:
	main = main_node
	set_process_input(true)
	_create_hotspots()
	print("[gameplay] 交互已启用，拖拽旋转，点击热点查看卖点 / Interaction enabled")


# ============================================================================
# _input(event) — 处理输入事件 / Handle input events
# ============================================================================
func _input(event: InputEvent) -> void:
	# ESC 退出 / ESC to quit
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return

	# 鼠标按键：开始/结束拖拽 / Mouse button: start/end drag
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				last_mouse_pos = event.position
			else:
				is_dragging = false

	# 鼠标移动：拖拽旋转 / Mouse motion: drag rotate
	elif event is InputEventMouseMotion and is_dragging:
		var delta: Vector2 = event.position - last_mouse_pos
		_on_drag(delta)
		last_mouse_pos = event.position


# ============================================================================
# _on_drag(delta) — 拖拽旋转产品 / Drag to rotate product
# ============================================================================
# delta: 鼠标移动增量（像素）/ Mouse movement delta (pixels)
func _on_drag(delta: Vector2) -> void:
	# 水平拖拽 → Y 轴旋转 / Horizontal drag → Y rotation
	rotation_y += delta.x * ROTATE_SPEED
	# 垂直拖拽 → X 轴旋转（限制范围）/ Vertical drag → X rotation (clamped)
	rotation_x += delta.y * ROTATE_SPEED
	rotation_x = clamp(rotation_x, -MAX_X_ROTATION, MAX_X_ROTATION)

	# 应用旋转到产品节点 / Apply rotation to product node
	if main and main.product_node:
		main.product_node.rotation.y = rotation_y
		main.product_node.rotation.x = rotation_x


# ============================================================================
# _create_hotspots() — 在产品周围创建交互热点
# _create_hotspots() — Create interactive hotspots around the product
# ============================================================================
# BLOCK: selling_points
func _create_hotspots() -> void:
	# AI_FILL: selling_points
	# 根据卖点数据创建热点 / Create hotspots based on selling points data

	if not main or main.selling_points.is_empty():
		return

	# 在产品周围均匀分布热点 / Distribute hotspots evenly around product
	var count: int = main.selling_points.size()
	var angle_step: float = TAU / float(count)

	for i in range(count):
		var angle: float = i * angle_step
		# 热点位置：产品周围球面分布 / Hotspot position: spherical distribution around product
		var radius: float = 1.8
		var pos := Vector3(
			cos(angle) * radius,
			0.5 + sin(i * 1.7) * 0.3,  # 高度变化 / Varying height
			sin(angle) * radius
		)

		# 创建 Area3D 热点 / Create Area3D hotspot
		var hotspot := Area3D.new()
		hotspot.name = "Hotspot_%d" % i
		hotspot.position = pos

		# 添加碰撞形状 / Add collision shape
		var col := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = HOTSPOT_RADIUS
		col.shape = sphere
		hotspot.add_child(col)

		# 添加可视化标记（球体）/ Add visual marker (sphere)
		var marker := MeshInstance3D.new()
		var marker_mesh := SphereMesh.new()
		marker_mesh.radius = 0.12
		marker_mesh.height = 0.24
		marker.mesh = marker_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.8, 0.2, 0.9)
		mat.emission_enabled = true
		mat.emission = Color(1, 0.8, 0.2)
		mat.emission_energy_multiplier = 0.5
		marker.material_override = mat
		hotspot.add_child(marker)

		# 挂载到产品根节点 / Attach to product root
		main.product_root.add_child(hotspot)

		# 连接点击信号 / Connect click signal
		# input_event 信号参数: (camera, event, position, normal, shape_idx)
		# 使用 bind 附加热点索引 / Use bind to attach hotspot index
		hotspot.input_event.connect(_on_hotspot_clicked.bind(i))
		hotspots.append(hotspot)

	# 添加脉冲动画到热点 / Add pulse animation to hotspots
	_animate_hotspots()
# END BLOCK: selling_points


# ============================================================================
# _on_hotspot_clicked(...) — 热点点击回调 / Hotspot click callback
# ============================================================================
# Area3D.input_event 信号参数 + 绑定的索引
# Area3D.input_event signal params + bound index
func _on_hotspot_clicked(
	_camera: Node,
	event: InputEvent,
	_position: Vector3,
	_normal: Vector3,
	_shape_idx: int,
	index: int
) -> void:
	# 仅响应左键点击 / Only respond to left click
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if main and index < main.selling_points.size():
				var sp: Dictionary = main.selling_points[index]
				var text: String = sp.get("text", "")
				print("[gameplay] 热点 %d 点击: %s / Hotspot %d clicked: %s" % [index, text, index, text])
				# 显示卖点文字 / Display selling point
				main._display_selling_point(text)
				# 3 秒后隐藏 / Hide after 3 seconds
				await get_tree().create_timer(3.0).timeout
				main._hide_selling_point()


# ============================================================================
# _animate_hotspots() — 热点脉冲动画 / Hotspot pulse animation
# ============================================================================
func _animate_hotspots() -> void:
	for i in range(hotspots.size()):
		var hotspot: Area3D = hotspots[i]
		var marker: MeshInstance3D = hotspot.get_child(1)  # 第二个子节点是标记 / 2nd child is marker
		if marker:
			# 创建循环脉冲 / Create looping pulse
			var tween := create_tween().set_loops()
			tween.tween_property(marker, "scale", Vector3(1.3, 1.3, 1.3), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(marker, "scale", Vector3(1.0, 1.0, 1.0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			# 错开动画相位 / Stagger animation phase
			await get_tree().create_timer(0.2).timeout


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[gameplay] 清理 / Cleanup")
