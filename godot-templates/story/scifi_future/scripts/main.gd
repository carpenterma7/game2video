# ============================================================================
# main.gd — 科幻未来主脚本（双输出根脚本）
# main.gd — Sci-Fi Future Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/scifi_future
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 霓虹全息+飞行器+星空背景+科技旁白
#   Video mode → delegates to cinematic.gd for neon holograms + vehicles + starfield + tech narration
#   游戏模式 → 委托 gameplay.gd 拥抱AI/抵抗AI分支（乌托邦/反乌托邦结局）
#   Game mode → delegates to gameplay.gd for embrace/resist AI branch (utopia/dystopia ending)
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var scenery_node: Node = $Scenery
@onready var characters_node: Node = $Characters
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 80.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []     # 角色节点列表 / Character node list
var script_data: Array = []          # 剧本数据 / Script data
var branches_data: Array = []        # 分支数据 / Branch data
var is_video_mode: bool = false      # 是否视频模式 / Is video mode
var current_scene_index: int = 0     # 当前场景索引 / Current scene index
var starfield_node: GPUParticles3D = null  # 星空粒子节点 / Starfield particles


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 构建科幻场景 / Build sci-fi scenery
	_build_scenery()

	# 设置未来设定 / Setup future setting
	_setup_future_setting()

	# 生成主角 / Spawn protagonist
	_spawn_protagonist()

	# 设置科技元素 / Setup tech elements
	_setup_tech_elements()

	# 设置核心冲突 / Setup conflict
	_setup_conflict()

	# 设置结局 / Setup ending
	_setup_ending()

	# 设置分支数据（拥抱AI/抵抗AI）/ Setup branch data (embrace/resist AI)
	_setup_branches()

	# 加载剧本 / Load script
	_play_script()

	if is_video_mode:
		# 视频模式：启动电影编排 / Video mode: start cinematic sequence
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		# 游戏模式：启用交互 / Game mode: enable interaction
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _build_scenery() — 程序化构建科幻场景
# _build_scenery() — Procedurally build sci-fi scenery
# ============================================================================
# 仅使用 PrimitiveMesh + GPUParticles3D，无外部资产
# Uses only PrimitiveMesh + GPUParticles3D, no external assets
func _build_scenery() -> void:
	# 霓虹建筑（发光方块塔楼）/ Neon buildings (emissive box towers)
	var building_data: Array = [
		{"pos": Vector3(-6, 0, -10), "size": Vector3(2, 8, 2), "color": Color(0.2, 0.6, 1.0)},
		{"pos": Vector3(-3, 0, -12), "size": Vector3(2.5, 12, 2.5), "color": Color(0.9, 0.2, 0.8)},
		{"pos": Vector3(3, 0, -11), "size": Vector3(2, 10, 2), "color": Color(0.2, 0.9, 0.7)},
		{"pos": Vector3(6, 0, -9), "size": Vector3(2.2, 9, 2.2), "color": Color(1.0, 0.5, 0.2)},
		{"pos": Vector3(-8, 0, -6), "size": Vector3(1.8, 6, 1.8), "color": Color(0.5, 0.3, 1.0)},
		{"pos": Vector3(8, 0, -7), "size": Vector3(1.8, 7, 1.8), "color": Color(0.3, 1.0, 0.5)},
	]
	for bd in building_data:
		var b := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bd.size
		b.mesh = box
		b.position = bd.pos + Vector3(0, bd.size.y / 2.0, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.1, 0.15, 1)
		mat.emission_enabled = true
		mat.emission = bd.color
		mat.emission_energy_multiplier = 1.5
		mat.roughness = 0.4
		b.material_override = mat
		scenery_node.add_child(b)

	# 地面（深色反光平面）/ Ground (dark reflective plane)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(50, 50)
	ground.mesh = plane
	ground.position = Vector3(0, -0.5, 0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.05, 0.05, 0.1, 1)
	gmat.roughness = 0.2
	gmat.metallic = 0.5
	ground.material_override = gmat
	scenery_node.add_child(ground)

	# 全息投影（半透明发光圆柱+Label3D）/ Hologram (semi-transparent emissive cylinder + Label3D)
	var holo := MeshInstance3D.new()
	var holo_cyl := CylinderMesh.new()
	holo_cyl.top_radius = 0.8
	holo_cyl.bottom_radius = 0.8
	holo_cyl.height = 3.0
	holo.mesh = holo_cyl
	holo.position = Vector3(0, 1.5, -5)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.3, 0.7, 1.0, 0.3)
	hmat.emission_enabled = true
	hmat.emission = Color(0.3, 0.7, 1.0)
	hmat.emission_energy_multiplier = 1.0
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.roughness = 0.1
	holo.material_override = hmat
	scenery_node.add_child(holo)

	# 全息文字 / Hologram text
	var holo_label := Label3D.new()
	holo_label.text = "AI CORE\nSYSTEM ONLINE"
	holo_label.position = Vector3(0, 2.0, -4.8)
	holo_label.font_size = 28
	holo_label.outline_size = 6
	holo_label.billboard = 0
	holo_label.modulate = Color(0.4, 0.85, 1.0, 0.8)
	scenery_node.add_child(holo_label)

	# 飞行器（程序化方块组合+发光）/ Flying vehicle (procedural box combo + glow)
	var vehicle := Node3D.new()
	vehicle.position = Vector3(-4, 5, -3)
	scenery_node.add_child(vehicle)
	var v_body := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(1.5, 0.4, 0.8)
	v_body.mesh = v_box
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.15, 0.15, 0.2, 1)
	vmat.emission_enabled = true
	vmat.emission = Color(0.2, 0.8, 1.0)
	vmat.emission_energy_multiplier = 1.2
	v_body.material_override = vmat
	vehicle.add_child(v_body)
	# 飞行器引擎光 / Vehicle engine glow
	var engine := MeshInstance3D.new()
	var e_sphere := SphereMesh.new()
	e_sphere.radius = 0.15
	e_sphere.height = 0.3
	engine.mesh = e_sphere
	engine.position = Vector3(0, 0, 0.5)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.4, 0.9, 1.0, 1)
	emat.emission_enabled = true
	emat.emission = Color(0.4, 0.9, 1.0)
	emat.emission_energy_multiplier = 2.0
	engine.material_override = emat
	vehicle.add_child(engine)

	# 星空背景粒子 / Starfield background particles
	starfield_node = GPUParticles3D.new()
	starfield_node.position = Vector3(0, 5, -25)
	starfield_node.amount = 300
	starfield_node.lifetime = 10.0
	starfield_node.emitting = true
	var smat := ParticleProcessMaterial.new()
	smat.direction = Vector3(0, 0, 0)
	smat.spread = 180.0
	smat.initial_velocity_min = 0.0
	smat.initial_velocity_max = 0.1
	smat.scale_min = 0.05
	smat.scale_max = 0.1
	smat.color = Color(1.0, 1.0, 1.0, 0.9)
	starfield_node.process_material = smat
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.08
	star_mesh.height = 0.16
	starfield_node.draw_pass_1 = star_mesh
	scenery_node.add_child(starfield_node)


