# ============================================================================
# main.gd — 励志奋斗主脚本（双输出根脚本）
# main.gd — Inspirational Struggle Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/inspirational_struggle
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 时间线推进+色调转变+励志旁白
#   Video mode → delegates to cinematic.gd for timeline + tone shift + narration
#   游戏模式 → 委托 gameplay.gd 坚持/放弃分支选择
#   Game mode → delegates to gameplay.gd for persist/give-up choices
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var characters_node: Node = $Characters
@onready var timeline_node: Node3D = $Timeline
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var date_label: Label = $UI/DateLabel
@onready var motivational_label: Label = $UI/MotivationalLabel
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 75.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []          # 角色节点列表 / Character node list
var script_data: Array = []               # 剧本数据 / Script data
var branches_data: Array = []             # 分支数据 / Branch data
var motivational_lines: Array = []        # 励志金句列表 / Motivational quotes
var is_video_mode: bool = false           # 是否视频模式 / Is video mode
var current_scene_index: int = 0          # 当前场景索引 / Current scene index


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

	# 设置励志金句 / Setup motivational lines
	_setup_motivational_lines()

	# 设置分支数据 / Setup branch data
	_setup_branches()

	# 加载剧本数据 / Load script data
	_play_script()

	# 构建时间线 / Build timeline visuals
	_build_timeline()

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
# BLOCK: protagonist
func _spawn_characters() -> void:
	# AI_FILL: protagonist
	# 以下为示例主角数据，AI 应替换为实际主角与起点设定
	# Below is sample data; AI should replace with actual protagonist & starting point

	var characters_data: Array = [
		{
			"name": "林远 / Lin Yuan",
			"color": Color(0.5, 0.7, 1.0),
			"position": Vector3(0, 0, 0),
			"model_path": ""
		},
		{
			"name": "导师 / Mentor",
			"color": Color(1.0, 0.8, 0.4),
			"position": Vector3(2.5, 0, 0),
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
func _setup_scene() -> void:
	# 初始暗调（低谷基调），色调转变由 cinematic.gd 在运行时控制
	# Initial dark tone (low-point base); tone shifts controlled by cinematic.gd at runtime
	# AI 可在此调整初始灯光、雾效等 / AI can adjust initial lighting, fog, etc.
	pass


# ============================================================================
# _setup_motivational_lines() — 设置励志金句 / Setup motivational lines
# ============================================================================
# BLOCK: motivational_lines
func _setup_motivational_lines() -> void:
	# AI_FILL: motivational_lines
	# 以下为示例励志金句，AI 应替换为实际金句
	# Below are sample quotes; AI should replace with actual motivational lines
	# 每条金句在高潮场景时居中显示 / Each quote shown centered during climax scenes

	motivational_lines = [
		"所有的坚持，终将闪闪发光。/ All persistence will eventually shine.",
		"低谷不是终点，是蓄力的起点。/ The low point is not the end, but the start of gathering strength.",
		"你吃过的苦，终会变成光。/ The hardships you endure will become light.",
	]
# END BLOCK: motivational_lines


# ============================================================================
# _setup_branches() — 设置分支数据（坚持/放弃）/ Setup branch data
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# 坚持/放弃分支：低谷点选择，放弃→失败结局，坚持→推进剧情
	# Persist/give-up branches: at low points, give up → failure ending, persist → advance

	# next 值为 script_data 数组索引：2=转折一, 3=转折二, 5=失败结局
	# next values are script_data indices: 2=turning 1, 3=turning 2, 5=failure ending
	branches_data = [
		{
			"id": "choice_low_1",
			"prompt": "面对第一次低谷，你的选择？/ At the first low point, your choice?",
			"options": [
				{"text": "坚持 / Persist", "next": 2},
				{"text": "放弃 / Give Up", "next": 5},
			]
		},
		{
			"id": "choice_low_2",
			"prompt": "再次跌入谷底，你的选择？/ Falling again, your choice?",
			"options": [
				{"text": "咬牙坚持 / Persist", "next": 3},
				{"text": "放弃 / Give Up", "next": 5},
			]
		},
	]
# END BLOCK: branches


# ============================================================================
# _play_script() — 加载剧本数据 / Load script data
# ============================================================================
# BLOCK: script
func _play_script() -> void:
	# 剧本由低谷→转折→成功三段构成，色调由暗到亮
	# Script consists of low→turning→success phases, tone shifts dark to bright

	# AI_FILL: low_points
	# 低谷事件场景（暗调、压抑）/ Low point scenes (dark tone, oppressive)
	var low_scenes: Array = [
		{
			"scene": "低谷一 / Low Point 1",
			"date": "第1个月 / Month 1",
			"tone": 0.2,  # 色调值 0-1，0=最暗 / Tone value 0-1, 0=darkest
			"camera": {"position": Vector3(0, 1.5, 4), "look_at": Vector3.ZERO},
			"narration": "一切从最卑微的开始。/ It all starts from the humblest beginning.",
			"dialogue": [
				{"speaker": 0, "text": "我又失败了... / I failed again..."},
			],
			"actions": [],
			"branch": "choice_low_1"
		},
		{
			"scene": "低谷二 / Low Point 2",
			"date": "第6个月 / Month 6",
			"tone": 0.3,
			"camera": {"position": Vector3(-2, 2, 4), "look_at": Vector3.ZERO},
			"narration": "半年的努力，似乎什么都没改变。/ Half a year of effort, nothing seems to change.",
			"dialogue": [
				{"speaker": 1, "text": "也许该换个方向。/ Maybe you should try a different direction."},
				{"speaker": 0, "text": "不，我不能放弃。/ No, I can't give up."},
			],
			"actions": [],
			"branch": "choice_low_2"
		},
	]

	# AI_FILL: turning_points
	# 转折点场景（色调渐亮）/ Turning point scenes (tone brightening)
	var turning_scenes: Array = [
		{
			"scene": "转折一 / Turning Point 1",
			"date": "第8个月 / Month 8",
			"tone": 0.6,
			"camera": {"position": Vector3(2, 2.5, 4), "look_at": Vector3.ZERO},
			"narration": "终于看到了一线希望。/ Finally, a glimmer of hope.",
			"dialogue": [
				{"speaker": 1, "text": "你的坚持开始有回报了。/ Your persistence is paying off."},
				{"speaker": 0, "text": "这只是开始。/ This is just the beginning."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
		{
			"scene": "转折二 / Turning Point 2",
			"date": "第10个月 / Month 10",
			"tone": 0.75,
			"camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
			"narration": "越努力，越幸运。/ The harder you work, the luckier you get.",
			"dialogue": [
				{"speaker": 0, "text": "我能感觉到了，快要到了。/ I can feel it, it's almost here."},
			],
			"actions": []
		},
	]

	# AI_FILL: success_scene
	# 成功场景（亮调、激昂）/ Success scenes (bright tone, uplifting)
	var success_scenes: Array = [
		{
			"scene": "成功 / Success",
			"date": "第12个月 / Month 12",
			"tone": 1.0,
			"camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
			"narration": "一年，从谷底到山巅。/ One year, from the valley to the summit.",
			"motivational_index": 0,  # 显示励志金句索引 / Show motivational quote index
			"dialogue": [
				{"speaker": 0, "text": "我做到了！ / I did it!"},
				{"speaker": 1, "text": "我就知道你可以。/ I knew you could."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
		{
			"scene": "失败结局 / Failure Ending",
			"date": "—",
			"tone": 0.1,
			"camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
			"narration": "放弃的人，永远到不了终点。/ Those who give up never reach the end.",
			"dialogue": [
				{"speaker": 0, "text": "如果当初再坚持一下... / If only I had persisted..."},
			],
			"actions": []
		},
	]

	script_data = low_scenes + turning_scenes + success_scenes
# END BLOCK: script


# ============================================================================
# _build_timeline() — 构建时间线视觉元素 / Build timeline visuals
# ============================================================================
func _build_timeline() -> void:
	# 创建日历页占位（PlaneMesh + Label3D）/ Create calendar page placeholder
	var cal_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.5, 1.0)
	cal_mesh.mesh = plane
	cal_mesh.position = Vector3(-3, 2.5, -1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.3, 0.35, 0.8)
	mat.roughness = 0.8
	cal_mesh.material_override = mat
	timeline_node.add_child(cal_mesh)

	# 日历上的日期标签 / Date label on calendar
	var cal_label := Label3D.new()
	cal_label.text = "日历 / Calendar"
	cal_label.position = Vector3(-3, 2.5, 0)
	cal_label.font_size = 24
	cal_label.outline_size = 6
	cal_label.billboard = 1
	cal_label.modulate = Color(0.9, 0.9, 0.95)
	timeline_node.add_child(cal_label)

	# 创建时钟占位（CylinderMesh 表盘）/ Create clock placeholder (cylinder dial)
	var clock_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 0.05
	clock_mesh.mesh = cyl
	clock_mesh.position = Vector3(3, 2.5, -1)
	clock_mesh.rotation = Vector3(0, 0, 0)
	var clock_mat := StandardMaterial3D.new()
	clock_mat.albedo_color = Color(0.2, 0.2, 0.25, 0.9)
	clock_mat.roughness = 0.7
	clock_mesh.material_override = clock_mat
	timeline_node.add_child(clock_mesh)

	# 时钟标签 / Clock label
	var clock_label := Label3D.new()
	clock_label.text = "时间 / Time"
	clock_label.position = Vector3(3, 3.4, 0)
	clock_label.font_size = 24
	clock_label.outline_size = 6
	clock_label.billboard = 1
	clock_label.modulate = Color(0.9, 0.9, 0.95)
	timeline_node.add_child(clock_label)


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
# _show_motivational(index) — 显示励志金句 / Show motivational quote
# ============================================================================
func _show_motivational(index: int) -> void:
	if index < 0 or index >= motivational_lines.size():
		return
	motivational_label.text = motivational_lines[index]
	motivational_label.add_theme_font_size_override("font_size", 48)
	var tween := create_tween()
	tween.tween_property(motivational_label, "modulate:a", 1.0, 1.0)


# ============================================================================
# _hide_motivational() — 隐藏励志金句 / Hide motivational quote
# ============================================================================
func _hide_motivational() -> void:
	var tween := create_tween()
	tween.tween_property(motivational_label, "modulate:a", 0.0, 1.0)
	await tween.finished
	motivational_label.text = ""


# ============================================================================
# _update_date(date_text) — 更新日期显示 / Update date display
# ============================================================================
func _update_date(date_text: String) -> void:
	date_label.text = date_text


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
