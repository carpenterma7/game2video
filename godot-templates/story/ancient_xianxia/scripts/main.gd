# ============================================================================
# main.gd — 古风仙侠主脚本（双输出根脚本）
# main.gd — Ancient Xianxia Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/ancient_xianxia
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 山水仙境+御剑飞行+渡劫闪电+古风旁白
#   Video mode → delegates to cinematic.gd for fairy realm + sword flight + tribulation
#   游戏模式 → 委托 gameplay.gd 正道/魔道分支选择（飞升/入魔结局）
#   Game mode → delegates to gameplay.gd for orthodox/demonic branch (ascension/demonic end)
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
@export var default_duration: float = 90.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []     # 修仙者节点列表 / Cultivator node list
var script_data: Array = []          # 剧本数据 / Script data
var branches_data: Array = []        # 分支数据 / Branch data
var is_video_mode: bool = false      # 是否视频模式 / Is video mode
var current_scene_index: int = 0     # 当前场景索引 / Current scene index
var tribulation_node: GPUParticles3D = null  # 渡劫闪电粒子节点 / Tribulation lightning particles


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 构建山水仙境场景 / Build fairy realm scenery
	_build_scenery()

	# 生成修仙者 / Spawn cultivators
	_spawn_cultivators()

	# 设置门派场景细节 / Setup sect scene details
	_setup_sect()

	# 设置渡劫特效 / Setup tribulation effect
	_setup_tribulation()

	# 设置分支数据（正道/魔道）/ Setup branch data (orthodox/demonic)
	_setup_branches()

	# 设置仙侠情感线 / Setup romance line
	_setup_romance()

	# 加载修炼历程剧本 / Load cultivation arc script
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
# _build_scenery() — 程序化构建山水仙境场景
# _build_scenery() — Procedurally build fairy realm scenery
# ============================================================================
# 仅使用 PrimitiveMesh + GPUParticles3D，无外部资产
# Uses only PrimitiveMesh + GPUParticles3D, no external assets
func _build_scenery() -> void:
	# 远山（圆锥体程序化山体）/ Distant mountains (cones)
	var mountain_positions: Array = [
		Vector3(-12, -1, -18),
		Vector3(-4, 0, -22),
		Vector3(5, -0.5, -20),
		Vector3(13, -1, -16),
	]
	for pos in mountain_positions:
		var m := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 4.0
		cone.height = 8.0
		m.mesh = cone
		m.position = pos
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.3, 0.4, 1)
		mat.roughness = 0.9
		m.material_override = mat
		scenery_node.add_child(m)

	# 中央亭台（柱体+斜面屋顶）/ Central pavilion (cylinders + sloped roof)
	var pavilion := Node3D.new()
	pavilion.position = Vector3(0, 0, -6)
	scenery_node.add_child(pavilion)
	# 四根柱子 / Four pillars
	for offset in [Vector3(-1.5, 0, -1.5), Vector3(1.5, 0, -1.5), Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5)]:
		var pillar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.15
		cyl.bottom_radius = 0.15
		cyl.height = 3.0
		pillar.mesh = cyl
		pillar.position = offset + Vector3(0, 1.5, 0)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.6, 0.2, 0.15, 1)
		pillar.material_override = pmat
		pavilion.add_child(pillar)
	# 屋顶（倾斜方块）/ Roof (tilted box)
	var roof := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4.5, 0.2, 4.5)
	roof.mesh = box
	roof.position = Vector3(0, 3.2, 0)
	roof.rotation = Vector3(0, 0.785398, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.5, 0.15, 0.1, 1)
	roof.material_override = rmat
	pavilion.add_child(roof)

	# 云海粒子 / Cloud sea particles
	var clouds := GPUParticles3D.new()
	clouds.position = Vector3(0, -2, -15)
	clouds.amount = 80
	clouds.lifetime = 6.0
	var cloud_mat := ParticleProcessMaterial.new()
	cloud_mat.direction = Vector3(1, 0, 0)
	cloud_mat.spread = 30.0
	cloud_mat.initial_velocity_min = 0.5
	cloud_mat.initial_velocity_max = 1.5
	cloud_mat.scale_min = 2.0
	cloud_mat.scale_max = 4.0
	cloud_mat.color = Color(0.9, 0.92, 0.95, 0.4)
	clouds.process_material = cloud_mat
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.5
	cloud_mesh.height = 3.0
	clouds.draw_pass_1 = cloud_mesh
	scenery_node.add_child(clouds)

	# 瀑布粒子 / Waterfall particles
	var waterfall := GPUParticles3D.new()
	waterfall.position = Vector3(-8, 4, -10)
	waterfall.amount = 120
	waterfall.lifetime = 2.0
	var wf_mat := ParticleProcessMaterial.new()
	wf_mat.direction = Vector3(0, -1, 0)
	wf_mat.spread = 10.0
	wf_mat.initial_velocity_min = 3.0
	wf_mat.initial_velocity_max = 5.0
	wf_mat.gravity = Vector3(0, -5, 0)
	wf_mat.color = Color(0.7, 0.85, 1.0, 0.7)
	waterfall.process_material = wf_mat
	var wf_mesh := BoxMesh.new()
	wf_mesh.size = Vector3(0.15, 0.3, 0.15)
	waterfall.draw_pass_1 = wf_mesh
	scenery_node.add_child(waterfall)

	# 地面（平面）/ Ground plane
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	ground.position = Vector3(0, -0.5, 0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.15, 0.25, 0.18, 1)
	gmat.roughness = 0.95
	ground.material_override = gmat
	scenery_node.add_child(ground)