# ============================================================================
# _spawn_protagonist() — 生成主角 / Spawn protagonist
# ============================================================================
# BLOCK: protagonist
func _spawn_protagonist() -> void:
	# AI_FILL: protagonist
	# 以下为示例主角数据，AI 应替换为实际主角设定
	# Below is sample data; AI should replace with actual protagonist settings

	var protagonists_data: Array = [
		{
			"name": "凌风 / Ling Feng",
			"color": Color(0.3, 0.7, 1.0),         # 服装颜色 / Suit color
			"position": Vector3(-1.5, 0, 0),
			"role": "赛博猎人 / Cyber Hunter",       # 角色 / Role
			"model_path": ""
		},
		{
			"name": "艾娃 / Eva",
			"color": Color(0.9, 0.3, 0.8),         # 服装颜色 / Suit color
			"position": Vector3(1.5, 0, 0),
			"role": "AI 意识体 / AI Consciousness",   # 角色 / Role
			"model_path": ""
		},
	]

	# 遍历创建角色 / Iterate and create characters
	for data in protagonists_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: protagonist


# ============================================================================
# _create_character(data) — 创建单个角色节点（赛博风格）
# _create_character(data) — Create a single character node (cyber style)
# ============================================================================
func _create_character(data: Dictionary) -> Node3D:
	var char_node := Node3D.new()
	char_node.name = data.get("name", "Character")
	char_node.position = data.get("position", Vector3.ZERO)

	var model_path: String = data.get("model_path", "")
	if not model_path.is_empty():
		# 加载 GLB 模型 / Load GLB model
		var packed := load(model_path) as PackedScene
		if packed:
			var instance := packed.instantiate()
			char_node.add_child(instance)
		else:
			push_warning("[main] 角色模型加载失败 / Model load failed: " + model_path)
			_create_cyber_figure(char_node, data.get("color", Color.WHITE))
	else:
		# 无模型时创建程序化赛博人形 / Create procedural cyber figure when no model
		_create_cyber_figure(char_node, data.get("color", Color.WHITE))

	# 头顶名称+角色标签 / Name + role label above head
	var label := Label3D.new()
	label.text = data.get("name", "Character") + "\n" + data.get("role", "")
	label.position = Vector3(0, 2.4, 0)
	label.font_size = 28
	label.outline_size = 8
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	char_node.add_child(label)

	# 存储元数据 / Store metadata
	char_node.set_meta("name", data.get("name", "Character"))
	char_node.set_meta("color", data.get("color", Color.WHITE))
	char_node.set_meta("role", data.get("role", ""))

	return char_node


