# ============================================================================
# main.gd — 恐怖氛围主脚本（双输出根脚本）
# main.gd — Horror Atmosphere Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/horror_atmosphere
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 第一人称缓推+闪烁灯光+冷调雾效+惊吓点
#   Video mode → delegates to cinematic.gd for first-person push + flicker + fog + scares
#   游戏模式 → 委托 gameplay.gd 前进/后退/查看选择+惊吓触发
#   Game mode → delegates to gameplay.gd for forward/back/inspect + scare triggers
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var flicker_light: OmniLight3D = $FlickerLight
@onready var characters_node: Node = $Characters
@onready var scare_points_node: Node = $ScarePoints
@onready var atmosphere_node: Node = $Atmosphere
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 50.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []       # 角色节点列表 / Character node list
var scare_points_list: Array = []      # 惊吓点节点列表 / Scare point node list
var script_data: Array = []            # 剧本数据 / Script data
var branches_data: Array = []          # 分支数据 / Branch data
var reveal_text: String = ""           # 真相揭示文本 / Reveal truth text
var protagonist_desc: String = ""      # 主角设定描述 / Protagonist description
var haunted_place_desc: String = ""    # 闹鬼地点描述 / Haunted place description
var is_video_mode: bool = false        # 是否视频模式 / Is video mode
var _flicker_tween: Tween = null       # 闪烁动画 Tween / Flicker animation Tween


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 设置主角设定 / Setup protagonist
	_setup_protagonist()

	# 生成主角 / Spawn protagonist
	_spawn_characters()

	# 生成惊吓点 / Spawn scare points
	_spawn_scare_points()

	# 设置闹鬼地点 / Setup haunted place
	_setup_haunted_place()

	# 设置氛围粒子（红/绿冷调雾）/ Setup atmosphere particles (red/green cold fog)
	_setup_atmosphere()

	# 启动灯光闪烁 / Start light flicker
	_start_flicker()

	# 设置真相揭示 / Setup reveal
	_setup_reveal()

	# 设置分支数据 / Setup branch data
	_setup_branches()

	# 加载剧本数据 / Load script data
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
# _setup_protagonist() — 设置主角设定 / Setup protagonist
# ============================================================================
# BLOCK: protagonist
func _setup_protagonist() -> void:
	# AI_FILL: protagonist
	# AI 填入主角设定（性格/背景）
	# AI fills protagonist settings (personality/background)

	protagonist_desc = "胆小但好奇的大学生，深夜独自探险旧楼。/ Timid but curious college student, exploring old building alone at night."
# END BLOCK: protagonist


# ============================================================================
# _spawn_characters() — 生成主角 / Spawn protagonist
# ============================================================================
# BLOCK: protagonist
func _spawn_characters() -> void:
	# AI_FILL: protagonist
	# 恐怖氛围模板角色较少，通常只有主角（第一人称不显示主角模型）
	# Horror templates have fewer characters, usually only protagonist (not shown in first-person)
	# 这里生成一个"影子"角色用于惊吓效果 / Here we generate a "shadow" character for scares

	var characters_data: Array = [
		{
			"name": "影子 / Shadow",
			"color": Color(0.1, 0.1, 0.15),
			"position": Vector3(0, 0, -8),
			"role": "shadow",
			"model_path": ""
		},
	]

	# 遍历创建角色 / Iterate and create characters
	for data in characters_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: protagonist


# ============================================================================
# _create_character(data) — 创建单个角色节点 / Create a single character node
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
			_create_placeholder_mesh(char_node, data.get("color", Color.WHITE))
	else:
		# 无模型时创建占位胶囊体 / Create placeholder capsule when no model
		_create_placeholder_mesh(char_node, data.get("color", Color.WHITE))

	# 角色头顶名称标签（影子初始隐藏）/ Name label above character (hidden for shadow)
	var label := Label3D.new()
	label.text = data.get("name", "Character")
	label.position = Vector3(0, 2.2, 0)
	label.font_size = 32
	label.outline_size = 8
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	label.visible = false  # 恐怖模式隐藏名称标签 / Hide name label in horror mode
	char_node.add_child(label)

	# 存储元数据 / Store metadata
	char_node.set_meta("name", data.get("name", "Character"))
	char_node.set_meta("color", data.get("color", Color.WHITE))
	char_node.set_meta("role", data.get("role", "shadow"))

	return char_node