# ============================================================================
# _spawn_cultivators() — 生成修仙者 / Spawn cultivators
# ============================================================================
# BLOCK: cultivator
func _spawn_cultivators() -> void:
	# AI_FILL: cultivator
	# 以下为示例修仙者数据，AI 应替换为实际修仙者设定
	# Below is sample data; AI should replace with actual cultivator settings

	var cultivators_data: Array = [
		{
			"name": "云天河 / Yun Tianhe",
			"color": Color(0.55, 0.75, 1.0),      # 道袍颜色 / Robe color
			"position": Vector3(-2.0, 0, 0),
			"realm": "练气期 / Qi Refining",        # 修仙境界 / Cultivation realm
			"model_path": ""
		},
		{
			"name": "柳梦璃 / Liu Mengli",
			"color": Color(0.9, 0.5, 0.85),        # 道袍颜色 / Robe color
			"position": Vector3(2.0, 0, 0),
			"realm": "筑基期 / Foundation Building", # 修仙境界 / Cultivation realm
			"model_path": ""
		},
	]

	# 遍历创建修仙者 / Iterate and create cultivators
	for data in cultivators_data:
		var char_node: Node3D = _create_cultivator(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 修仙者生成 / Cultivator spawned: ", data.get("name", ""))
# END BLOCK: cultivator


# ============================================================================
# _create_cultivator(data) — 创建单个修仙者节点
# _create_cultivator(data) — Create a single cultivator node
# ============================================================================
func _create_cultivator(data: Dictionary) -> Node3D:
	var char_node := Node3D.new()
	char_node.name = data.get("name", "Cultivator")
	char_node.position = data.get("position", Vector3.ZERO)

	var model_path: String = data.get("model_path", "")
	if not model_path.is_empty():
		# 加载 GLB 模型 / Load GLB model
		var packed := load(model_path) as PackedScene
		if packed:
			var instance := packed.instantiate()
			char_node.add_child(instance)
		else:
			push_warning("[main] 修仙者模型加载失败 / Model load failed: " + model_path)
			_create_robed_figure(char_node, data.get("color", Color.WHITE))
	else:
		# 无模型时创建程序化道袍人形 / Create procedural robed figure when no model
		_create_robed_figure(char_node, data.get("color", Color.WHITE))

	# 头顶名称+境界标签 / Name + realm label above head
	var label := Label3D.new()
	label.text = data.get("name", "Cultivator") + "\n" + data.get("realm", "")
	label.position = Vector3(0, 2.6, 0)
	label.font_size = 28
	label.outline_size = 8
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	char_node.add_child(label)

	# 脚下飞剑（程序化）/ Flying sword at feet (procedural)
	var sword := MeshInstance3D.new()
	var sword_box := BoxMesh.new()
	sword_box.size = Vector3(0.12, 0.05, 1.6)
	sword.mesh = sword_box
	sword.position = Vector3(0, 0.1, 0.5)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.8, 0.85, 0.95, 1)
	smat.metallic = 0.7
	smat.roughness = 0.2
	sword.material_override = smat
	char_node.add_child(sword)

	# 存储元数据 / Store metadata
	char_node.set_meta("name", data.get("name", "Cultivator"))
	char_node.set_meta("color", data.get("color", Color.WHITE))
	char_node.set_meta("realm", data.get("realm", ""))

	return char_node


