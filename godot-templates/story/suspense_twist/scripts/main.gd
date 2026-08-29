# ============================================================================
# main.gd — 悬疑反转主脚本（双输出根脚本）
# main.gd — Suspense Twist Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/suspense_twist
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 紧张机位+线索特写+反转拉远
#   Video mode → delegates to cinematic.gd for tense camera + clue close-up + twist pull-back
#   游戏模式 → 委托 gameplay.gd 线索收集+真相选择
#   Game mode → delegates to gameplay.gd for clue collection + truth choice
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var characters_node: Node = $Characters
@onready var clues_node: Node = $Clues
@onready var atmosphere_node: Node = $Atmosphere
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var clue_counter: Label = $UI/ClueCounter
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 60.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []      # 角色节点列表 / Character node list
var clues_list: Array = []            # 线索节点列表 / Clue node list
var collected_clues: int = 0          # 已收集线索数 / Collected clue count
var script_data: Array = []           # 剧本数据 / Script data
var branches_data: Array = []         # 分支数据 / Branch data
var twist_text: String = ""           # 反转真相文本 / Twist truth text
var red_herring_text: String = ""     # 误导信息文本 / Red herring text
var setup_desc: String = ""           # 铺垫场景描述 / Setup scene description
var is_video_mode: bool = false       # 是否视频模式 / Is video mode


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 生成角色 / Spawn characters
	_spawn_characters()

	# 生成线索 / Spawn clues
	_spawn_clues()

	# 设置场景环境 / Setup scene environment
	_setup_scene()

	# 设置氛围粒子 / Setup atmosphere particles
	_setup_atmosphere()

	# 设置反转与误导 / Setup twist and red herring
	_setup_twist()

	# 设置分支数据 / Setup branch data
	_setup_branches()

	# 加载剧本数据 / Load script data
	_play_script()

	# 更新线索计数器 / Update clue counter
	_update_clue_counter()

	if is_video_mode:
		# 视频模式：启动电影编排 / Video mode: start cinematic sequence
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		# 游戏模式：启用交互 / Game mode: enable interaction
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _spawn_characters() — 生成角色 / Spawn characters
# ============================================================================
# BLOCK: characters
func _spawn_characters() -> void:
	# AI_FILL: characters
	# 以下为示例角色数据，AI 应替换为实际角色设定
	# 角色含 surface_identity（表面身份）与 true_identity（真实身份，反转揭示）
	# Below is sample data; AI should replace with actual character settings
	# Characters have surface_identity & true_identity (revealed at twist)

	var characters_data: Array = [
		{
			"name": "侦探 / Detective",
			"color": Color(0.5, 0.7, 1.0),
			"position": Vector3(-1.5, 0, 0),
			"surface_identity": "调查者 / Investigator",
			"true_identity": "真正的凶手 / The real killer",
			"model_path": ""
		},
		{
			"name": "嫌疑人 / Suspect",
			"color": Color(1.0, 0.5, 0.5),
			"position": Vector3(1.5, 0, 0),
			"surface_identity": "可疑的邻居 / Suspicious neighbor",
			"true_identity": "无辜的受害者 / Innocent victim",
			"model_path": ""
		},
	]

	# 遍历创建角色 / Iterate and create characters
	for data in characters_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: characters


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

	# 角色头顶名称标签 / Name label above character
	var label := Label3D.new()
	label.text = data.get("name", "Character")
	label.position = Vector3(0, 2.2, 0)
	label.font_size = 32
	label.outline_size = 8
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	char_node.add_child(label)

	# 存储元数据 / Store metadata
	char_node.set_meta("name", data.get("name", "Character"))
	char_node.set_meta("color", data.get("color", Color.WHITE))
	char_node.set_meta("surface_identity", data.get("surface_identity", ""))
	char_node.set_meta("true_identity", data.get("true_identity", ""))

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
	mat.roughness = 0.5
	mesh.material_override = mat
	parent.add_child(mesh)