# ============================================================================
# _create_placeholder_mesh(parent, color) — 创建占位胶囊体
# _create_placeholder_mesh(parent, color) — Create placeholder capsule
# ============================================================================
func _create_placeholder_mesh(parent: Node3D, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	mesh.mesh = capsule
	mesh.position = Vector3(0, 0.9, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mesh.material_override = mat
	parent.add_child(mesh)


# ============================================================================
# _spawn_scare_points() — 生成惊吓点 / Spawn scare points
# ============================================================================
# BLOCK: scary_events
func _spawn_scare_points() -> void:
	# AI_FILL: scary_events
	# 以下为示例惊吓点数据，AI 应替换为实际恐怖事件
	# 惊吓点含 id/name/position/scare_type（惊吓类型）
	# Below is sample data; AI should replace with actual scary events
	# Scare points have id/name/position/scare_type

	var scare_data: Array = [
		{
			"id": "scare_1",
			"name": "闪烁的灯 / Flickering Light",
			"position": Vector3(0, 2.5, 0),
			"scare_type": "light_flicker",
			"description": "头顶的灯突然疯狂闪烁。/ The overhead light suddenly flickers wildly."
		},
		{
			"id": "scare_2",
			"name": "镜中影子 / Mirror Shadow",
			"position": Vector3(-3, 1, -2),
			"scare_type": "mirror_shadow",
			"description": "镜子里闪过一个不属于你的影子。/ A shadow that isn't yours flashes in the mirror."
		},
		{
			"id": "scare_3",
			"name": "身后脚步声 / Footsteps Behind",
			"position": Vector3(0, 0, 3),
			"scare_type": "footsteps",
			"description": "身后传来清晰的脚步声。/ Clear footsteps sound from behind you."
		},
		{
			"id": "scare_4",
			"name": "门后黑影 / Shadow Behind Door",
			"position": Vector3(3, 1, -4),
			"scare_type": "door_shadow",
			"description": "半开的门后有一团黑影在蠕动。/ A dark mass writhes behind the half-open door."
		},
	]

	# 遍历创建惊吓点 / Iterate and create scare points
	for data in scare_data:
		var scare_node: Node3D = _create_scare_point(data)
		scare_points_node.add_child(scare_node)
		scare_points_list.append(scare_node)
		print("[main] 惊吓点生成 / Scare point spawned: ", data.get("name", ""))
# END BLOCK: scary_events


# ============================================================================
# _create_scare_point(data) — 创建单个惊吓点节点 / Create a single scare point node
# ============================================================================
func _create_scare_point(data: Dictionary) -> Node3D:
	var scare_node := Node3D.new()
	scare_node.name = data.get("name", "ScarePoint")
	scare_node.position = data.get("position", Vector3.ZERO)

	# 惊吓点用暗红色小方块标记（初始不可见）/ Scare point marked by dark red box (initially invisible)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.2, 0.2, 0.2)
	mesh.mesh = box
	mesh.position = Vector3(0, 1, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.1, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.05, 0.05)
	mat.emission_energy_multiplier = 0.0  # 初始不发光 / Initially no emission
	mesh.material_override = mat
	scare_node.add_child(mesh)

	# 存储元数据 / Store metadata
	scare_node.set_meta("id", data.get("id", ""))
	scare_node.set_meta("name", data.get("name", "ScarePoint"))
	scare_node.set_meta("scare_type", data.get("scare_type", ""))
	scare_node.set_meta("description", data.get("description", ""))
	scare_node.set_meta("triggered", false)

	return scare_node


# ============================================================================
# _setup_haunted_place() — 设置闹鬼地点 / Setup haunted place
# ============================================================================
# BLOCK: haunted_place
func _setup_haunted_place() -> void:
	# AI_FILL: haunted_place
	# AI 填入闹鬼地点描述并设置环境
	# AI fills haunted place description and sets environment

	haunted_place_desc = "废弃医院的地下走廊，午夜12点。墙壁斑驳，空气中弥漫着消毒水的气味。/ Abandoned hospital basement corridor, midnight. Peeling walls, disinfectant smell in the air."

	# 示例：恐怖场景极低灯光 / Example: very low light for horror
	light.light_energy = 0.15
	light.light_color = Color(0.2, 0.25, 0.4)
# END BLOCK: haunted_place


# ============================================================================
# _setup_atmosphere() — 设置氛围粒子（红/绿冷调雾）/ Setup atmosphere particles (red/green cold fog)
# ============================================================================
func _setup_atmosphere() -> void:
	# 创建红色冷调雾粒子（程序化）/ Create red cold fog particles (procedural)
	var red_particles := GPUParticles3D.new()
	var red_mat := ParticleProcessMaterial.new()
	red_mat.direction = Vector3(0, 0.02, 0)
	red_mat.spread = 45.0
	red_mat.gravity = Vector3(0, -0.02, 0)
	red_mat.initial_velocity_min = 0.05
	red_mat.initial_velocity_max = 0.15
	red_mat.scale_min = 0.1
	red_mat.scale_max = 0.3
	red_mat.color = Color(0.5, 0.1, 0.1, 0.15)
	red_particles.process_material = red_mat
	red_particles.amount = 40
	red_particles.lifetime = 6.0
	red_particles.position = Vector3(-2, 1, -3)
	var sphere1 := SphereMesh.new()
	sphere1.radius = 0.2
	sphere1.height = 0.4
	red_particles.draw_pass_1 = sphere1
	atmosphere_node.add_child(red_particles)

	# 创建绿色冷调雾粒子（程序化）/ Create green cold fog particles (procedural)
	var green_particles := GPUParticles3D.new()
	var green_mat := ParticleProcessMaterial.new()
	green_mat.direction = Vector3(0, 0.02, 0)
	green_mat.spread = 45.0
	green_mat.gravity = Vector3(0, -0.02, 0)
	green_mat.initial_velocity_min = 0.05
	green_mat.initial_velocity_max = 0.15
	green_mat.scale_min = 0.1
	green_mat.scale_max = 0.3
	green_mat.color = Color(0.1, 0.4, 0.15, 0.12)
	green_particles.process_material = green_mat
	green_particles.amount = 40
	green_particles.lifetime = 6.0
	green_particles.position = Vector3(2, 1, -3)
	var sphere2 := SphereMesh.new()
	sphere2.radius = 0.2
	sphere2.height = 0.4
	green_particles.draw_pass_1 = sphere2
	atmosphere_node.add_child(green_particles)


# ============================================================================
# _start_flicker() — 启动灯光闪烁 / Start light flicker
# ============================================================================
func _start_flicker() -> void:
	# 闪烁灯光模拟走廊灯管（随机能量变化）/ Flicker light simulates corridor lamp (random energy changes)
	_flicker_tween = create_tween()
	_flicker_tween.set_loops()
	# 随机闪烁序列 / Random flicker sequence
	for i in range(10):
		var energy: float = randf_range(0.1, 0.8)
		var duration: float = randf_range(0.05, 0.3)
		_flicker_tween.tween_property(flicker_light, "light_energy", energy, duration)
		_flicker_tween.tween_property(flicker_light, "light_energy", 0.0, randf_range(0.02, 0.1))


# ============================================================================
# _trigger_scare(scare_node) — 触发惊吓点 / Trigger a scare point
# ============================================================================
func _trigger_scare(scare_node: Node3D) -> void:
	if scare_node.get_meta("triggered", false):
		return
	scare_node.set_meta("triggered", true)
	var scare_type: String = scare_node.get_meta("scare_type", "")
	print("[main] 触发惊吓 / Scare triggered: ", scare_node.get_meta("name", ""))

	# 根据惊吓类型执行效果 / Execute effect based on scare type
	match scare_type:
		"light_flicker":
			# 灯光疯狂闪烁 / Light flickers wildly
			var tween := create_tween()
			for i in range(8):
				tween.tween_property(flicker_light, "light_energy", 1.5, 0.03)
				tween.tween_property(flicker_light, "light_energy", 0.0, 0.03)
			tween.tween_property(flicker_light, "light_energy", 0.5, 0.5)
		"mirror_shadow", "door_shadow":
			# 影子出现并淡出 / Shadow appears and fades
			var mesh: MeshInstance3D = scare_node.get_child(0)
			if mesh:
				var mat: StandardMaterial3D = mesh.material_override
				var tween := create_tween()
				tween.tween_property(mat, "emission_energy_multiplier", 3.0, 0.1)
				tween.tween_property(mat, "emission_energy_multiplier", 0.0, 0.5)
		"footsteps":
			# 灯光短暂闪烁 / Brief light flicker
			var tween := create_tween()
			tween.tween_property(flicker_light, "light_energy", 0.0, 0.1)
			tween.tween_property(flicker_light, "light_energy", 0.5, 0.3)


# ============================================================================
# _setup_reveal() — 设置真相揭示 / Setup reveal
# ============================================================================
# BLOCK: reveal
func _setup_reveal() -> void:
	# AI_FILL: reveal
	# AI 填入真相揭示（常是心理或误会，非鬼怪）
	# AI fills reveal truth (often psychological or misunderstanding, not supernatural)

	reveal_text = "原来一切只是主角的恐惧放大——闪烁的灯是接触不良，影子是窗外树枝，脚步声是楼上的邻居。/ It was all the protagonist's amplified fear—the flickering light was a loose connection, the shadow was a tree branch, the footsteps were the upstairs neighbor."
# END BLOCK: reveal


# ============================================================================
# _setup_branches() — 设置分支数据（前进/后退/查看）/ Setup branch data (forward/back/inspect)
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# AI_FILL: branches
	# 玩家在惊吓点选择前进/后退/查看 / Player chooses forward/back/inspect at scare points
	# 不同选择触发不同惊吓点，最终揭示非鬼怪真相
	# Different choices trigger different scares, ultimately revealing non-supernatural truth

	branches_data = [
		{
			"id": "first_choice",
			"prompt": "走廊深处传来声响... / A sound from deep in the corridor...",
			"options": [
				{"text": "继续前进 / Go Forward", "next": "scare_light"},
				{"text": "后退 / Go Back", "next": "scare_footsteps"},
				{"text": "查看四周 / Look Around", "next": "scare_mirror"},
			]
		},
		{
			"id": "second_choice",
			"prompt": "前方有一扇半开的门... / A half-open door ahead...",
			"options": [
				{"text": "推门进去 / Enter the Door", "next": "scare_door"},
				{"text": "绕道而行 / Go Around", "next": "ending_reveal"},
			]
		},
	]
# END BLOCK: branches


# ============================================================================
# _play_script() — 加载剧本数据 / Load script data
# ============================================================================
# BLOCK: script
func _play_script() -> void:
	# AI_FILL: script
	# 以下为示例剧本，AI 应替换为实际剧本内容
	# 剧本含 scare_trigger（惊吓触发）和 reveal_scene（真相揭示）特殊场景类型
	# Below is sample script; AI should replace with actual content
	# Script has scare_trigger and reveal_scene special scene types

	script_data = [
		{
			"scene": "开场 / Opening",
			"camera": {"position": Vector3(0, 1.6, 4), "look_at": Vector3(0, 1.6, 0), "fov": 60},
			"narration": "深夜，你独自走进废弃医院的走廊。/ Late night, you walk alone into the abandoned hospital corridor.",
			"dialogue": [
				{"speaker": 0, "text": "...就只是一个废弃医院而已。/ ...it's just an abandoned hospital."},
			],
			"actions": [],
			"branch": "first_choice"
		},
		{
			"scene": "灯光惊吓 / Light Scare",
			"camera": {"position": Vector3(0, 1.6, 2), "look_at": Vector3(0, 2.5, 0), "fov": 50},
			"narration": "头顶的灯突然疯狂闪烁！/ The overhead light suddenly flickers wildly!",
			"dialogue": [
				{"speaker": 0, "text": "什么——！/ What—!"},
			],
			"actions": [],
			"scare_trigger": 0
		},
		{
			"scene": "镜子惊吓 / Mirror Scare",
			"camera": {"position": Vector3(-2, 1.6, -1), "look_at": Vector3(-3, 1, -2), "fov": 45},
			"narration": "镜子里...闪过一个影子。/ In the mirror... a shadow flashes.",
			"dialogue": [],
			"actions": [],
			"scare_trigger": 1
		},
		{
			"scene": "脚步声惊吓 / Footsteps Scare",
			"camera": {"position": Vector3(0, 1.6, 5), "look_at": Vector3(0, 1.6, 3), "fov": 55},
			"narration": "身后...传来脚步声。/ Behind you... footsteps.",
			"dialogue": [
				{"speaker": 0, "text": "谁在那里？！/ Who's there?!"},
			],
			"actions": [],
			"scare_trigger": 2,
			"branch": "second_choice"
		},
		{
			"scene": "门后黑影 / Door Shadow",
			"camera": {"position": Vector3(2, 1.6, -2), "look_at": Vector3(3, 1, -4), "fov": 40},
			"narration": "门后有一团黑影在蠕动... / A dark mass writhes behind the door...",
			"dialogue": [],
			"actions": [],
			"scare_trigger": 3
		},
		{
			"scene": "真相揭示 / Reveal",
			"camera": {"position": Vector3(0, 2, 6), "look_at": Vector3.ZERO, "fov": 50},
			"narration": "天亮了。一切恐惧都在阳光下消散。/ Dawn breaks. All fears dissolve in sunlight.",
			"dialogue": [
				{"speaker": 0, "text": "原来...都是我自己吓自己。/ So... I was just scaring myself."},
			],
			"actions": [],
			"reveal_scene": true
		},
	]
# END BLOCK: script


# ============================================================================
# _get_character_name(index) — 获取角色名称 / Get character name by index
# ============================================================================
func _get_character_name(index: int) -> String:
	if index >= 0 and index < characters_list.size():
		return characters_list[index].get_meta("name", "Unknown")
	return "内心独白 / Inner Voice"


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
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