# ============================================================================
# _create_robed_figure(parent, color) — 创建程序化道袍人形
# _create_robed_figure(parent, color) — Create procedural robed figure
# ============================================================================
func _create_robed_figure(parent: Node3D, color: Color) -> void:
	# 身体（道袍，锥形圆柱）/ Body (robe, tapered cylinder)
	var body := MeshInstance3D.new()
	var robe := CylinderMesh.new()
	robe.top_radius = 0.25
	robe.bottom_radius = 0.5
	robe.height = 1.4
	body.mesh = robe
	body.position = Vector3(0, 0.7, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = color
	bmat.roughness = 0.7
	body.material_override = bmat
	parent.add_child(body)

	# 头部（球体）/ Head (sphere)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	head.mesh = sphere
	head.position = Vector3(0, 1.65, 0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.95, 0.82, 0.7, 1)
	hmat.roughness = 0.6
	head.material_override = hmat
	parent.add_child(head)

	# 发髻（小球）/ Hair bun (small sphere)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.12
	hair_mesh.height = 0.24
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.88, 0)
	var hairmat := StandardMaterial3D.new()
	hairmat.albedo_color = Color(0.1, 0.08, 0.06, 1)
	hair.material_override = hairmat
	parent.add_child(hair)


# ============================================================================
# _setup_sect() — 设置门派场景细节 / Setup sect scene details
# ============================================================================
# BLOCK: sect
func _setup_sect() -> void:
	# AI_FILL: sect
	# AI 填入门派名称、场景氛围、门派标志色等
	# AI fills sect name, scene atmosphere, sect signature color, etc.

	var sect_name: String = "青云门 / Azure Cloud Sect"   # 门派名称 / Sect name
	var sect_color: Color = Color(0.4, 0.6, 0.9)           # 门派标志色 / Sect signature color
	var sect_atmosphere: String = "云雾缭绕的仙山之巅 / Misty peak of immortal mountain"

	# 创建门派牌匾（Label3D）/ Create sect plaque (Label3D)
	var plaque := Label3D.new()
	plaque.text = sect_name
	plaque.position = Vector3(0, 4.5, -6.5)
	plaque.font_size = 40
	plaque.outline_size = 10
	plaque.billboard = 0
	plaque.modulate = sect_color
	scenery_node.add_child(plaque)

	print("[main] 门派设定 / Sect: ", sect_name, " — ", sect_atmosphere)
# END BLOCK: sect


