extends Node3D
## 主脚本 / Main script
## 双输出：视频模式（电影制作器）和游戏模式（交互式）/ Dual-output: video (movie maker) and game (interactive)
## 生态系统模板：生成生物并建立食物链关系 / Ecosystem template: spawn creatures and build food chain

# === 场景节点引用 / Scene node references ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var creatures_node: Node = $Creatures
@onready var labels_node: Node = $Labels
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# === 场景参数 / Scene parameters ===
## AI_FILL: scene_params
## 场景参数（环境类型/光照）/ Scene parameters (environment type / lighting)
## 示例 / Example:
## var scene_params: Dictionary = {
##     "environment": "forest",       # 环境类型 / Environment type (forest / ocean)
##     "light_color": Color(1, 0.95, 0.8),  # 光照颜色 / Light color
##     "light_energy": 1.2,           # 光照强度 / Light energy
##     "ambient_color": Color(0.3, 0.4, 0.5),  # 环境光颜色 / Ambient color
##     "fog_density": 0.001           # 雾密度 / Fog density
## }
var scene_params: Dictionary = {}

# === 生物数据 / Creature data ===
## AI_FILL: creatures
## 生物列表（名称/模型/食物链层级/简介）/ Creature list (name / model / food chain level / description)
## 示例 / Example:
## var creatures: Array = [
##     {"name": "Grass", "model": "plane", "level": 1, "position": Vector3(0, 0, 0), "desc": "生产者 / Producer"},
##     {"name": "Rabbit", "model": "box", "level": 2, "position": Vector3(3, 0, 2), "desc": "初级消费者 / Primary consumer"},
##     {"name": "Fox", "model": "box", "level": 3, "position": Vector3(-2, 0, -3), "desc": "次级消费者 / Secondary consumer"},
##     {"name": "Eagle", "model": "box", "level": 4, "position": Vector3(0, 5, 0), "desc": "顶级捕食者 / Apex predator"}
## ]
var creatures: Array = []

# === 食物链关系 / Food chain relationships ===
## AI_FILL: food_chain
## 食物链关系（谁吃谁）/ Food chain relationships (who eats whom)
## 示例 / Example:
## var food_chain: Array = [
##     {"predator": "Rabbit", "prey": "Grass"},
##     {"predator": "Fox", "prey": "Rabbit"},
##     {"predator": "Eagle", "prey": "Fox"}
## ]
var food_chain: Array = []

# === 旁白文本 / Narration text ===
## AI_FILL: narration
## 旁白文本（视频模式使用）/ Narration text (used in video mode)
## 示例 / Example:
## var narration: String = "在这片森林中，能量沿着食物链流动。从植物到捕食者，每一个层级都至关重要。"
var narration: String = ""

# === 内部状态 / Internal state ===
var _cinematic_node: Node = null
var _gameplay_node: Node = null


func _ready() -> void:
	## 初始化场景 / Initialize scene
	_setup_scene()
	_spawn_creatures()
	_setup_food_chain()

	## 双输出判断 / Dual-output check
	if Engine.is_in_movie_maker_mode():
		## 视频模式：启动电影编排 / Video mode: start cinematic orchestration
		_start_cinematic()
	else:
		## 游戏模式：启动交互逻辑 / Game mode: start interactive logic
		_start_gameplay()


func _setup_scene() -> void:
	## 设置场景环境 / Setup scene environment
	# BLOCK: scene_setup
	## AI_FILL: scene_params — 应用环境参数 / Apply environment parameters
	if scene_params.is_empty():
		push_warning("scene_params 为空，使用默认值 / scene_params is empty, using defaults")
		return

	## 应用光照参数 / Apply lighting parameters
	if scene_params.has("light_color"):
		light.light_color = scene_params["light_color"]
	if scene_params.has("light_energy"):
		light.light_energy = scene_params["light_energy"]

	## 应用环境光 / Apply ambient light
	if scene_params.has("ambient_color") and world_env.environment:
		world_env.environment.ambient_light_color = scene_params["ambient_color"]

	## 应用雾效 / Apply fog
	if scene_params.has("fog_density") and world_env.environment:
		world_env.environment.fog_density = scene_params["fog_density"]