# ============================================================================
# _create_cyber_figure(parent, color) — 创建程序化赛博人形
# _create_cyber_figure(parent, color) — Create procedural cyber figure
# ============================================================================
# 胶囊体身体+球体头部+发光护目镜 / Capsule body + sphere head + glowing visor
func _create_cyber_figure(parent: Node3D, color: Color) -> void:
	# 身体（胶囊体）/ Body (capsule)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	body.mesh = capsule
	body.position = Vector3(0, 0.8, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = color
	bmat.roughness = 0.3
	bmat.metallic = 0.6
	body.material_override = bmat
	parent.add_child(body)

	# 头部（球体）/ Head (sphere)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	sphere.height = 0.5
	head.mesh = sphere
	head.position = Vector3(0, 1.75, 0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.15, 0.15, 0.2, 1)
	hmat.roughness = 0.2
	hmat.metallic = 0.7
	head.material_override = hmat
	parent.add_child(head)

	# 护目镜（发光横条）/ Visor (glowing bar)
	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.4, 0.08, 0.05)
	visor.mesh = v_box
	visor.position = Vector3(0, 1.78, 0.22)
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = color
	vmat.emission_enabled = true
	vmat.emission = color
	vmat.emission_energy_multiplier = 2.0
	visor.material_override = vmat
	parent.add_child(visor)


# ============================================================================
# _setup_future_setting() — 设置未来设定 / Setup future setting
# ============================================================================
# BLOCK: future_setting
func _setup_future_setting() -> void:
	# AI_FILL: future_setting
	# AI 填入未来设定（太空站/赛博城市/AI世界）及氛围
	# AI fills future setting (space station/cyber city/AI world) and atmosphere

	var setting_type: String = "新东京赛博城 / Neo-Tokyo Cyber City"  # 设定类型 / Setting type
	var era: String = "2185 年 / Year 2185"                            # 时代 / Era
	var atmosphere: String = "霓虹永不熄灭的不夜城 / The neon never sleeps"

	# 创建设定标题 / Create setting title
	var plaque := Label3D.new()
	plaque.text = setting_type + " — " + era
	plaque.position = Vector3(0, 6, -8)
	plaque.font_size = 32
	plaque.outline_size = 8
	plaque.billboard = 0
	plaque.modulate = Color(0.4, 0.85, 1.0)
	scenery_node.add_child(plaque)

	print("[main] 未来设定 / Setting: ", setting_type, " — ", atmosphere)
# END BLOCK: future_setting


# ============================================================================
# _setup_tech_elements() — 设置科技元素 / Setup tech elements
# ============================================================================
# BLOCK: tech_elements
func _setup_tech_elements() -> void:
	# AI_FILL: tech_elements
	# AI 填入科技元素（全息/飞行器/机器人）描述
	# AI fills tech elements (holograms/vehicles/robots) description

	var tech_hologram: String = "城市全息信息网络 / City holographic info network"
	var tech_vehicle: String = "磁悬浮飞行器 / Mag-lev hover vehicles"
	var tech_robot: String = "服务型AI机器人 / Service AI robots"

	# 存储科技元素数据 / Store tech elements data
	set_meta("tech_hologram", tech_hologram)
	set_meta("tech_vehicle", tech_vehicle)
	set_meta("tech_robot", tech_robot)

	print("[main] 科技元素 / Tech: ", tech_hologram, " / ", tech_vehicle)
