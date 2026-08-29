# ============================================================================
# main.gd — 侦探推理主脚本（双输出根脚本）
# main.gd — Mystery Detective Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/mystery_detective
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 现场全景+证据特写+嫌疑人审视+推理揭示
#   Video mode → delegates to cinematic.gd for panorama + evidence close-up + suspect review + deduction
#   游戏模式 → 委托 gameplay.gd 证据收集+指控凶手
#   Game mode → delegates to gameplay.gd for evidence collection + accuse killer
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var characters_node: Node = $Characters
@onready var evidence_node: Node = $Evidence
@onready var atmosphere_node: Node = $Atmosphere
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var evidence_counter: Label = $UI/EvidenceCounter
@onready var choice_layer: CanvasLayer = $ChoiceLayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 90.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []       # 角色节点列表（0=侦探，1+=嫌疑人）/ Character list (0=detective, 1+=suspects)
var evidence_list: Array = []          # 证据节点列表 / Evidence node list
var collected_evidence: int = 0        # 已收集证据数 / Collected evidence count
var script_data: Array = []            # 剧本数据 / Script data
var branches_data: Array = []          # 分支数据 / Branch data
var truth_text: String = ""            # 真相推理文本 / Truth deduction text
var detective_desc: String = ""        # 侦探设定描述 / Detective description
var crime_scene_desc: String = ""      # 案发现场描述 / Crime scene description
var killer_index: int = 1              # 真凶在角色列表中的索引 / Killer index in character list
var is_video_mode: bool = false        # 是否视频模式 / Is video mode


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 设置侦探设定 / Setup detective
	_setup_detective()

	# 生成角色（侦探+嫌疑人）/ Spawn characters (detective + suspects)
	_spawn_characters()

	# 生成证据 / Spawn evidence
	_spawn_evidence()

	# 设置案发现场 / Setup crime scene
	_setup_crime_scene()

	# 设置氛围粒子 / Setup atmosphere particles
	_setup_atmosphere()

	# 设置真相推理 / Setup truth deduction
	_setup_truth()

	# 设置分支数据 / Setup branch data
	_setup_branches()

	# 加载剧本数据 / Load script data
	_play_script()

	# 更新证据计数器 / Update evidence counter
	_update_evidence_counter()

	if is_video_mode:
		# 视频模式：启动电影编排 / Video mode: start cinematic sequence
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		# 游戏模式：启用交互 / Game mode: enable interaction
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _setup_detective() — 设置侦探设定 / Setup detective
# ============================================================================
# BLOCK: detective
func _setup_detective() -> void:
	# AI_FILL: detective
	# AI 填入侦探设定（性格/外貌/风格）
	# AI fills detective settings (personality/appearance/style)

	detective_desc = "冷静睿智的中年侦探，穿灰色风衣，善于观察细节。/ Calm and wise middle-aged detective, grey coat, observant of details."
# END BLOCK: detective