func _spawn_creatures() -> void:
	## 生成生物节点 / Spawn creature nodes
	# BLOCK: creatures
	## AI_FILL: creatures — 根据生物列表生成3D节点 / Generate 3D nodes from creature list
	if creatures.is_empty():
		push_warning("creatures 为空 / creatures list is empty")
		return

	for creature_data in creatures:
		var creature: Node3D = _create_creature_node(creature_data)
		creatures_node.add_child(creature)


func _create_creature_node(data: Dictionary) -> Node3D:
	## 创建单个生物节点 / Create a single creature node
	## data: 生物数据字典 / Creature data dictionary
	var node := MeshInstance3D.new()
	node.name = data.get("name", "Creature")

	## 创建网格（根据模型类型）/ Create mesh (based on model type)
	var model_type: String = data.get("model", "box")
	var mesh: Mesh = null
	match model_type:
		"box":
			mesh = BoxMesh.new()
			mesh.size = Vector3(0.8, 0.8, 0.8)
		"plane":
			mesh = PlaneMesh.new()
			mesh.size = Vector2(1.5, 1.5)
		"sphere":
			mesh = SphereMesh.new()
			mesh.radius = 0.5
			mesh.height = 1.0
		_:
			mesh = BoxMesh.new()
			mesh.size = Vector3(0.8, 0.8, 0.8)
	node.mesh = mesh

	## 设置位置 / Set position
	if data.has("position"):
		node.position = data["position"]
	else:
		node.position = Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))

	## 设置元数据（用于食物链查询）/ Set metadata (for food chain queries)
	node.set_meta("creature_name", data.get("name", ""))
	node.set_meta("food_chain_level", data.get("level", 0))
	node.set_meta("description", data.get("desc", ""))
	node.set_meta("preys", [])

	## 创建标签 / Create label
	var label := Label3D.new()
	label.text = data.get("name", "Creature")
	label.position = Vector3(0, 1.2, 0)
	label.font_size = 48
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 0.8)
	node.add_child(label)

	return node


func _setup_food_chain() -> void:
	## 设置食物链关系 / Setup food chain relationships
	# BLOCK: food_chain
	## AI_FILL: food_chain — 建立捕食关系连接 / Establish predator-prey connections
	if food_chain.is_empty():
		push_warning("food_chain 为空 / food_chain is empty")
		return

	## 为每个捕食者存储猎物列表 / Store prey list for each predator
	for relation in food_chain:
		var predator_name: String = relation.get("predator", "")
		var prey_name: String = relation.get("prey", "")

		var predator_node := _find_creature(predator_name)
		if predator_node:
			var preys: Array = predator_node.get_meta("preys", [])
			preys.append(prey_name)
			predator_node.set_meta("preys", preys)


func _find_creature(creature_name: String) -> Node3D:
	## 按名称查找生物节点 / Find creature node by name
	for child in creatures_node.get_children():
		if child is Node3D and child.name == creature_name:
			return child as Node3D
	return null


func get_creature_info(creature_name: String) -> Dictionary:
	## 获取生物信息（供游戏模式调用）/ Get creature info (for game mode)
	## 返回包含名称、层级、描述、猎物的字典 / Returns dict with name, level, desc, preys
	var creature := _find_creature(creature_name)
	if not creature:
		return {}
	return {
		"name": creature.get_meta("creature_name", ""),
		"level": creature.get_meta("food_chain_level", 0),
		"description": creature.get_meta("description", ""),
		"preys": creature.get_meta("preys", [])
	}


func _start_cinematic() -> void:
	## 启动视频编排 / Start cinematic orchestration
	_cinematic_node = load("res://scripts/cinematic.gd").new()
	_cinematic_node.name = "Cinematic"
	_cinematic_node.camera = camera
	_cinematic_node.creatures_node = creatures_node
	_cinematic_node.narration = narration
	_cinematic_node.anim_player = anim_player
	add_child(_cinematic_node)
	_cinematic_node.start()


func _start_gameplay() -> void:
	## 启动游戏交互 / Start game interaction
	_gameplay_node = load("res://scripts/gameplay.gd").new()
	_gameplay_node.name = "Gameplay"
	_gameplay_node.camera = camera
	_gameplay_node.creatures_node = creatures_node
	_gameplay_node.main_script = self
	add_child(_gameplay_node)
	_gameplay_node.start()