# ============================================================================
# _spawn_clues() — 生成线索 / Spawn clues
# ============================================================================
# BLOCK: clues
func _spawn_clues() -> void:
	# AI_FILL: clues
	# 以下为示例线索数据，AI 应替换为实际线索
	# 线索含 id/name/description/position/points_to（指向哪个角色或真相）
	# Below is sample data; AI should replace with actual clues
	# Clues have id/name/description/position/points_to

	var clues_data: Array = [
		{
			"id": "clue_1",
			"name": "带血的手套 / Bloody Glove",
			"description": "现场发现一只带血的手套，不属于嫌疑人。/ A bloody glove found at the scene, not the suspect's.",
			"position": Vector3(-2, 0.5, 1),
			"points_to": "twist"
		},
		{
			"id": "clue_2",
			"name": "撕碎的日记 / Torn Diary",
			"description": "日记中提到了一个秘密，被人为撕掉关键页。/ The diary mentions a secret, key pages torn out.",
			"position": Vector3(2, 0.5, 1),
			"points_to": "red_herring"
		},
		{
			"id": "clue_3",
			"name": "监控录像 / Security Footage",
			"description": "录像显示时间被篡改，有人在掩盖真相。/ Footage timestamps tampered, someone hiding the truth.",
			"position": Vector3(0, 0.5, -1.5),
			"points_to": "twist"
		},
	]

	# 遍历创建线索 / Iterate and create clues
	for data in clues_data:
		var clue_node: Node3D = _create_clue(data)
		clues_node.add_child(clue_node)
		clues_list.append(clue_node)
		print("[main] 线索生成 / Clue spawned: ", data.get("name", ""))
# END BLOCK: clues


# ============================================================================
# _create_clue(data) — 创建单个线索节点 / Create a single clue node
# ============================================================================
func _create_clue(data: Dictionary) -> Node3D:
	var clue_node := Node3D.new()
	clue_node.name = data.get("name", "Clue")
	clue_node.position = data.get("position", Vector3.ZERO)

	# 线索用发光小方块表示（程序化几何体）/ Clue shown as glowing box (procedural)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	mesh.mesh = box
	mesh.position = Vector3(0, 0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.2)
	mat.emission_energy_multiplier = 1.5
	mesh.material_override = mat
	clue_node.add_child(mesh)

	# 线索上方名称标签 / Clue name label above
	var label := Label3D.new()
	label.text = data.get("name", "Clue")
	label.position = Vector3(0, 1.0, 0)
	label.font_size = 24
	label.outline_size = 6
	label.billboard = 1
	label.modulate = Color(1.0, 0.85, 0.3)
	clue_node.add_child(label)

	# 存储元数据 / Store metadata
	clue_node.set_meta("id", data.get("id", ""))
	clue_node.set_meta("name", data.get("name", "Clue"))
	clue_node.set_meta("description", data.get("description", ""))
	clue_node.set_meta("points_to", data.get("points_to", ""))
	clue_node.set_meta("collected", false)

	return clue_node


# ============================================================================
# _setup_scene() — 设置场景环境 / Setup scene environment
# ============================================================================
# BLOCK: setup
func _setup_scene() -> void:
	# AI_FILL: setup
	# AI 根据铺垫场景描述设置灯光、雾效、氛围
	# AI sets lighting, fog, atmosphere based on setup description

	setup_desc = "深夜的旧仓库，灯光昏暗，空气中弥漫着灰尘。时间：午夜12点。"
	# setup_desc_en = "An old warehouse at midnight, dim lighting, dust in the air. Time: 12 AM."

	# 示例：悬疑场景降低灯光强度 / Example: lower light for suspense
	light.light_energy = 0.4
	light.light_color = Color(0.4, 0.5, 0.8)
# END BLOCK: setup


# ============================================================================
# _setup_atmosphere() — 设置氛围粒子（雾尘）/ Setup atmosphere particles (dust)
# ============================================================================
func _setup_atmosphere() -> void:
	# 创建悬浮灰尘粒子（程序化）/ Create floating dust particles (procedural)
	var particles := GPUParticles3D.new()
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0.1, 0)
	mat.spread = 30.0
	mat.gravity = Vector3(0, -0.05, 0)
	mat.initial_velocity_min = 0.1
	mat.initial_velocity_max = 0.3
	mat.scale_min = 0.02
	mat.scale_max = 0.05
	mat.color = Color(0.6, 0.6, 0.7, 0.3)
	particles.process_material = mat
	particles.amount = 80
	particles.lifetime = 4.0
	particles.position = Vector3(0, 2, 0)
	# 粒子用小方块网格（程序化）/ Particles use small box mesh (procedural)
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, 0.05)
	particles.draw_pass_1 = box
	atmosphere_node.add_child(particles)