# ============================================================================
# _spawn_characters() — 生成角色（侦探+嫌疑人）/ Spawn characters (detective + suspects)
# ============================================================================
# BLOCK: suspects
func _spawn_characters() -> void:
	# AI_FILL: suspects
	# 以下为示例角色数据，AI 应替换为实际嫌疑人设定
	# 索引 0 是侦探，索引 1+ 是嫌疑人，killer_index 指定真凶
	# Below is sample data; AI should replace with actual suspect settings
	# Index 0 is detective, index 1+ are suspects, killer_index specifies the killer

	var characters_data: Array = [
		{
			"name": "侦探 / Detective",
			"color": Color(0.6, 0.7, 0.9),
			"position": Vector3(0, 0, 3),
			"role": "detective",
			"motive": "",
			"alibi": "",
			"model_path": ""
		},
		{
			"name": "管家 / Butler",
			"color": Color(0.8, 0.7, 0.5),
			"position": Vector3(-2, 0, 0),
			"role": "suspect",
			"motive": "被死者威胁要解雇 / Threatened with dismissal by victim",
			"alibi": "声称在厨房 / Claims to be in kitchen",
			"is_killer": true,
			"model_path": ""
		},
		{
			"name": "妻子 / Wife",
			"color": Color(0.9, 0.6, 0.7),
			"position": Vector3(2, 0, 0),
			"role": "suspect",
			"motive": "继承遗产 / Inherit estate",
			"alibi": "声称在卧室 / Claims to be in bedroom",
			"is_killer": false,
			"model_path": ""
		},
		{
			"name": "合伙人 / Partner",
			"color": Color(0.5, 0.8, 0.6),
			"position": Vector3(0, 0, -2),
			"role": "suspect",
			"motive": "股权纠纷 / Share dispute",
			"alibi": "声称在公司 / Claims to be at office",
			"is_killer": false,
			"model_path": ""
		},
	]

	# 遍历创建角色 / Iterate and create characters
	for i in range(characters_data.size()):
		var data: Dictionary = characters_data[i]
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		# 记录真凶索引 / Record killer index
		if data.get("is_killer", false):
			killer_index = i
		print("[main] 角色生成 / Character spawned: ", data.get("name", ""))
# END BLOCK: suspects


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
	char_node.set_meta("role", data.get("role", "suspect"))
	char_node.set_meta("motive", data.get("motive", ""))
	char_node.set_meta("alibi", data.get("alibi", ""))
	char_node.set_meta("is_killer", data.get("is_killer", false))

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
# _spawn_evidence() — 生成证据 / Spawn evidence
# ============================================================================
# BLOCK: evidence
func _spawn_evidence() -> void:
	# AI_FILL: evidence
	# 以下为示例证据数据，AI 应替换为实际证据
	# 证据含 id/name/description/position/points_to（指向哪个嫌疑人）
	# Below is sample data; AI should replace with actual evidence
	# Evidence has id/name/description/position/points_to

	var evidence_data: Array = [
		{
			"id": "ev_1",
			"name": "凶器匕首 / Murder Dagger",
			"description": "带有指纹的匕首，指纹属于管家。/ Dagger with fingerprints belonging to the butler.",
			"position": Vector3(-1.5, 0.5, 1),
			"points_to": 1
		},
		{
			"id": "ev_2",
			"name": "沾泥的鞋印 / Muddy Footprint",
			"description": "鞋印与管家的鞋码吻合。/ Footprint matches the butler's shoe size.",
			"position": Vector3(1.5, 0.5, 1),
			"points_to": 1
		},
		{
			"id": "ev_3",
			"name": "撕碎的信件 / Torn Letter",
			"description": "信中提到解雇威胁，动机指向管家。/ Letter mentions dismissal threat, motive points to butler.",
			"position": Vector3(0, 0.5, -1.5),
			"points_to": 1
		},
		{
			"id": "ev_4",
			"name": "伪造的不在场证明 / Fake Alibi",
			"description": "厨房监控显示管家不在厨房。/ Kitchen footage shows butler was not in kitchen.",
			"position": Vector3(2.5, 0.5, -0.5),
			"points_to": 1
		},
	]

	# 遍历创建证据 / Iterate and create evidence
	for data in evidence_data:
		var ev_node: Node3D = _create_evidence(data)
		evidence_node.add_child(ev_node)
		evidence_list.append(ev_node)
		print("[main] 证据生成 / Evidence spawned: ", data.get("name", ""))
# END BLOCK: evidence


