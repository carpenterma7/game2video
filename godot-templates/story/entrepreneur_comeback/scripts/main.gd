# ============================================================================
# main.gd — 创业逆袭主脚本（双输出根脚本）
# main.gd — Entrepreneur Comeback Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/entrepreneur_comeback
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 办公室切换+数据图表+路演高潮
#   Video mode → delegates to cinematic.gd for office switch + chart + roadshow
#   游戏模式 → 委托 gameplay.gd 投资决策选择
#   Game mode → delegates to gameplay.gd for investment decisions
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var characters_node: Node = $Characters
@onready var chart_node: Node3D = $DataChart
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var valuation_label: Label = $UI/ValuationLabel
@onready var phase_label: Label = $UI/PhaseLabel
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 80.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []          # 角色节点列表 / Character node list
var script_data: Array = []               # 剧本数据 / Script data
var branches_data: Array = []             # 分支数据 / Branch data
var chart_bars: Array = []                # 柱状图柱子列表 / Bar chart bars
var is_video_mode: bool = false           # 是否视频模式 / Is video mode
var current_scene_index: int = 0          # 当前场景索引 / Current scene index
var current_valuation: float = 0.0        # 当前估值（百万）/ Current valuation (millions)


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

	# 构建数据图表 / Build data chart
	_build_chart()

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
# BLOCK: founder
func _spawn_characters() -> void:
	# AI_FILL: founder
	# 以下为示例创始人数据，AI 应替换为实际创始人设定
	# Below is sample data; AI should replace with actual founder settings

	var characters_data: Array = [
		{
			"name": "陈默 / Chen Mo",
			"color": Color(0.3, 0.8, 0.6),
			"position": Vector3(0, 0, 0),
			"model_path": ""
		},
		{
			"name": "投资人 / Investor",
			"color": Color(1.0, 0.7, 0.3),
			"position": Vector3(2.5, 0, 0),
			"model_path": ""
		},
		{
			"name": "合伙人 / Co-founder",
			"color": Color(0.6, 0.7, 1.0),
			"position": Vector3(-2.5, 0, 0),
			"model_path": ""
		},
	]

	# 遍历创建角色 / Iterate and create characters
	for data in characters_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: founder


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
# _setup_scene() — 设置场景环境（创业项目设定）/ Setup scene environment
# ============================================================================
# BLOCK: startup_idea
func _setup_scene() -> void:
	# AI_FILL: startup_idea
	# AI 填入创业项目设定，影响场景描述与估值起点
	# AI fills startup project details, affecting scene description and valuation base

	var startup_idea: String = "一个面向年轻人的二手交易平台 / A peer-to-peer resale platform for young people"
	var startup_idea_en: String = "A peer-to-peer resale platform for young people"

	# 初始估值 / Initial valuation
	current_valuation = 0.0  # 从零开始 / Start from zero
	_update_valuation(current_valuation)
# END BLOCK: startup_idea


# ============================================================================
# _setup_branches() — 设置分支数据（投资决策）/ Setup branch data
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# 投资决策分支：在关键节点选择，影响公司估值走向
	# Investment decision branches: choices at key points affect valuation

	# next 值为 script_data 索引：2=障碍二, 3=突破, 5=失败结局
	# next values are script_data indices: 2=obstacle 2, 3=breakthrough, 5=failure
	branches_data = [
		{
			"id": "choice_funding",
			"prompt": "资金告急，你接受哪笔投资？/ Funding crisis, which investment?",
			"options": [
				{"text": "接受投资A（估值高但控股权低）/ Accept A (high val, low control)", "next": 2},
				{"text": "接受投资B（估值低但控股权高）/ Accept B (low val, high control)", "next": 2},
				{"text": "拒绝，继续找 / Decline, keep searching", "next": 5},
			]
		},
		{
			"id": "choice_team",
			"prompt": "核心团队出现分歧，你如何处理？/ Team conflict, how to handle?",
			"options": [
				{"text": "重组团队 / Restructure team", "next": 3},
				{"text": "妥协让步 / Compromise", "next": 3},
				{"text": "放弃创业 / Give up", "next": 5},
			]
		},
	]
# END BLOCK: branches