# ============================================================================
# _setup_twist() — 设置反转与误导 / Setup twist and red herring
# ============================================================================
# BLOCK: twist
func _setup_twist() -> void:
	# AI_FILL: twist
	# AI 填入反转真相与误导信息
	# AI fills twist truth and red herring

	twist_text = "侦探自己就是凶手，他一直在引导所有人怀疑无辜的邻居。/ The detective is the killer, guiding everyone to suspect the innocent neighbor."
	red_herring_text = "嫌疑人有前科，而且案发时没有不在场证明。/ The suspect has a criminal record and no alibi at the time of the crime."
# END BLOCK: twist


# ============================================================================
# _setup_branches() — 设置分支数据 / Setup branch data
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# AI_FILL: branches
	# 玩家收集线索后选择相信谁 / Player chooses who to believe after collecting clues
	# 不同选择揭示不同真相层 / Different choices reveal different truth layers

	branches_data = [
		{
			"id": "truth_choice",
			"prompt": "你相信谁？/ Who do you believe?",
			"options": [
				{"text": "相信侦探 / Trust the Detective", "next": "ending_wrong"},
				{"text": "相信嫌疑人 / Trust the Suspect", "next": "ending_twist"},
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
	# 剧本含 clue_focus（线索特写镜头）和 twist_reveal（反转揭示）特殊场景类型
	# Below is sample script; AI should replace with actual content
	# Script has clue_focus (clue close-up) and twist_reveal (twist reveal) special scene types

	script_data = [
		{
			"scene": "铺垫 / Setup",
			"camera": {"position": Vector3(0, 1.8, 5), "look_at": Vector3.ZERO, "fov": 55},
			"narration": "午夜，旧仓库。一切看似平静，但暗流涌动。/ Midnight, old warehouse. All seems calm, but undercurrents stir.",
			"dialogue": [
				{"speaker": 0, "text": "这件案子...比想象中复杂。/ This case... more complex than expected."},
				{"speaker": 1, "text": "我什么都没做，你为什么盯着我？/ I did nothing, why are you watching me?"},
			],
			"actions": []
		},
		{
			"scene": "线索特写 / Clue Close-up",
			"camera": {"position": Vector3(-2, 1, 1.5), "look_at": Vector3(-2, 0.5, 1), "fov": 30},
			"narration": "地上有一只手套...上面有血迹。/ A glove on the ground... with blood.",
			"dialogue": [],
			"actions": [],
			"clue_focus": 0
		},
		{
			"scene": "误导 / Red Herring",
			"camera": {"position": Vector3(2, 1.8, 3), "look_at": Vector3(1.5, 0, 0)},
			"narration": "嫌疑人有前科，案发时没有不在场证明。/ The suspect has a record, no alibi.",
			"dialogue": [
				{"speaker": 0, "text": "你的过去很不干净。/ Your past is dirty."},
				{"speaker": 1, "text": "那都是以前的事了！/ That was all in the past!"},
			],
			"actions": [],
			"branch": "truth_choice"
		},
		{
			"scene": "反转揭示 / Twist Reveal",
			"camera": {"position": Vector3(0, 5, 8), "look_at": Vector3.ZERO, "fov": 40},
			"narration": "真相揭开的那一刻，所有人都愣住了。/ The moment truth was revealed, everyone froze.",
			"dialogue": [
				{"speaker": 0, "text": "是的...从头到尾都是我。/ Yes... it was me all along."},
			],
			"actions": [],
			"twist_reveal": true
		},
	]
# END BLOCK: script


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
# _collect_clue(clue_node) — 收集线索 / Collect a clue
# ============================================================================
func _collect_clue(clue_node: Node3D) -> void:
	if clue_node.get_meta("collected", false):
		return
	clue_node.set_meta("collected", true)
	collected_clues += 1
	_update_clue_counter()
	print("[main] 收集线索 / Collected clue: ", clue_node.get_meta("name", ""))
	# 线索收集后缩小并淡出 / Shrink and fade clue after collection
	var tween := create_tween()
	tween.tween_property(clue_node, "scale", Vector3.ZERO, 0.3)


# ============================================================================
# _update_clue_counter() — 更新线索计数器 / Update clue counter
# ============================================================================
func _update_clue_counter() -> void:
	var total: int = clues_list.size()
	clue_counter.text = "线索 %d/%d / Clues %d/%d" % [collected_clues, total, collected_clues, total]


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