# ============================================================================
# _create_evidence(data) — 创建单个证据节点 / Create a single evidence node
# ============================================================================
func _create_evidence(data: Dictionary) -> Node3D:
	var ev_node := Node3D.new()
	ev_node.name = data.get("name", "Evidence")
	ev_node.position = data.get("position", Vector3.ZERO)

	# 证据用发光蓝色球体表示（程序化几何体）/ Evidence shown as glowing blue sphere (procedural)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	mesh.mesh = sphere
	mesh.position = Vector3(0, 0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.7, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.6, 1.0)
	mat.emission_energy_multiplier = 1.2
	mesh.material_override = mat
	ev_node.add_child(mesh)

	# 证据上方名称标签 / Evidence name label above
	var label := Label3D.new()
	label.text = data.get("name", "Evidence")
	label.position = Vector3(0, 1.0, 0)
	label.font_size = 24
	label.outline_size = 6
	label.billboard = 1
	label.modulate = Color(0.6, 0.8, 1.0)
	ev_node.add_child(label)

	# 存储元数据 / Store metadata
	ev_node.set_meta("id", data.get("id", ""))
	ev_node.set_meta("name", data.get("name", "Evidence"))
	ev_node.set_meta("description", data.get("description", ""))
	ev_node.set_meta("points_to", data.get("points_to", -1))
	ev_node.set_meta("collected", false)

	return ev_node


# ============================================================================
# _setup_crime_scene() — 设置案发现场 / Setup crime scene
# ============================================================================
# BLOCK: crime_scene
func _setup_crime_scene() -> void:
	# AI_FILL: crime_scene
	# AI 填入案发现场描述并设置环境
	# AI fills crime scene description and sets environment

	crime_scene_desc = "富豪的书房，深夜11点。地上有打斗痕迹，书桌上的茶杯还是温的。/ Rich man's study, 11 PM. Signs of struggle, teacup on desk still warm."

	# 示例：案发现场冷调灯光 / Example: cold tone lighting for crime scene
	light.light_energy = 0.7
	light.light_color = Color(0.6, 0.65, 0.85)
# END BLOCK: crime_scene


# ============================================================================
# _setup_atmosphere() — 设置氛围粒子（灰尘）/ Setup atmosphere particles (dust)
# ============================================================================
func _setup_atmosphere() -> void:
	# 创建悬浮灰尘粒子（程序化）/ Create floating dust particles (procedural)
	var particles := GPUParticles3D.new()
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0.05, 0)
	mat.spread = 20.0
	mat.gravity = Vector3(0, -0.03, 0)
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.15
	mat.scale_min = 0.01
	mat.scale_max = 0.03
	mat.color = Color(0.7, 0.72, 0.8, 0.25)
	particles.process_material = mat
	particles.amount = 60
	particles.lifetime = 5.0
	particles.position = Vector3(0, 2, 0)
	# 粒子用小方块网格（程序化）/ Particles use small box mesh (procedural)
	var box := BoxMesh.new()
	box.size = Vector3(0.04, 0.04, 0.04)
	particles.draw_pass_1 = box
	atmosphere_node.add_child(particles)


# ============================================================================
# _setup_truth() — 设置真相推理 / Setup truth deduction
# ============================================================================
# BLOCK: truth
func _setup_truth() -> void:
	# AI_FILL: truth
	# AI 填入真相推理（侦探的推理过程与结论）
	# AI fills truth deduction (detective's reasoning & conclusion)

	truth_text = "匕首上的指纹、吻合的鞋印、伪造的不在场证明——一切证据都指向管家。他因被解雇的威胁而起杀心。/ Fingerprints on the dagger, matching footprints, fake alibi—all evidence points to the butler. He killed out of fear of dismissal."
# END BLOCK: truth


