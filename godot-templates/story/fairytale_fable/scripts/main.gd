# ============================================================================
# main.gd — 童话寓言主脚本（双输出根脚本）
# main.gd — Fairytale Fable Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/fairytale_fable
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 明亮色调+低多边形动物+花瓣粒子+欢快旁白
#   Video mode → delegates to cinematic.gd for bright colors + animals + petals + narration
#   游戏模式 → 委托 gameplay.gd 帮助/无视/绕路分支（影响寓意揭示）
#   Game mode → delegates to gameplay.gd for help/ignore/detour branch (affects moral reveal)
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
@export var default_duration: float = 60.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []     # 动物角色节点列表 / Animal node list
var script_data: Array = []          # 剧本数据 / Script data
var branches_data: Array = []        # 分支数据 / Branch data
var is_video_mode: bool = false      # 是否视频模式 / Is video mode
var current_scene_index: int = 0     # 当前场景索引 / Current scene index
var petals_node: GPUParticles3D = null  # 花瓣粒子节点 / Petal particles


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 构建童话场景 / Build fairytale scenery
	_build_scenery()

	# 设置童话场景细节 / Setup fairytale setting
	_setup_setting()

	# 生成动物角色 / Spawn animal characters
	_spawn_animals()

	# 设置分支数据（帮助/无视/绕路）/ Setup branch data (help/ignore/detour)
	_setup_branches()

	# 设置冒险任务 / Setup quest
	_setup_quest()

	# 设置寓意 / Setup moral
	_setup_moral()

	# 设置旁白风格 / Setup narrator voice
	_setup_narrator_voice()

	# 加载寓言剧本 / Load fable script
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
# _build_scenery() — 程序化构建童话场景
# _build_scenery() — Procedurally build fairytale scenery
# ============================================================================
# 仅使用 PrimitiveMesh + GPUParticles3D，无外部资产
# Uses only PrimitiveMesh + GPUParticles3D, no external assets
func _build_scenery() -> void:
	# 草地地面（绿色平面）/ Grass ground (green plane)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(50, 50)
	ground.mesh = plane
	ground.position = Vector3(0, -0.5, 0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.45, 0.7, 0.35, 1)
	gmat.roughness = 0.95
	ground.material_override = gmat
	scenery_node.add_child(ground)

	# 树木（圆柱树干+球体树冠）/ Trees (cylinder trunk + sphere canopy)
	var tree_positions: Array = [
		Vector3(-6, 0, -5), Vector3(-8, 0, -3), Vector3(7, 0, -6),
		Vector3(9, 0, -2), Vector3(-4, 0, -8), Vector3(5, 0, -9),
	]
	for pos in tree_positions:
		var tree := Node3D.new()
		tree.position = pos
		scenery_node.add_child(tree)
		# 树干 / Trunk
		var trunk := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.2
		cyl.bottom_radius = 0.3
		cyl.height = 2.0
		trunk.mesh = cyl
		trunk.position = Vector3(0, 0.5, 0)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.45, 0.3, 0.18, 1)
		trunk.material_override = tmat
		tree.add_child(trunk)
		# 树冠 / Canopy
		var canopy := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.2
		sphere.height = 2.4
		canopy.mesh = sphere
		canopy.position = Vector3(0, 2.2, 0)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.3, 0.65, 0.3, 1)
		cmat.roughness = 0.8
		canopy.material_override = cmat
		tree.add_child(canopy)

	# 远处城堡（方块塔楼+尖顶）/ Distant castle (box towers + cone roofs)
	var castle := Node3D.new()
	castle.position = Vector3(0, 0, -14)
	scenery_node.add_child(castle)
	for offset in [Vector3(-2.5, 0, 0), Vector3(2.5, 0, 0), Vector3(0, 0, 1)]:
		var tower := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.8, 4.0, 1.8)
		tower.mesh = box
		tower.position = offset + Vector3(0, 1.5, 0)
		var tomat := StandardMaterial3D.new()
		tomat.albedo_color = Color(0.85, 0.8, 0.75, 1)
		tomat.roughness = 0.7
		tower.material_override = tomat
		castle.add_child(tower)
		# 尖顶 / Cone roof
		var roof := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.2
		cone.height = 1.5
		roof.mesh = cone
		roof.position = offset + Vector3(0, 4.7, 0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.7, 0.3, 0.35, 1)
		roof.material_override = rmat
		castle.add_child(roof)

	# 花瓣/星星粒子（飘落）/ Petal/star particles (falling)
	petals_node = GPUParticles3D.new()
	petals_node.position = Vector3(0, 8, 0)
	petals_node.amount = 60
	petals_node.lifetime = 5.0
	petals_node.emitting = true
	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.5, -1, 0.3)
	pmat.spread = 20.0
	pmat.initial_velocity_min = 0.5
	pmat.initial_velocity_max = 1.5
	pmat.gravity = Vector3(0, -0.5, 0)
	pmat.scale_min = 0.1
	pmat.scale_max = 0.2
	pmat.color = Color(1.0, 0.8, 0.9, 0.9)
	petals_node.process_material = pmat
	var petal_mesh := PlaneMesh.new()
	petal_mesh.size = Vector2(0.2, 0.2)
	petals_node.draw_pass_1 = petal_mesh
	scenery_node.add_child(petals_node)


