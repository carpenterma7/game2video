# ============================================================================
# main.gd — 职场故事主脚本（双输出根脚本）
# main.gd — Workplace Drama Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/workplace_drama
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 工位/会议室+表情特写+deadline倒计时
#   Video mode → delegates to cinematic.gd for workstation + close-up + countdown
#   游戏模式 → 委托 gameplay.gd 硬刚/圆滑/求助选择
#   Game mode → delegates to gameplay.gd for confront/smooth/help choices
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var characters_node: Node = $Characters
@onready var office_node: Node3D = $Office
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var countdown_label: Label = $UI/CountdownLabel
@onready var relation_label: Label = $UI/RelationLabel
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 70.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []          # 角色节点列表 / Character node list
var script_data: Array = []               # 剧本数据 / Script data
var branches_data: Array = []             # 分支数据 / Branch data
var is_video_mode: bool = false           # 是否视频模式 / Is video mode
var current_scene_index: int = 0          # 当前场景索引 / Current scene index
var relationship_value: int = 0           # 职场关系值 / Workplace relationship value
var deadline_days: int = 30               # deadline倒计时(天) / Deadline countdown (days)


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

	# 构建办公室装饰 / Build office decor
	_build_office()

	# 初始化 UI / Initialize UI
	_update_relationship(0)
	_update_countdown(deadline_days)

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
# BLOCK: employee
func _spawn_characters() -> void:
	# AI_FILL: employee
	# 以下为示例主角员工数据，AI 应替换为实际主角设定
	# Below is sample data; AI should replace with actual protagonist settings

	# 主角员工 / Protagonist employee
	var protagonist_data: Array = [
		{
			"name": "苏然 / Su Ran",
			"color": Color(0.4, 0.8, 1.0),
			"position": Vector3(0, 0, 0),
			"model_path": ""
		},
	]

	# AI_FILL: colleagues
	# 同事设定（盟友/对手）/ Colleague settings (ally/rival)
	var colleagues_data: Array = [
		{
			"name": "张经理 / Manager Zhang",
			"color": Color(1.0, 0.6, 0.3),
			"position": Vector3(2.5, 0, 0),
			"model_path": ""
		},
		{
			"name": "李同事 / Colleague Li",
			"color": Color(0.6, 1.0, 0.5),
			"position": Vector3(-2.5, 0, 0),
			"model_path": ""
		},
	]

	# 合并角色列表 / Merge character lists
	var characters_data: Array = protagonist_data + colleagues_data

	# 遍历创建角色 / Iterate and create characters
	for data in characters_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: employee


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
# _setup_scene() — 设置场景环境（核心项目设定）/ Setup scene environment
# ============================================================================
# BLOCK: project
func _setup_scene() -> void:
	# AI_FILL: project
	# AI 填入核心项目设定，影响 deadline 与场景描述
	# AI fills core project details, affecting deadline and scene description

	var project_name: String = "新一代电商平台重构 / Next-gen e-commerce platform rebuild"
	var project_deadline: int = 30  # deadline 天数 / Deadline days
	var project_desc: String = "公司年度核心项目，要求30天内完成重构上线。/ Company's core annual project, 30-day deadline."

	deadline_days = project_deadline
# END BLOCK: project


# ============================================================================
# _setup_branches() — 设置分支数据（硬刚/圆滑/求助）/ Setup branch data
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# 硬刚/圆滑/求助分支：在冲突点选择，影响职场关系值与结局
	# Confront/smooth/help branches: choices at conflicts affect relationship & ending

	# next 值为 script_data 索引：2=冲突二, 3=解决, 5=失败结局
	# next values are script_data indices: 2=conflict 2, 3=resolution, 5=failure
	branches_data = [
		{
			"id": "choice_conflict_1",
			"prompt": "张经理抢了你的方案功劳，你怎么做？/ Manager Zhang took credit, what do you do?",
			"options": [
				{"text": "硬刚：当面对质 / Confront directly", "next": 2, "relation": -1},
				{"text": "圆滑：私下沟通 / Smooth: private talk", "next": 2, "relation": 1},
				{"text": "求助：找领导协调 / Seek help: ask boss", "next": 2, "relation": 2},
			]
		},
		{
			"id": "choice_conflict_2",
			"prompt": "deadline迫近，团队要撤人，你怎么办？/ Deadline near, team pulling out?",
			"options": [
				{"text": "硬刚：强行推进 / Force push", "next": 5, "relation": -2},
				{"text": "圆滑：协调资源 / Smooth: coordinate", "next": 3, "relation": 1},
				{"text": "求助：向上级申请 / Seek help: escalate", "next": 3, "relation": 2},
			]
		},
	]
# END BLOCK: branches