# ============================================================================
# _setup_branches() — 设置分支数据（指控选择）/ Setup branch data (accusation choices)
# ============================================================================
# BLOCK: branches
func _setup_branches() -> void:
	# AI_FILL: branches
	# 玩家收集证据后选择指控谁 / Player chooses who to accuse after collecting evidence
	# 正确指控才进入真凶揭示 / Correct accusation unlocks killer reveal

	branches_data = [
		{
			"id": "accuse_choice",
			"prompt": "你指控谁？/ Who do you accuse?",
			"options": [
				{"text": "指控管家 / Accuse the Butler", "next": "ending_correct"},
				{"text": "指控妻子 / Accuse the Wife", "next": "ending_wrong"},
				{"text": "指控合伙人 / Accuse the Partner", "next": "ending_wrong"},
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
	# 剧本含 evidence_focus（证据特写）和 suspect_review（嫌疑人审视）和 deduction_reveal（推理揭示）特殊场景
	# Below is sample script; AI should replace with actual content
	# Script has evidence_focus, suspect_review, deduction_reveal special scene types

	script_data = [
		{
			"scene": "现场全景 / Scene Panorama",
			"camera": {"position": Vector3(0, 3, 7), "look_at": Vector3.ZERO, "fov": 50},
			"narration": "深夜的书房，一场谋杀刚刚发生。/ A murder just occurred in the study at night.",
			"dialogue": [
				{"speaker": 0, "text": "让我看看现场... / Let me examine the scene..."},
			],
			"actions": []
		},
		{
			"scene": "证据特写1 / Evidence Close-up 1",
			"camera": {"position": Vector3(-1.5, 1, 1.5), "look_at": Vector3(-1.5, 0.5, 1), "fov": 25},
			"narration": "一把匕首...上面有指纹。/ A dagger... with fingerprints.",
			"dialogue": [],
			"actions": [],
			"evidence_focus": 0
		},
		{
			"scene": "证据特写2 / Evidence Close-up 2",
			"camera": {"position": Vector3(1.5, 1, 1.5), "look_at": Vector3(1.5, 0.5, 1), "fov": 25},
			"narration": "地上的鞋印...尺码不对。/ Footprints on the floor... wrong size.",
			"dialogue": [],
			"actions": [],
			"evidence_focus": 1
		},
		{
			"scene": "审视管家 / Review Butler",
			"camera": {"position": Vector3(-2, 1.8, 2), "look_at": Vector3(-2, 1, 0), "fov": 35},
			"narration": "管家...声称在厨房。/ The butler... claims to be in the kitchen.",
			"dialogue": [
				{"speaker": 1, "text": "我当时在厨房准备茶点。/ I was preparing tea in the kitchen."},
				{"speaker": 0, "text": "是吗... / Is that so..."},
			],
			"actions": [],
			"suspect_review": 1
		},
		{
			"scene": "审视妻子 / Review Wife",
			"camera": {"position": Vector3(2, 1.8, 2), "look_at": Vector3(2, 1, 0), "fov": 35},
			"narration": "妻子...声称在卧室。/ The wife... claims to be in the bedroom.",
			"dialogue": [
				{"speaker": 2, "text": "我在卧室睡觉，什么都不知道。/ I was sleeping in the bedroom, I know nothing."},
			],
			"actions": [],
			"suspect_review": 2
		},
		{
			"scene": "推理揭示 / Deduction Reveal",
			"camera": {"position": Vector3(0, 2.5, 5), "look_at": Vector3.ZERO, "fov": 45},
			"narration": "所有的证据都指向同一个人... / All evidence points to the same person...",
			"dialogue": [
				{"speaker": 0, "text": "凶手就是你——管家！/ The killer is you—the butler!"},
			],
			"actions": [],
			"deduction_reveal": true,
			"branch": "accuse_choice"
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
# _collect_evidence(ev_node) — 收集证据 / Collect evidence
# ============================================================================
func _collect_evidence(ev_node: Node3D) -> void:
	if ev_node.get_meta("collected", false):
		return
	ev_node.set_meta("collected", true)
	collected_evidence += 1
	_update_evidence_counter()
	print("[main] 收集证据 / Collected evidence: ", ev_node.get_meta("name", ""))
	# 证据收集后缩小并淡出 / Shrink and fade evidence after collection
	var tween := create_tween()
	tween.tween_property(ev_node, "scale", Vector3.ZERO, 0.3)


# ============================================================================
# _update_evidence_counter() — 更新证据计数器 / Update evidence counter
# ============================================================================
func _update_evidence_counter() -> void:
	var total: int = evidence_list.size()
	evidence_counter.text = "证据 %d/%d / Evidence %d/%d" % [collected_evidence, total, collected_evidence, total]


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
