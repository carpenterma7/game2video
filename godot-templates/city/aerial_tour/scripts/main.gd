extends Node3D
## 主脚本 / Main script
## 双输出：视频模式（航拍巡游）和游戏模式（自由飞行）/ Dual-output: video (aerial tour) and game (free flight)
## 城市航拍模板：程序化生成城市建筑并标记地标 / Aerial tour template: procedurally generate city buildings and mark landmarks

# === 场景节点引用 / Scene node references ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var buildings_node: Node = $Buildings
@onready var landmarks_node: Node = $Landmarks
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# === 城市配置 / City configuration ===
## AI_FILL: city_config
## 城市配置（建筑密度/高度范围）/ City configuration (building density / height range)
## 示例 / Example:
## var city_config: Dictionary = {
##     "grid_size": 15,            # 网格大小 / Grid size (NxN buildings)
##     "spacing": 6.0,             # 建筑间距 / Building spacing
##     "min_height": 3.0,          # 最小高度 / Minimum height
##     "max_height": 25.0,         # 最大高度 / Maximum height
##     "road_width": 2.0,          # 道路宽度 / Road width
##     "building_colors": [        # 建筑颜色 / Building colors
##         Color(0.6, 0.6, 0.65),
##         Color(0.5, 0.5, 0.55),
##         Color(0.45, 0.45, 0.5)
##     ]
## }
var city_config: Dictionary = {}

# === 地标列表 / Landmark list ===
## AI_FILL: landmarks
## 地标列表（名称/位置/简介）/ Landmark list (name / position / description)
## 示例 / Example:
## var landmarks: Array = [
##     {"name": "中央塔 / Central Tower", "position": Vector3(0, 30, 0), "desc": "城市最高建筑 / Tallest building in the city"},
##     {"name": "广场 / Plaza", "position": Vector3(20, 0, 20), "desc": "城市中心广场 / Central plaza"},
##     {"name": "体育馆 / Stadium", "position": Vector3(-25, 5, -15), "desc": "体育赛事场馆 / Sports venue"}
## ]
var landmarks: Array = []

# === 航拍路径 / Flight path ===
## AI_FILL: flight_path
## 航拍路径（摄像机路径点）/ Flight path (camera waypoints)
## 示例 / Example:
## var flight_path: Array = [
##     {"pos": Vector3(0, 50, 80), "look": Vector3(0, 10, 0), "duration": 6.0, "narration": "城市全景 / City overview"},
##     {"pos": Vector3(60, 30, 0), "look": Vector3(0, 15, 0), "duration": 6.0, "narration": "飞越中央塔 / Flying past Central Tower"}
## ]
var flight_path: Array = []

# === 旁白文本 / Narration text ===
## AI_FILL: narration
## 旁白文本（视频模式使用）/ Narration text (used in video mode)
## 示例 / Example:
## var narration: String = "这是一座充满活力的城市，高楼林立，车水马龙。"
var narration: String = ""

# === 内部状态 / Internal state ===
var _cinematic_node: Node = null
var _gameplay_node: Node = null


func _ready() -> void:
	## 初始化场景 / Initialize scene
	_generate_city()
	_mark_landmarks()

	## 双输出判断 / Dual-output check
	if Engine.is_in_movie_maker_mode():
		## 视频模式：启动航拍编排 / Video mode: start aerial tour
		_start_cinematic()
	else:
		## 游戏模式：启动自由飞行 / Game mode: start free flight
		_start_gameplay()


func _generate_city() -> void:
	## 程序化生成城市建筑 / Procedurally generate city buildings
	# BLOCK: city_config
	## AI_FILL: city_config — 使用 BoxMesh 生成建筑网格 / Generate building grid using BoxMesh
	var config: Dictionary = city_config
	if config.is_empty():
		push_warning("city_config 为空，使用默认值 / city_config is empty, using defaults")
		config = _get_default_city_config()

	var grid_size: int = config.get("grid_size", 12)
	var spacing: float = config.get("spacing", 6.0)
	var min_height: float = config.get("min_height", 3.0)
	var max_height: float = config.get("max_height", 20.0)
	var road_width: float = config.get("road_width", 2.0)
	var colors: Array = config.get("building_colors", [
		Color(0.6, 0.6, 0.65),
		Color(0.5, 0.5, 0.55),
		Color(0.45, 0.45, 0.5)
	])

	## 随机种子 / Random seed
	seed(config.get("seed", 42))

	## 生成建筑网格 / Generate building grid
	for x in range(grid_size):
		for z in range(grid_size):
			## 跳过道路位置 / Skip road positions
			if _is_road(x, z, grid_size, config):
				continue

			## 随机建筑高度 / Random building height
			var height: float = randf_range(min_height, max_height)
			var building: MeshInstance3D = _create_building(height, colors)
			building.position = Vector3(
				(x - grid_size / 2.0) * spacing,
				height / 2.0,
				(z - grid_size / 2.0) * spacing
			)
			buildings_node.add_child(building)

	## 生成地面 / Generate ground
	_create_ground(grid_size, spacing)


