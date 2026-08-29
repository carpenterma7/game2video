# ============================================================================
# main.gd — 角色剧情主脚本（双输出根脚本）
# main.gd — Character Drama Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/character_drama
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 多机位+打字机对话
#   Video mode → delegates to cinematic.gd for multi-camera + typewriter
#   游戏模式 → 委托 gameplay.gd 分支选择系统
#   Game mode → delegates to gameplay.gd for branch choices
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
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
var characters_list: Array = []     # 角色节点列表 / Character node list
var script_data: Array = []          # 剧本数据 / Script data
var branches_data: Array = []        # 分支数据 / Branch data
var is_video_mode: bool = false      # 是否视频模式 / Is video mode
var current_scene_index: int = 0     # 当前场景索引 / Current scene index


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

	# 设置场景环境 / Setup scene environment
	_setup_scene()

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
# _spawn_characters() — 生成角色 / Spawn characters
# ============================================================================
# BLOCK: characters
func _spawn_characters() -> void:
	# AI_FILL: characters
	# 以下为示例角色数据，AI 应替换为实际角色设定
	# Below is sample data; AI should replace with actual character settings

	var characters_data: Array = [
		{
			"name": "角色A / Character A",
			"color": Color(0.6, 0.8, 1.0),
			"position": Vector3(-1.5, 0, 0),
			"model_path": ""
		},
		{
			"name": "角色B / Character B",
			"color": Color(1.0, 0.6, 0.7),
			"position": Vector3(1.5, 0, 0),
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
# _setup_scene() — 设置场景环境 / Setup scene environment
# ============================================================================
# BLOCK: scene_desc
func _setup_scene() -> void:
	# AI_FILL: scene_desc
	# AI 根据场景描述设置灯光、雾效、天空等
	# AI sets lighting, fog, sky, etc. based on scene description

	var scene_desc: String = ""       # AI 填入中文场景描述 / AI fills Chinese description
	var scene_desc_en: String = ""    # AI 填入英文场景描述 / AI fills English description

	# 示例：根据描述调整灯光 / Example: adjust lighting based on description
	# if scene_desc contains "夜晚" or "night":
	#     light.light_energy = 0.3
	#     light.rotation = Vector3(...)
	# END BLOCK: scene_desc


# ============================================================================
# _setup_branches() — 设置分支数据 / Setup branch data
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# AI_FILL: branches
	# 以下为示例分支数据，AI 应替换为实际分支选项
	# Below is sample data; AI should replace with actual branch choices

	branches_data = [
		{
			"id": "choice_1",
			"prompt": "你选择怎么做？/ What do you choose?",
			"options": [
				{"text": "选项A / Option A", "next": 1},
				{"text": "选项B / Option B", "next": 2},
			]
		},
		{
			"id": "choice_2",
			"prompt": "接下来？/ What next?",
			"options": [
				{"text": "继续 / Continue", "next": 3},
				{"text": "结束 / End", "next": -1},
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
	# Below is sample script; AI should replace with actual content

	script_data = [
		{
			"scene": "开场 / Opening",
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
			"narration": "在一个安静的下午，两个朋友相遇了。/ On a quiet afternoon, two friends met.",
			"dialogue": [
				{"speaker": 0, "text": "你好！好久不见。/ Hello! Long time no see."},
				{"speaker": 1, "text": "是啊，你最近怎么样？/ Yeah, how have you been?"},
			],
			"actions": []
		},
		{
			"scene": "对话 / Conversation",
			"camera": {"position": Vector3(3, 2, 3), "look_at": Vector3.ZERO},
			"dialogue": [
				{"speaker": 0, "text": "我最近在学做游戏。/ I've been learning game development."},
				{"speaker": 1, "text": "真的吗？那太酷了！/ Really? That's cool!"},
			],
			"actions": [],
			"branch": "choice_1"
		},
		{
			"scene": "结尾A / Ending A",
			"camera": {"position": Vector3(0, 3, 4), "look_at": Vector3.ZERO},
			"dialogue": [
				{"speaker": 0, "text": "那我们一起做个项目吧！/ Let's work on a project together!"},
			],
			"actions": []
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