# ============================================================================
# _setup_tribulation() — 设置渡劫闪电特效 / Setup tribulation lightning
# ============================================================================
# BLOCK: tribulation
func _setup_tribulation() -> void:
	# AI_FILL: tribulation
	# AI 填入渡劫类型（雷劫/心魔劫/天火劫）及特效参数
	# AI fills tribulation type (lightning/inner demon/heavenly fire) and effect params

	var tribulation_type: String = "九天雷劫 / Nine Heavens Lightning Tribulation"
	var lightning_color: Color = Color(0.7, 0.8, 1.0, 1)  # 闪电颜色 / Lightning color
	var lightning_count: int = 200                          # 闪电粒子数 / Lightning particle count

	# 创建渡劫闪电粒子节点 / Create tribulation lightning particle node
	tribulation_node = GPUParticles3D.new()
	tribulation_node.position = Vector3(0, 10, 0)
	tribulation_node.amount = lightning_count
	tribulation_node.lifetime = 1.5
	tribulation_node.emitting = false  # 默认不发射，渡劫时开启 / Off by default, on during tribulation
	var tmat := ParticleProcessMaterial.new()
	tmat.direction = Vector3(0, -1, 0)
	tmat.spread = 60.0
	tmat.initial_velocity_min = 15.0
	tmat.initial_velocity_max = 25.0
	tmat.gravity = Vector3(0, -10, 0)
	tmat.color = lightning_color
	tmat.scale_min = 0.05
	tmat.scale_max = 0.15
	tribulation_node.process_material = tmat
	var bolt_mesh := CylinderMesh.new()
	bolt_mesh.top_radius = 0.0
	bolt_mesh.bottom_radius = 0.08
	bolt_mesh.height = 2.0
	tribulation_node.draw_pass_1 = bolt_mesh
	scenery_node.add_child(tribulation_node)

	# 存储渡劫元数据 / Store tribulation metadata
	set_meta("tribulation_type", tribulation_type)
	set_meta("lightning_color", lightning_color)

	print("[main] 渡劫设定 / Tribulation: ", tribulation_type)
# END BLOCK: tribulation


# ============================================================================
# _setup_branches() — 设置分支数据（正道/魔道）
# _setup_branches() — Setup branch data (orthodox/demonic)
# ============================================================================
# 正道→飞升结局，魔道→入魔结局 / Orthodox→ascension, Demonic→corruption
func _setup_branches() -> void:
	# 默认分支：正道/魔道 / Default branches: orthodox/demonic
	branches_data = [
		{
			"id": "choice_path",
			"prompt": "道心何归？/ Where does your heart lie?",
			"options": [
				{"text": "坚守正道，舍身渡劫 / Hold to orthodox path, brave the tribulation", "next": "scene_tribulation"},
				{"text": "堕入魔道，吞噬天劫 / Fall to demonic path, devour the tribulation", "next": "scene_demonic"},
			]
		},
	]


# ============================================================================
# _setup_romance() — 设置仙侠情感线 / Setup romance line
# ============================================================================
# BLOCK: romance
func _setup_romance() -> void:
	# AI_FILL: romance
	# AI 填入仙侠情感线（师徒/知己/仙凡恋）及相关对话
	# AI fills romance line (master-disciple/soulmate/immortal-mortal love) and dialogue

	var romance_type: String = "知己之情 / Soulmate bond"  # 情感类型 / Romance type
	var romance_dialogue: Array = [
		{"speaker": 0, "text": "千年修行，唯你不负。/ A thousand years of cultivation, only you I won't fail."},
		{"speaker": 1, "text": "若你渡劫，我愿以修为护你。/ If you face the tribulation, I'll shield you with my cultivation."},
	]

	# 存储情感线数据供剧本引用 / Store romance data for script reference
	set_meta("romance_type", romance_type)
	set_meta("romance_dialogue", romance_dialogue)

	print("[main] 仙侠情感线 / Romance: ", romance_type)
# END BLOCK: romance