func _get_default_city_config() -> Dictionary:
	## 获取默认城市配置 / Get default city configuration
	return {
		"grid_size": 12,
		"spacing": 6.0,
		"min_height": 3.0,
		"max_height": 20.0,
		"road_width": 2.0,
		"seed": 42,
		"building_colors": [
			Color(0.6, 0.6, 0.65),
			Color(0.5, 0.5, 0.55),
			Color(0.45, 0.45, 0.5)
		]
	}


func _is_road(x: int, z: int, grid_size: int, config: Dictionary) -> bool:
	## 判断是否为道路位置 / Check if position is a road
	var road_interval: int = int(config.get("road_interval", 4))
	if road_interval <= 0:
		return false
	## 每隔 road_interval 个建筑留一条道路 / Leave a road every road_interval buildings
	return (x % road_interval == 0) or (z % road_interval == 0)


func _create_building(height: float, colors: Array) -> MeshInstance3D:
	## 创建单个建筑 / Create a single building
	var building := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(
		randf_range(3.0, 5.0),
		height,
		randf_range(3.0, 5.0)
	)
	building.mesh = mesh

	## 随机颜色 / Random color
	if not colors.is_empty():
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[randi() % colors.size()]
		mat.metallic = 0.2
		mat.roughness = 0.7
		building.material_override = mat

	## 设置元数据 / Set metadata
	building.set_meta("height", height)
	building.set_meta("building", true)

	return building


func _create_ground(grid_size: int, spacing: float) -> void:
	## 创建地面 / Create ground
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var mesh := PlaneMesh.new()
	var size: float = grid_size * spacing * 1.5
	mesh.size = Vector2(size, size)
	ground.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.15, 0.17)
	mat.roughness = 0.9
	ground.material_override = mat

	ground.position = Vector3(0, 0, 0)
	buildings_node.add_child(ground)


func _mark_landmarks() -> void:
	## 标记地标 / Mark landmarks with Label3D
	# BLOCK: landmarks
	## AI_FILL: landmarks — 为每个地标创建标签 / Create label for each landmark
	if landmarks.is_empty():
		push_warning("landmarks 为空 / landmarks list is empty")
		return

	for landmark in landmarks:
		var label := Label3D.new()
		label.text = landmark.get("name", "Landmark")
		label.position = landmark.get("position", Vector3.ZERO)
		label.position.y += 3.0  ## 标签在地标上方 / Label above landmark
		label.font_size = 64
		label.outline_size = 14
		label.outline_modulate = Color(0, 0, 0, 0.9)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1, 0.9, 0.3)
		label.set_meta("landmark_name", landmark.get("name", ""))
		label.set_meta("landmark_desc", landmark.get("desc", ""))
		landmarks_node.add_child(label)

		## 在地标位置放置标记柱 / Place marker pillar at landmark position
		var marker := MeshInstance3D.new()
		var marker_mesh := CylinderMesh.new()
		marker_mesh.top_radius = 0.2
		marker_mesh.bottom_radius = 0.2
		marker_mesh.height = 5.0
		marker.mesh = marker_mesh
		marker.position = landmark.get("position", Vector3.ZERO)
		marker.position.y = 2.5
		var marker_mat := StandardMaterial3D.new()
		marker_mat.albedo_color = Color(1, 0.8, 0.2)
		marker_mat.emission_enabled = true
		marker_mat.emission = Color(1, 0.6, 0.0)
		marker_mat.emission_energy_multiplier = 0.8
		marker.material_override = marker_mat
		landmarks_node.add_child(marker)


func _start_cinematic() -> void:
	## 启动航拍编排 / Start aerial tour
	_cinematic_node = load("res://scripts/cinematic.gd").new()
	_cinematic_node.name = "Cinematic"
	_cinematic_node.camera = camera
	_cinematic_node.landmarks_node = landmarks_node
	_cinematic_node.narration = narration
	_cinematic_node.flight_path = flight_path
	_cinematic_node.anim_player = anim_player
	add_child(_cinematic_node)
	_cinematic_node.start()


func _start_gameplay() -> void:
	## 启动自由飞行 / Start free flight
	_gameplay_node = load("res://scripts/gameplay.gd").new()
	_gameplay_node.name = "Gameplay"
	_gameplay_node.camera = camera
	_gameplay_node.landmarks_node = landmarks_node
	add_child(_gameplay_node)
	_gameplay_node.start()