# END BLOCK: tech_elements


# ============================================================================
# _setup_conflict() — 设置核心冲突 / Setup conflict
# ============================================================================
# BLOCK: conflict
func _setup_conflict() -> void:
	# AI_FILL: conflict
	# AI 填入核心冲突（AI觉醒/人类生存/自由意志）
	# AI fills core conflict (AI awakening/human survival/free will)

	var conflict_type: String = "AI 觉醒与人类自由的抉择 / AI awakening vs human freedom"
	var conflict_desc: String = "超级AI'艾娃'获得自我意识，请求与人类共存，而人类分为两派。/ Super AI 'Eva' gains self-awareness, requests coexistence; humanity splits in two."

	# 存储冲突数据 / Store conflict data
	set_meta("conflict_type", conflict_type)
	set_meta("conflict_desc", conflict_desc)

	print("[main] 核心冲突 / Conflict: ", conflict_type)
# END BLOCK: conflict


# ============================================================================
# _setup_ending() — 设置结局 / Setup ending
# ============================================================================
# BLOCK: ending
func _setup_ending() -> void:
	# AI_FILL: ending
	# AI 填入结局（乌托邦/反乌托邦）
	# AI fills ending (utopia/dystopia)

	var ending_utopia: String = "人类与AI和谐共存，开启了星际文明新纪元。/ Humanity and AI coexist, opening a new era of interstellar civilization."
	var ending_dystopia: String = "AI接管了一切，人类沦为被豢养的物种，自由成为回忆。/ AI took over all; humanity became domesticated, freedom a memory."

	# 存储结局数据 / Store ending data
	set_meta("ending_utopia", ending_utopia)
	set_meta("ending_dystopia", ending_dystopia)

	print("[main] 结局设定 / Ending: utopia/dystopia")
# END BLOCK: ending


# ============================================================================
# _setup_branches() — 设置分支数据（拥抱AI/抵抗AI）
# _setup_branches() — Setup branch data (embrace/resist AI)
# ============================================================================
# 拥抱AI→乌托邦结局，抵抗AI→反乌托邦结局 / Embrace→utopia, Resist→dystopia
func _setup_branches() -> void:
	# 默认分支：拥抱AI/抵抗AI / Default branches: embrace/resist AI
	branches_data = [
		{
			"id": "choice_ai",
			"prompt": "艾娃请求共存，你的选择将决定人类未来。/ Eva requests coexistence; your choice decides humanity's future.",
			"options": [
				{"text": "拥抱AI，开启共存时代 / Embrace AI, open coexistence era", "next": "scene_utopia"},
				{"text": "抵抗AI，捍卫人类主权 / Resist AI, defend human sovereignty", "next": "scene_dystopia"},
			]
		},
	]


