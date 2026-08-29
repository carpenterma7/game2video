extends Node
## 游戏交互脚本 / Game interaction script
## 游戏模式：点击生物查看其食物链位置 / Game mode: click creature to see its food chain position
## 仅在非电影制作模式下激活 / Only active outside movie maker mode

# === 外部引用 / External references ===
var camera: Camera3D = null
var creatures_node: Node = null
var main_script: Node = null  # 主脚本引用 / Main script reference

# === 交互状态 / Interaction state ===
var _info_label: Label3D = null  # 信息标签 / Info label
var _selected_creature: Node3D = null  # 当前选中的生物 / Currently selected creature
var _hover_material: StandardMaterial3D = null  # 悬停材质 / Hover material

# === 射线检测 / Ray detection ===
var _ray_length: float = 100.0  # 射线长度 / Ray length


func _ready() -> void:
	## 初始化游戏模式 / Initialize game mode
	_setup_info_label()
	_setup_hover_material()

	## 设置摄像机为当前摄像机 / Set camera as current
	if camera:
		camera.current = true

	## 打印操作提示 / Print control hints
	print("=== 生态系统交互模式 / Ecosystem Interactive Mode ===")
	print("点击生物查看食物链信息 / Click creatures to view food chain info")
	print("ESC 退出 / ESC to quit")


func start() -> void:
	## 启动游戏模式 / Start game mode
	## _ready 已处理初始化 / _ready already handles initialization
	pass


func _setup_info_label() -> void:
	## 创建信息标签 / Create info label
	_info_label = Label3D.new()
	_info_label.name = "InfoLabel"
	_info_label.text = "点击生物查看信息 / Click a creature for info"
	_info_label.position = Vector3(0, 4, 0)
	_info_label.font_size = 40
	_info_label.outline_size = 10
	_info_label.outline_modulate = Color(0, 0, 0, 0.9)
	_info_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_info_label.visible = false

	## 添加到场景 / Add to scene
	if creatures_node and creatures_node.get_parent():
		creatures_node.get_parent().add_child(_info_label)


func _setup_hover_material() -> void:
	## 创建悬停高亮材质 / Create hover highlight material
	_hover_material = StandardMaterial3D.new()
	_hover_material.albedo_color = Color(1.0, 0.8, 0.2, 1.0)
	_hover_material.emission_enabled = true
	_hover_material.emission = Color(0.5, 0.4, 0.0)
	_hover_material.emission_energy_multiplier = 0.5


func _unhandled_input(event: InputEvent) -> void:
	## 处理输入事件 / Handle input events
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_click(event.position)
	elif event is InputEventMouseMotion:
		_on_hover(event.position)

	## ESC 退出 / ESC to quit
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _on_click(screen_pos: Vector2) -> void:
	## 处理点击事件 / Handle click event
	var creature := _raycast_creature(screen_pos)
	if creature:
		_on_creature_clicked(creature)
	else:
		## 取消选择 / Deselect
		_deselect_creature()


func _on_hover(screen_pos: Vector2) -> void:
	## 处理悬停事件 / Handle hover event
	var creature := _raycast_creature(screen_pos)
	if creature and creature != _selected_creature:
		## 高亮悬停的生物 / Highlight hovered creature
		_apply_hover_material(creature)
	elif not creature and _selected_creature:
		## 恢复选中生物的材质 / Restore selected creature material
		pass


func _raycast_creature(screen_pos: Vector2) -> Node3D:
	## 从屏幕坐标射线检测生物 / Raycast to detect creature from screen coordinates
	if not camera:
		return null

	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var to: Vector3 = from + dir * _ray_length

	## 使用物理射线检测 / Use physics raycast
	var space_state := get_viewport().get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var result: Dictionary = space_state.intersect_ray(query)

	if result.is_empty():
		return null

	var collider: Object = result["collider"]
	## 向上查找 MeshInstance3D 节点 / Traverse up to find MeshInstance3D node
	var node: Node = collider
	while node:
		if node is MeshInstance3D and node.get_meta("creature_name", "") != "":
			return node as Node3D
		node = node.get_parent()

	return null


func _on_creature_clicked(creature: Node3D) -> void:
	## 生物被点击：显示食物链信息 / Creature clicked: show food chain info
	# BLOCK: creature_click
	## AI_FILL: creatures — 显示生物的食物链位置 / Display creature's food chain position
	_deselect_creature()
	_selected_creature = creature

	## 获取生物信息 / Get creature info
	var creature_name: String = creature.get_meta("creature_name", creature.name)
	var level: int = creature.get_meta("food_chain_level", 0)
	var desc: String = creature.get_meta("description", "")
	var preys: Array = creature.get_meta("preys", [])

	## 构建信息文本 / Build info text
	var level_text: String = ""
	match level:
		1:
			level_text = "生产者 / Producer"
		2:
			level_text = "初级消费者 / Primary consumer"
		3:
			level_text = "次级消费者 / Secondary consumer"
		4:
			level_text = "三级消费者 / Tertiary consumer"
		_:
			level_text = "层级 %d / Level %d" % [level, level]

	var info_text: String = "%s\n%s\n%s" % [creature_name, level_text, desc]
	if not preys.is_empty():
		info_text += "\n食物: %s / Eats: %s" % [", ".join(preys), ", ".join(preys)]

	## 显示信息标签 / Show info label
	_info_label.text = info_text
	_info_label.position = creature.position + Vector3(0, 2.5, 0)
	_info_label.visible = true

	## 高亮选中生物 / Highlight selected creature
	_apply_hover_material(creature)

	## 打印到控制台 / Print to console
	print("[选中 / Selected] %s — %s — 食物链层级 %d / Food chain level %d" % [creature_name, desc, level])
	if not preys.is_empty():
		print("[捕食 / Eats] %s" % ", ".join(preys))


func _apply_hover_material(creature: Node3D) -> void:
	## 应用高亮材质 / Apply highlight material
	if creature is MeshInstance3D:
		creature.material_override = _hover_material


func _deselect_creature() -> void:
	## 取消选中生物 / Deselect creature
	if _selected_creature and _selected_creature is MeshInstance3D:
		_selected_creature.material_override = null
	_selected_creature = null
	if _info_label:
		_info_label.visible = false


func _exit_tree() -> void:
	## 清理 / Cleanup
	if _info_label:
		_info_label.queue_free()