# ============================================================================
# _play_script() — 加载修炼历程剧本 / Load cultivation arc script
# ============================================================================
# BLOCK: cultivation_arc
func _play_script() -> void:
	# AI_FILL: cultivation_arc
	# 以下为示例修炼历程剧本（练气→筑基→金丹→元婴→渡劫），AI 应替换为实际内容
	# Below is sample cultivation arc (Qi Refining→Foundation→Golden Core→Nascent Soul→Tribulation)
	# AI should replace with actual content

	script_data = [
		{
			"scene": "练气 / Qi Refining",
			"camera": {"position": Vector3(0, 3, 7), "look_at": Vector3.ZERO},
			"narration": "青云山上，少年初入仙门，于晨曦中吐纳天地灵气。/ On Azure Cloud Peak, a youth enters the sect, breathing in spiritual qi at dawn.",
			"dialogue": [
				{"speaker": 0, "text": "师父说，修仙先修心。/ Master says, cultivation begins with the heart."},
				{"speaker": 1, "text": "师弟，灵气已聚于丹田，可入筑基矣。/ Junior brother, qi gathers in your dantian, you may build your foundation."},
			],
			"actions": []
		},
		{
			"scene": "筑基 / Foundation Building",
			"camera": {"position": Vector3(-4, 4, 4), "look_at": Vector3.ZERO},
			"narration": "三年筑基，道基稳固，灵台清明。/ Three years of foundation building, the dao foundation is firm.",
			"dialogue": [
				{"speaker": 0, "text": "筑基已成，下一步便是凝结金丹。/ Foundation built, next is to form the golden core."},
			],
			"actions": []
		},
		{
			"scene": "御剑飞行 / Sword Flight",
			"camera": {"position": Vector3(6, 8, 6), "look_at": Vector3(0, 2, 0)},
			"narration": "御剑乘风，俯瞰万里山河。/ Riding the sword on the wind, overlooking ten thousand miles of rivers and mountains.",
			"dialogue": [
				{"speaker": 0, "text": "御剑之术，在乎心剑合一。/ The art of sword flight lies in uniting heart and sword."},
			],
			"actions": [
				{"character": 0, "action": "fly", "target": Vector3(0, 3, 0), "duration": 3.0},
			]
		},
		{
			"scene": "金丹元婴 / Golden Core & Nascent Soul",
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
			"narration": "金丹九转，元婴出窍，距飞升仅一步之遥。/ Golden core refined nine times, nascent soul leaves the body, one step from ascension.",
			"dialogue": [
				{"speaker": 1, "text": "你的修为已至元婴，天劫将至。/ Your cultivation reaches nascent soul, the heavenly tribulation approaches."},
			],
			"actions": [],
			"branch": "choice_path"
		},
		{
			"scene": "渡劫飞升 / Tribulation & Ascension",
			"camera": {"position": Vector3(0, 6, 8), "look_at": Vector3(0, 2, 0)},
			"narration": "九天雷劫降下，守正道者飞升仙界。/ The nine heavens lightning descends; the orthodox ascends to the immortal realm.",
			"dialogue": [
				{"speaker": 0, "text": "道心不灭，纵死无悔！/ The dao heart never dies, even in death no regret!"},
			],
			"actions": [
				{"character": 0, "action": "tribulation"},
			]
		},
		{
			"scene": "入魔 / Demonic Fall",
			"camera": {"position": Vector3(0, 5, 7), "look_at": Vector3(0, 1, 0)},
			"narration": "吞噬天劫，堕入魔道，从此仙界少一人，魔界多一尊。/ Devouring the tribulation, falling to the demonic path; the immortal realm loses one, the demon realm gains a sovereign.",
			"dialogue": [
				{"speaker": 0, "text": "天道不公，我便逆天而行！/ If the heavenly dao is unjust, I shall defy the heavens!"},
			],
			"actions": [
				{"character": 0, "action": "tribulation"},
			]
		},
	]
# END BLOCK: cultivation_arc


# ============================================================================
# _get_character_name(index) — 获取修仙者名称 / Get cultivator name by index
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
	tween.tween_property(narration_label, "modulate:a", 1.0, 0.5)


# ============================================================================
# _hide_narration() — 隐藏旁白 / Hide narration
# ============================================================================
func _hide_narration() -> void:
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 0.0, 0.5)
	await tween.finished
	narration_label.text = ""


# ============================================================================
# _clear_dialogue() — 清除对话 / Clear dialogue
# ============================================================================
func _clear_dialogue() -> void:
	dialogue_box.text = ""
	speaker_label.text = ""


# ============================================================================
# _trigger_tribulation() — 触发渡劫闪电特效 / Trigger tribulation lightning
# ============================================================================
func _trigger_tribulation() -> void:
	if tribulation_node:
		tribulation_node.emitting = true
		# 0.8秒后停止发射 / Stop emitting after 0.8s
		await get_tree().create_timer(0.8).timeout
		tribulation_node.emitting = false


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