# ============================================================================
# _play_script() — 加载剧本数据 / Load script data
# ============================================================================
# BLOCK: script
func _play_script() -> void:
	# 剧本由项目启动→冲突→解决→结局四段构成
	# Script consists of project start→conflicts→resolution→ending phases

	# AI_FILL: conflicts
	# 冲突事件场景（工位/会议室）/ Conflict scenes (workstation/meeting room)
	var conflict_scenes: Array = [
		{
			"scene": "项目启动 / Project Kickoff",
			"location": "会议室 / Meeting Room",
			"deadline": 30,
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
			"narration": "公司年度核心项目，30天倒计时开始。/ Company's core project, 30-day countdown begins.",
			"dialogue": [
				{"speaker": 1, "text": "这个项目就交给你了，30天必须上线。/ This project is yours, 30 days to launch."},
				{"speaker": 0, "text": "我一定全力以赴。/ I'll give it my all."},
			],
			"actions": []
		},
		{
			"scene": "冲突一-抢功 / Conflict 1 - Credit Theft",
			"location": "工位 / Workstation",
			"deadline": 20,
			"camera": {"position": Vector3(2, 1.5, 3), "look_at": Vector3.ZERO},
			"narration": "你的方案被张经理据为己有。/ Your plan was claimed by Manager Zhang.",
			"dialogue": [
				{"speaker": 1, "text": "这个方案是我带团队做的。/ I led the team on this plan."},
				{"speaker": 0, "text": "（明明是我写的...）/ (I wrote this...)"},
			],
			"actions": [],
			"branch": "choice_conflict_1"
		},
		{
			"scene": "冲突二-撤人 / Conflict 2 - Team Pulled",
			"location": "会议室 / Meeting Room",
			"deadline": 7,
			"camera": {"position": Vector3(-2, 2, 3), "look_at": Vector3.ZERO},
			"narration": "deadline只剩7天，团队却要撤人。/ 7 days left, team being pulled.",
			"dialogue": [
				{"speaker": 1, "text": "李同事被调去别的项目了。/ Colleague Li is reassigned."},
				{"speaker": 0, "text": "现在撤人项目就完了！/ Pulling people now kills the project!"},
			],
			"actions": [],
			"branch": "choice_conflict_2"
		},
	]

	# AI_FILL: resolution
	# 解决与结局场景（成功/失败）/ Resolution & ending scenes (success/failure)
	var resolution_scenes: Array = [
		{
			"scene": "解决-攻坚 / Resolution - Final Push",
			"location": "工位 / Workstation",
			"deadline": 1,
			"camera": {"position": Vector3(0, 2, 4), "look_at": Vector3.ZERO},
			"narration": "最后一天，通宵攻坚。/ Last day, all-night push.",
			"dialogue": [
				{"speaker": 2, "text": "我帮你一起赶进度。/ I'll help you catch up."},
				{"speaker": 0, "text": "谢谢你，李同事。/ Thank you, Colleague Li."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
		{
			"scene": "成功结局-晋升 / Success - Promotion",
			"location": "会议室 / Meeting Room",
			"deadline": 0,
			"camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
			"narration": "项目成功上线，你获得了晋升。/ Project launched successfully, you got promoted.",
			"dialogue": [
				{"speaker": 1, "text": "这次做得不错，恭喜晋升。/ Well done, congratulations on promotion."},
				{"speaker": 0, "text": "感谢大家的支持。/ Thanks for everyone's support."},
			],
			"actions": [
				{"character": 0, "action": "wave"},
			]
		},
		{
			"scene": "失败结局-离职 / Failure - Resignation",
			"location": "工位 / Workstation",
			"deadline": 0,
			"camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
			"narration": "项目失败，你选择了离开。/ Project failed, you chose to leave.",
			"dialogue": [
				{"speaker": 0, "text": "也许换个环境会更好。/ Maybe a new environment would be better."},
			],
			"actions": []
		},
	]

	script_data = conflict_scenes + resolution_scenes
# END BLOCK: script


# ============================================================================
# _build_office() — 构建办公室装饰 / Build office decor
# ============================================================================
func _build_office() -> void:
	# 创建工位（BoxMesh 桌面）/ Create workstations (BoxMesh desks)
	var desk_positions: Array = [Vector3(-3, 0, 1), Vector3(3, 0, 1), Vector3(0, 0, -2)]
	for pos in desk_positions:
		var desk := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.5, 0.08, 0.8)
		desk.mesh = box
		desk.position = Vector3(pos.x, 0.75, pos.z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.35, 0.3)
		mat.roughness = 0.7
		desk.material_override = mat
		office_node.add_child(desk)

		# 椅子（BoxMesh）/ Chair (BoxMesh)
		var chair := MeshInstance3D.new()
		var chair_box := BoxMesh.new()
		chair_box.size = Vector3(0.5, 0.05, 0.5)
		chair.mesh = chair_box
		chair.position = Vector3(pos.x, 0.4, pos.z + 0.6)
		var chair_mat := StandardMaterial3D.new()
		chair_mat.albedo_color = Color(0.2, 0.2, 0.25)
		chair_mat.roughness = 0.8
		chair.material_override = chair_mat
		office_node.add_child(chair)

	# 地板（PlaneMesh）/ Floor (PlaneMesh)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 8)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(0, 0, 0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.15, 0.15, 0.18)
	floor_mat.roughness = 0.9
	floor_mesh.material_override = floor_mat
	office_node.add_child(floor_mesh)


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
# _update_countdown(days) — 更新deadline倒计时 / Update deadline countdown
# ============================================================================
func _update_countdown(days: int) -> void:
	deadline_days = days
	if days > 0:
		countdown_label.text = "deadline: %d天 / %d days" % [days, days]
		# 紧急程度颜色：<=3天红色闪烁 / Urgency color: <=3 days red
		if days <= 3:
			countdown_label.modulate = Color(1.0, 0.2, 0.2, 1.0)
		else:
			countdown_label.modulate = Color(1.0, 0.4, 0.4, 0.95)
	else:
		countdown_label.text = "deadline: 已截止 / Over"


# ============================================================================
# _update_relationship(delta) — 更新职场关系值 / Update relationship value
# ============================================================================
func _update_relationship(delta: int) -> void:
	relationship_value += delta
	var status: String = ""
	if relationship_value >= 3:
		status = "优秀 / Excellent"
	elif relationship_value >= 1:
		status = "良好 / Good"
	elif relationship_value >= 0:
		status = "一般 / Normal"
	else:
		status = "紧张 / Tense"
	relation_label.text = "职场关系 / Relation: %d (%s)" % [relationship_value, status]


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