# ============================================================================
# _spawn_animals() — 生成动物角色 / Spawn animal characters
# ============================================================================
# BLOCK: animal_chars
func _spawn_animals() -> void:
	# AI_FILL: animal_chars
	# 以下为示例动物角色数据，AI 应替换为实际动物设定
	# Below is sample data; AI should replace with actual animal settings

	var animals_data: Array = [
		{
			"name": "小狐狸 / Little Fox",
			"color": Color(0.95, 0.5, 0.25),        # 毛色 / Fur color
			"position": Vector3(-2.0, 0, 0),
			"species": "狐狸 / Fox",                   # 物种 / Species
			"model_path": ""
		},
		{
			"name": "小白兔 / Little Rabbit",
			"color": Color(0.95, 0.95, 0.92),       # 毛色 / Fur color
			"position": Vector3(2.0, 0, 0),
			"species": "兔子 / Rabbit",                # 物种 / Species
			"model_path": ""
		},
	]

	# 遍历创建动物 / Iterate and create animals
	for data in animals_data:
		var char_node: Node3D = _create_animal(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 动物生成 / Animal spawned: ", data.get("name", ""))
# END BLOCK: animal_chars


# ============================================================================
# _create_animal(data) — 创建单个动物节点（可爱低多边形）
# _create_animal(data) — Create a single animal node (cute low-poly)
# ============================================================================
func _create_animal(data: Dictionary) -> Node3D:
	var char_node := Node3D.new()
	char_node.name = data.get("name", "Animal")
	char_node.position = data.get("position", Vector3.ZERO)

	var model_path: String = data.get("model_path", "")
	if not model_path.is_empty():
		# 加载 GLB 模型 / Load GLB model
		var packed := load(model_path) as PackedScene
		if packed:
			var instance := packed.instantiate()
			char_node.add_child(instance)
		else:
			push_warning("[main] 动物模型加载失败 / Model load failed: " + model_path)
			_create_cute_animal(char_node, data.get("color", Color.WHITE))
	else:
		# 无模型时创建程序化可爱动物 / Create procedural cute animal when no model
		_create_cute_animal(char_node, data.get("color", Color.WHITE))

	# 头顶名称+物种标签 / Name + species label above head
	var label := Label3D.new()
	label.text = data.get("name", "Animal")
	label.position = Vector3(0, 1.8, 0)
	label.font_size = 32
	label.outline_size = 8
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	char_node.add_child(label)

	# 存储元数据 / Store metadata
	char_node.set_meta("name", data.get("name", "Animal"))
	char_node.set_meta("color", data.get("color", Color.WHITE))
	char_node.set_meta("species", data.get("species", ""))

	return char_node


# ============================================================================
# _create_cute_animal(parent, color) — 创建程序化可爱动物
# _create_cute_animal(parent, color) — Create procedural cute animal
# ============================================================================
# 球体身体+球体头部+小球耳朵+小球眼睛 / Sphere body + head + ear + eye spheres
func _create_cute_animal(parent: Node3D, color: Color) -> void:
	# 身体（大球）/ Body (large sphere)
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.45
	body_mesh.height = 0.9
	body.mesh = body_mesh
	body.position = Vector3(0, 0.45, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = color
	bmat.roughness = 0.6
	body.material_override = bmat
	parent.add_child(body)

	# 头部（中球）/ Head (medium sphere)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.32
	head_mesh.height = 0.64
	head.mesh = head_mesh
	head.position = Vector3(0, 1.0, 0.2)
	head.material_override = bmat
	parent.add_child(head)

	# 耳朵（两个小球）/ Ears (two small spheres)
	for ear_offset in [Vector3(-0.18, 1.28, 0.15), Vector3(0.18, 1.28, 0.15)]:
		var ear := MeshInstance3D.new()
		var ear_mesh := SphereMesh.new()
		ear_mesh.radius = 0.1
		ear_mesh.height = 0.2
		ear.mesh = ear_mesh
		ear.position = ear_offset
		ear.material_override = bmat
		parent.add_child(ear)

	# 眼睛（两个深色小球）/ Eyes (two dark small spheres)
	for eye_offset in [Vector3(-0.12, 1.05, 0.45), Vector3(0.12, 1.05, 0.45)]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.05
		eye_mesh.height = 0.1
		eye.mesh = eye_mesh
		eye.position = eye_offset
		var emat := StandardMaterial3D.new()
		emat.albedo_color = Color(0.05, 0.05, 0.08, 1)
		eye.material_override = emat
		parent.add_child(eye)

	# 鼻子（深色小球）/ Nose (dark small sphere)
	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.04
	nose_mesh.height = 0.08
	nose.mesh = nose_mesh
	nose.position = Vector3(0, 0.95, 0.5)
	nose.material_override = StandardMaterial3D.new()
	nose.material_override.albedo_color = Color(0.15, 0.08, 0.08, 1)
	parent.add_child(nose)


# ============================================================================
# _setup_setting() — 设置童话场景细节 / Setup fairytale setting
# ============================================================================
# BLOCK: setting
func _setup_setting() -> void:
	# AI_FILL: setting
	# AI 填入童话场景（森林/城堡/村庄）及氛围
	# AI fills fairytale setting (forest/castle/village) and atmosphere

	var setting_type: String = "魔法森林 / Enchanted Forest"  # 场景类型 / Setting type
	var setting_mood: String = "阳光透过树叶洒下斑驳光影 / Sunlight filters through leaves in dappled patterns"
	var setting_time: String = "清晨 / Morning"

	# 创建场景标题牌 / Create setting title plaque
	var plaque := Label3D.new()
	plaque.text = setting_type
	plaque.position = Vector3(0, 5, -8)
	plaque.font_size = 36
	plaque.outline_size = 10
	plaque.billboard = 0
	plaque.modulate = Color(0.95, 0.7, 0.3)
	scenery_node.add_child(plaque)

	print("[main] 童话场景 / Setting: ", setting_type, " — ", setting_mood)
# END BLOCK: setting


# ============================================================================
# _setup_branches() — 设置分支数据（帮助/无视/绕路）
# _setup_branches() — Setup branch data (help/ignore/detour)
# ============================================================================
# 帮助→揭示正面寓意，无视→揭示负面寓意，绕路→中性寓意
# Help→positive moral, Ignore→negative moral, Detour→neutral moral
func _setup_branches() -> void:
	# 默认分支：帮助/无视/绕路 / Default branches: help/ignore/detour
	branches_data = [
		{
			"id": "choice_encounter",
			"prompt": "路上遇到受伤的小鸟，怎么办？/ A wounded bird lies ahead, what do you do?",
			"options": [
				{"text": "上前帮助 / Help it", "next": "scene_help"},
				{"text": "无视走开 / Ignore and leave", "next": "scene_ignore"},
				{"text": "绕路而行 / Take a detour", "next": "scene_detour"},
			]
		},
	]


# ============================================================================
# _setup_quest() — 设置冒险任务 / Setup quest
# ============================================================================
# BLOCK: quest
func _setup_quest() -> void:
	# AI_FILL: quest
	# AI 填入冒险任务（目标/障碍/奖励）
	# AI fills quest (goal/obstacle/reward)

	var quest_goal: String = "寻找传说中的彩虹花 / Find the legendary rainbow flower"
	var quest_obstacle: String = "穿过荆棘丛生的幽暗小径 / Through the thorny dark path"
	var quest_reward: String = "实现一个愿望 / One wish granted"

	# 存储任务数据 / Store quest data
	set_meta("quest_goal", quest_goal)
	set_meta("quest_obstacle", quest_obstacle)
	set_meta("quest_reward", quest_reward)

	print("[main] 冒险任务 / Quest: ", quest_goal)
# END BLOCK: quest


# ============================================================================
# _setup_moral() — 设置寓意 / Setup moral
# ============================================================================
# BLOCK: moral
func _setup_moral() -> void:
	# AI_FILL: moral
	# AI 填入寓意（帮助/无视/绕路对应不同寓意）
	# AI fills moral (different morals for help/ignore/detour)

	var moral_help: String = "善良是照亮他人的光，也是温暖自己的火。/ Kindness lights others and warms yourself."
	var moral_ignore: String = "冷漠关上了心门，也关上了机缘。/ Indifference closes the heart and the chance."
	var moral_detour: String = "绕路未必是逃避，有时是另一种智慧。/ A detour is not always escape, sometimes wisdom."

	# 存储寓意数据 / Store moral data
	set_meta("moral_help", moral_help)
	set_meta("moral_ignore", moral_ignore)
	set_meta("moral_detour", moral_detour)

	print("[main] 寓意设定 / Moral: help/ignore/detour")
# END BLOCK: moral


# ============================================================================
# _setup_narrator_voice() — 设置旁白风格 / Setup narrator voice
# ============================================================================
# BLOCK: narrator_voice
func _setup_narrator_voice() -> void:
	# AI_FILL: narrator_voice
	# AI 填入旁白风格（欢快/温暖/神秘/童趣）
	# AI fills narrator voice (cheerful/warm/mysterious/childlike)

	var narrator_tone: String = "欢快温暖 / Cheerful and warm"
	var narrator_speed: float = 0.03  # 旁白打字机速度 / Narration typewriter speed

	# 存储旁白风格 / Store narrator voice data
	set_meta("narrator_tone", narrator_tone)
	set_meta("narrator_speed", narrator_speed)

	print("[main] 旁白风格 / Narrator: ", narrator_tone)
# END BLOCK: narrator_voice


# ============================================================================
# _play_script() — 加载寓言剧本 / Load fable script
# ============================================================================
# BLOCK: quest
func _play_script() -> void:
	# AI_FILL: quest
	# 以下为示例寓言剧本（开场→冒险→遇鸟分支→寓意揭示），AI 应替换为实际内容
	# Below is sample fable script (Opening→Adventure→Bird branch→Moral reveal)
	# AI should replace with actual content

	script_data = [
		{
			"scene": "开场 / Opening",
			"camera": {"position": Vector3(0, 3, 7), "look_at": Vector3(0, 1, 0)},
			"narration": "在一片魔法森林里，住着一只爱冒险的小狐狸。/ In an enchanted forest lived a little fox who loved adventure.",
			"dialogue": [
				{"speaker": 0, "text": "今天天气真好，我要去找彩虹花！/ The weather is great, I'll find the rainbow flower!"},
				{"speaker": 1, "text": "我和你一起去吧！/ I'll go with you!"},
			],
			"actions": []
		},
		{
			"scene": "冒险启程 / Adventure Begins",
			"camera": {"position": Vector3(-4, 3, 5), "look_at": Vector3(0, 1, 0)},
			"narration": "两个小伙伴穿过花丛，越过小溪，向森林深处走去。/ The two friends crossed flowers and streams, into the deep forest.",
			"dialogue": [
				{"speaker": 0, "text": "看，前面有片荆棘丛！/ Look, thorny bushes ahead!"},
			],
			"actions": [
				{"character": 0, "action": "hop", "target": Vector3(-1, 0, 0), "duration": 1.0},
			]
		},
		{
			"scene": "遇鸟抉择 / Bird Encounter",
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3(0, 1, 0)},
			"narration": "路边一只小鸟受伤了，扑棱着翅膀飞不起来。/ A wounded bird flutters, unable to fly.",
			"dialogue": [
				{"speaker": 1, "text": "小鸟好像受伤了，怎么办？/ The bird seems hurt, what do we do?"},
			],
			"actions": [],
			"branch": "choice_encounter"
		},
		{
			"scene": "帮助 / Help",
			"camera": {"position": Vector3(2, 2, 4), "look_at": Vector3(0, 1, 0)},
			"narration": "小狐狸温柔地为小鸟包扎伤口，小鸟感激地唱起歌来。/ The fox gently bandaged the bird, who sang gratefully.",
			"dialogue": [
				{"speaker": 0, "text": "别怕，我来帮你。/ Don't be afraid, I'll help you."},
			],
			"actions": [
				{"character": 0, "action": "hop", "target": Vector3(0.5, 0, 0), "duration": 0.8},
			]
		},
		{
			"scene": "无视 / Ignore",
			"camera": {"position": Vector3(0, 3, 6), "look_at": Vector3(0, 1, 0)},
			"narration": "小狐狸头也不回地走开了，小鸟在身后低声哀鸣。/ The fox walked away without looking back; the bird whimpered behind.",
			"dialogue": [
				{"speaker": 0, "text": "赶路要紧，别管它了。/ We must hurry, leave it."},
			],
			"actions": []
		},
		{
			"scene": "绕路 / Detour",
			"camera": {"position": Vector3(-3, 3, 5), "look_at": Vector3(0, 1, 0)},
			"narration": "小狐狸绕了一条远路，虽然多花了时间，却避开了危险。/ The fox took a longer path, avoiding danger despite the time.",
			"dialogue": [
				{"speaker": 0, "text": "我们从这边走吧。/ Let's go this way."},
			],
			"actions": [
				{"character": 0, "action": "walk", "target": Vector3(-1.5, 0, 0), "duration": 1.0},
			]
		},
		{
			"scene": "寓意揭示 / Moral Reveal",
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3(0, 1, 0)},
			"narration": "善良是照亮他人的光，也是温暖自己的火。/ Kindness lights others and warms yourself.",
			"dialogue": [
				{"speaker": 1, "text": "原来，每一个选择都在告诉我们一个道理。/ Every choice tells us a lesson."},
			],
			"actions": []
		},
	]
# END BLOCK: quest


# ============================================================================
# _get_character_name(index) — 获取动物名称 / Get animal name by index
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