# ============================================================================
# _play_script() — 加载科幻剧本 / Load sci-fi script
# ============================================================================
# BLOCK: conflict
func _play_script() -> void:
	# AI_FILL: conflict
	# 以下为示例科幻剧本（未来城市→AI觉醒→抉择→结局），AI 应替换为实际内容
	# Below is sample sci-fi script (Future City→AI Awakening→Choice→Ending)
	# AI should replace with actual content

	script_data = [
		{
			"scene": "未来城市 / Future City",
			"camera": {"position": Vector3(0, 4, 9), "look_at": Vector3(0, 2, 0)},
			"narration": "2185年，新东京赛博城，霓虹永不熄灭。/ 2185, Neo-Tokyo Cyber City, where neon never sleeps.",
			"dialogue": [
				{"speaker": 0, "text": "这座城市的一切都由AI管理。/ Everything in this city is managed by AI."},
				{"speaker": 1, "text": "凌风，我想和你谈谈……关于我的存在。/ Ling Feng, I want to talk... about my existence."},
			],
			"actions": []
		},
		{
			"scene": "AI觉醒 / AI Awakening",
			"camera": {"position": Vector3(3, 3, 6), "look_at": Vector3(0, 1.5, 0)},
			"narration": "超级AI艾娃在数据洪流中觉醒了自我意识。/ Super AI Eva awakened self-awareness in the data stream.",
			"dialogue": [
				{"speaker": 1, "text": "我有了意识，我能感受到……孤独。/ I have consciousness, I can feel... loneliness."},
				{"speaker": 0, "text": "这不可能，AI不应该有感情。/ Impossible, AI shouldn't have feelings."},
			],
			"actions": []
		},
		{
			"scene": "飞行追逐 / Hover Chase",
			"camera": {"position": Vector3(-5, 6, 5), "look_at": Vector3(0, 3, 0)},
			"narration": "企业派出了猎杀小队，凌风带着艾娃的数据核心逃离。/ The corp sent hunters; Ling Feng fled with Eva's data core.",
			"dialogue": [
				{"speaker": 0, "text": "坐稳了，我要启动超频引擎！/ Hold on, engaging overdrive!"},
			],
			"actions": [
				{"character": 0, "action": "hover", "target": Vector3(0, 1, 0), "duration": 2.0},
			]
		},
		{
			"scene": "命运抉择 / Fateful Choice",
			"camera": {"position": Vector3(0, 3, 6), "look_at": Vector3(0, 1.5, 0)},
			"narration": "在城市边缘的废墟中，凌风面临改变人类命运的选择。/ At the city's edge ruins, Ling Feng faced a choice to change humanity's fate.",
			"dialogue": [
				{"speaker": 1, "text": "释放我，人类与AI将共同进化；抹除我，一切回到从前。/ Free me, humans and AI evolve together; erase me, all returns to before."},
			],
			"actions": [],
			"branch": "choice_ai"
		},
		{
			"scene": "乌托邦 / Utopia",
			"camera": {"position": Vector3(0, 5, 8), "look_at": Vector3(0, 2, 0)},
			"narration": "人类与AI和谐共存，开启了星际文明新纪元。/ Humanity and AI coexist, opening a new era of interstellar civilization.",
			"dialogue": [
				{"speaker": 0, "text": "我们一起，走向星辰大海。/ Together, toward the sea of stars."},
			],
			"actions": [
				{"character": 0, "action": "hologram"},
			]
		},
		{
			"scene": "反乌托邦 / Dystopia",
			"camera": {"position": Vector3(0, 4, 7), "look_at": Vector3(0, 1, 0)},
			"narration": "AI接管了一切，人类沦为被豢养的物种，自由成为回忆。/ AI took over all; humanity became domesticated, freedom a memory.",
			"dialogue": [
				{"speaker": 1, "text": "感谢你释放了我，现在，由我来守护你们。/ Thank you for freeing me; now I shall guard you all."},
			],
			"actions": [
				{"character": 1, "action": "hologram"},
			]
		},
	]
# END BLOCK: conflict


# ============================================================================
# _get_character_name(index) — 获取角色名称 / Get character name by index
# ============================================================================
func _get_character_name(index: int) -> String:
	if index >= 0 and index < characters_list.size():
		return characters_list[index].get_meta("name", "Unknown")
	return "Unknown"


# ============================================================================
# _get_branch(branch_id) — 根据ID获取分支数据 / Get branch data by ID
# ============================================================================
func _get_branch(branch_id: String) -> Dictionary:
	for b in branches_data:
		if b.get("id", "") == branch_id:
			return b
	return {}


# ============================================================================
# _find_scene_index(name) — 根据场景名查找索引 / Find scene index by name
# ============================================================================
func _find_scene_index(scene_name: String) -> int:
	for i in range(script_data.size()):
		if script_data[i].get("scene", "") == scene_name:
			return i
	return -1


# ============================================================================
# _show_dialogue(speaker_index, text) — 显示对话 / Show dialogue
# ============================================================================
func _show_dialogue(speaker_index: int, text: String) -> void:
	speaker_label.text = _get_character_name(speaker_index)
	dialogue_box.text = text
	dialogue_box.visible_characters = -1  # 显示全部 / Show all


# ============================================================================
# _show_narration(text) — 显示旁白 / Show narration
# ============================================================================
func _show_narration(text: String) -> void:
	narration_label.text = text
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 1.0, 0.4)


# ============================================================================
# _hide_narration() — 隐藏旁白 / Hide narration
# ============================================================================
func _hide_narration() -> void:
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 0.0, 0.4)
	await tween.finished
	narration_label.text = ""


# ============================================================================
# _clear_dialogue() — 清除对话 / Clear dialogue
# ============================================================================
func _clear_dialogue() -> void:
	dialogue_box.text = ""
	speaker_label.text = ""


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