# ============================================================================
# _play_script() — 加载剧本数据 / Load script data
# ============================================================================
# BLOCK: script
func _play_script() -> void:
	# 剧本由创业起步→障碍→突破→结局四段构成
	# Script consists of startup→obstacles→breakthrough→ending phases

	# AI_FILL: obstacles
	# 障碍事件场景（资金/团队/竞品）/ Obstacle scenes (funding/team/competitor)
	var obstacle_scenes: Array = [
		{
			"scene": "创业起步 / Startup",
			"phase": "创业 / Founding",
			"valuation": 5.0,  # 估值(百万) / Valuation (millions)
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
			"narration": "三个人的团队，一间地下室，一个改变世界的梦想。/ Three people, a basement, a dream to change the world.",
			"dialogue": [
				{"speaker": 0, "text": "我们的产品一定能改变行业。/ Our product will change the industry."},
				{"speaker": 2, "text": "那就干吧！/ Let's do it!"},
			],
			"actions": []
		},
		{
			"scene": "障碍-资金 / Obstacle - Funding",
			"phase": "融资 / Fundraising",
			"valuation": 8.0,
			"camera": {"position": Vector3(3, 2, 3), "look_at": Vector3.ZERO},
			"narration": "三个月后，资金链断裂。/ Three months later, the funding chain broke.",
			"dialogue": [
				{"speaker": 1, "text": "我可以投你们，但条件... / I can invest, but the terms..."},
				{"speaker": 0, "text": "这条件太苛刻了。/ These terms are too harsh."},
			],
			"actions": [],
			"branch": "choice_funding"
		},
		{
			"scene": "障碍-团队 / Obstacle - Team",
			"phase": "内耗 / Internal Conflict",
			"valuation": 12.0,
			"camera": {"position": Vector3(-3, 2, 3), "look_at": Vector3.ZERO},
			"narration": "拿到融资后，团队却出现了裂痕。/ After funding, cracks appeared in the team.",
			"dialogue": [
				{"speaker": 2, "text": "我觉得方向该调整。/ I think we should adjust direction."},
				{"speaker": 0, "text": "现在改方向等于自杀。/ Changing direction now is suicide."},
			],
			"actions": [],
			"branch": "choice_team"
		},
	]

	# AI_FILL: breakthrough
	# 突破点场景（路演/产品发布高潮）/ Breakthrough scenes (roadshow/launch climax)
	var breakthrough_scenes: Array = [
		{
			"scene": "突破-路演 / Breakthrough - Roadshow",
			"phase": "路演 / Roadshow",
			"valuation": 50.0,
			"camera": {"position": Vector3(0, 3, 6), "look_at": Vector3.ZERO},
			"narration": "路演日，一切赌在这一场。/ Roadshow day, everything rides on this.",
			"dialogue": [
				{"speaker": 0, "text": "我们的用户增长了300%。/ Our users grew 300%."},
				{"speaker": 1, "text": "令人印象深刻。/ Impressive."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
	]

	# AI_FILL: outcome
	# 结局场景（成功/失败）/ Ending scenes (success/failure)
	var outcome_scenes: Array = [
		{
			"scene": "成功-发布 / Success - Launch",
			"phase": "发布 / Launch",
			"valuation": 200.0,
			"camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
			"narration": "从地下室到发布会，估值翻了40倍。/ From basement to launch, valuation grew 40x.",
			"dialogue": [
				{"speaker": 0, "text": "我们做到了！/ We did it!"},
				{"speaker": 2, "text": "这只是开始。/ This is just the beginning."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
		{
			"scene": "失败结局 / Failure Ending",
			"phase": "终结 / End",
			"valuation": 0.0,
			"camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
			"narration": "创业九死一生，这次输了。/ Startups are 9 deaths 1 life; this time we lost.",
			"dialogue": [
				{"speaker": 0, "text": "如果当初做了不同的选择... / If only I had made different choices..."},
			],
			"actions": []
		},
	]

	script_data = obstacle_scenes + breakthrough_scenes + outcome_scenes
# END BLOCK: script


# ============================================================================
# _build_chart() — 构建数据图表（柱状图）/ Build data chart (bar chart)
# ============================================================================
func _build_chart() -> void:
	# 创建 5 根柱子代表不同阶段估值 / Create 5 bars for phase valuations
	var bar_count: int = 5
	var bar_width: float = 0.5
	var bar_spacing: float = 0.8
	var start_x: float = -(bar_count - 1) * bar_spacing / 2.0

	for i in range(bar_count):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(bar_width, 0.01, bar_width)  # 初始高度近零 / Initial height near zero
		bar.mesh = box
		bar.position = Vector3(start_x + i * bar_spacing, 0.005, 0)
		var mat := StandardMaterial3D.new()
		# 渐变色：蓝→绿→黄→橙→红 / Gradient: blue→green→yellow→orange→red
		var hue: float = 0.6 - float(i) / float(bar_count - 1) * 0.5
		mat.albedo_color = Color.from_hsv(hue, 0.7, 0.9)
		mat.roughness = 0.4
		bar.material_override = mat
		chart_node.add_child(bar)
		chart_bars.append(bar)

	# 图表底座 / Chart base
	var base_mesh := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(bar_count * bar_spacing + 0.5, 0.05, 1.2)
	base_mesh.mesh = base_box
	base_mesh.position = Vector3(0, 0, 0)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.2, 0.2, 0.25, 0.9)
	base_mat.roughness = 0.8
	base_mesh.material_override = base_mat
	chart_node.add_child(base_mesh)

	# 图表标题 / Chart title
	var title := Label3D.new()
	title.text = "公司估值(百万) / Valuation (M)"
	title.position = Vector3(0, 2.5, 0)
	title.font_size = 24
	title.outline_size = 6
	title.billboard = 1
	title.modulate = Color(0.7, 1.0, 0.7)
	chart_node.add_child(title)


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
# _update_valuation(value) — 更新估值显示 / Update valuation display
# ============================================================================
func _update_valuation(value: float) -> void:
	current_valuation = value
	valuation_label.text = "估值 / Valuation: %.1fM" % value


# ============================================================================
# _update_phase(phase_text) — 更新阶段标签 / Update phase label
# ============================================================================
func _update_phase(phase_text: String) -> void:
	phase_label.text = phase_text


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
