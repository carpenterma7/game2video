# ============================================================================
# main.gd — 亲情温暖主脚本（双输出根脚本）
# main.gd — Family Warmth Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/family_warmth
# 特点 / Features: 家庭成员 + 回忆场景 + 情感反转 + 关键台词
#   Family members + memory scenes + emotional twist + key emotion lines
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode()
#   视频模式 → 委托 cinematic.gd 回忆场景流转+反转+情感台词
#   Video mode → delegates to cinematic.gd for memories + twist + emotion lines
#   游戏模式 → 委托 gameplay.gd 点击推进
#   Game mode → delegates to gameplay.gd for click-to-advance
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var characters_node: Node = $Characters
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var dialogue_box: RichTextLabel = $UI/DialogueBox
@onready var speaker_label: Label = $UI/SpeakerLabel
@onready var narration_label: Label = $UI/NarrationLabel
@onready var era_label: Label = $UI/EraLabel
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 75.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []       # 家庭成员节点列表 / Family member nodes
var memory_scenes_data: Array = []     # 回忆场景数据 / Memory scene data
var twist_data: Dictionary = {}        # 情感反转数据 / Emotional twist data
var emotion_lines_data: Array = []     # 关键情感台词 / Key emotion lines
var is_video_mode: bool = false        # 是否视频模式 / Is video mode


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	is_video_mode = Engine.is_in_movie_maker_mode()

	# 生成家庭成员 / Spawn family members
	_spawn_family_members()

	# 设置回忆场景 / Setup memory scenes
	_setup_memory_scenes()

	# 设置情感反转 / Setup emotional twist
	_setup_twist()

	# 设置关键情感台词 / Setup emotion lines
	_setup_emotion_lines()

	if is_video_mode:
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _spawn_family_members() — 生成家庭成员 / Spawn family members
# ============================================================================
# BLOCK: family_members
func _spawn_family_members() -> void:
	# AI_FILL: family_members
	# 以下为示例家庭成员数据，AI 应替换为实际设定
	# Below is sample data; AI should replace with actual family member settings
	# 亲情温暖模板通常为 2-4 个家庭成员 / Family warmth template typically has 2-4 members

	var family_data: Array = [
		{
			"name": "妈妈 / Mother",
			"color": Color(1.0, 0.7, 0.5),         # 温暖橙 / Warm orange
			"position": Vector3(-1.5, 0, 0),
			"model_path": ""
		},
		{
			"name": "我 / Me",
			"color": Color(0.5, 0.7, 1.0),          # 沉静蓝 / Calm blue
			"position": Vector3(1.5, 0, 0),
			"model_path": ""
		},
	]

	for data in family_data:
		var char_node: Node3D = _create_character(data)
		characters_node.add_child(char_node)
		characters_list.append(char_node)
		print("[main] 家庭成员生成 / Family member spawned: ", data.get("name", ""))
# END BLOCK: family_members


# ============================================================================
# _create_character(data) — 创建角色节点 / Create character node
# ============================================================================
func _create_character(data: Dictionary) -> Node3D:
	var char_node := Node3D.new()
	char_node.name = data.get("name", "Character")
	char_node.position = data.get("position", Vector3.ZERO)

	var model_path: String = data.get("model_path", "")
	if not model_path.is_empty():
		var packed := load(model_path) as PackedScene
		if packed:
			var instance := packed.instantiate()
			char_node.add_child(instance)
		else:
			push_warning("[main] 角色模型加载失败 / Model load failed: " + model_path)
			_create_placeholder_mesh(char_node, data.get("color", Color.WHITE))
	else:
		_create_placeholder_mesh(char_node, data.get("color", Color.WHITE))

	# 角色头顶名称标签 / Name label above character
	var label := Label3D.new()
	label.text = data.get("name", "Character")
	label.position = Vector3(0, 2.2, 0)
	label.font_size = 30
	label.outline_size = 7
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	char_node.add_child(label)

	char_node.set_meta("name", data.get("name", "Character"))
	char_node.set_meta("color", data.get("color", Color.WHITE))

	return char_node


# ============================================================================
# _create_placeholder_mesh(parent, color) — 创建占位胶囊体
# ============================================================================
func _create_placeholder_mesh(parent: Node3D, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	mesh.mesh = capsule
	mesh.position = Vector3(0, 0.85, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.5
	mesh.material_override = mat
	parent.add_child(mesh)


# ============================================================================
# _setup_memory_scenes() — 设置回忆场景 / Setup memory scenes
# ============================================================================
# BLOCK: memory_scenes
func _setup_memory_scenes() -> void:
	# AI_FILL: memory_scenes
	# 以下为示例回忆场景，AI 应替换为实际场景
	# Below is sample data; AI should replace with actual memory scenes
	# 每个场景定义年代、灯光、旁白、对话 / Each scene defines era, lighting, narration, dialogue
	# sepia_intensity 控制怀旧程度（0=全彩, 1=完全怀旧）/ sepia_intensity controls nostalgia level

	memory_scenes_data = [
		{
			"name": "童年记忆 / Childhood Memory",
			"era": "1998",
			"camera": {"position": Vector3(2, 2, 4), "look_at": Vector3.ZERO},
			"sepia_intensity": 0.6,                # 强怀旧 / Strong nostalgia
			"light_energy": 0.8,
			"light_color": Color(1.0, 0.85, 0.6),   # 暖黄光 / Warm yellow
			"bg_color": Color(0.1, 0.07, 0.03),
			"saturation": 0.3,                      # 低饱和度 / Low saturation
			"narration": "那年夏天，妈妈总在厨房忙碌。/ That summer, Mom was always busy in the kitchen.",
			"dialogue": [
				{"speaker": 1, "text": "妈妈，我饿了。/ Mom, I'm hungry."},
				{"speaker": 0, "text": "马上就好，乖乖等着。/ Almost ready, be patient."},
			],
			"actions": []
		},
		{
			"name": "少年时光 / Teenage Years",
			"era": "2005",
			"camera": {"position": Vector3(-2, 2, 4), "look_at": Vector3.ZERO},
			"sepia_intensity": 0.4,
			"light_energy": 1.0,
			"light_color": Color(1.0, 0.9, 0.7),
			"bg_color": Color(0.08, 0.06, 0.03),
			"saturation": 0.5,
			"narration": "后来我长大了，开始嫌她唠叨。/ Later I grew up and found her nagging.",
			"dialogue": [
				{"speaker": 1, "text": "妈，你别管我了。/ Mom, stop worrying about me."},
				{"speaker": 0, "text": "我只是……担心你。/ I just... worry about you."},
			],
			"actions": [
				{"character": 1, "action": "turn", "angle": 1.5},
			]
		},
		{
			"name": "离家求学 / Leaving Home",
			"era": "2012",
			"camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
			"sepia_intensity": 0.2,
			"light_energy": 0.9,
			"light_color": Color(0.9, 0.85, 0.8),
			"bg_color": Color(0.06, 0.05, 0.04),
			"saturation": 0.7,
			"narration": "离开家的那天，她塞给我一封信。/ The day I left home, she slipped me a letter.",
			"dialogue": [
				{"speaker": 0, "text": "到了记得打电话。/ Remember to call when you arrive."},
				{"speaker": 1, "text": "知道了，妈。/ I know, Mom."},
			],
			"actions": []
		},
	]
# END BLOCK: memory_scenes


# ============================================================================
# _setup_twist() — 设置情感反转 / Setup emotional twist
# ============================================================================
# BLOCK: twist
func _setup_twist() -> void:
	# AI_FILL: twist
	# 情感反转：在回忆场景之后，揭示一个感人的真相
	# Emotional twist: after memory scenes, reveal a touching truth
	# light_change 控制灯光变化方式 / light_change controls lighting transition

	twist_data = {
		"scene_name": "真相 / The Truth",
		"trigger_after_scene": 2,              # 在第2个回忆场景后触发 / Trigger after scene 2
		"camera": {"position": Vector3(0, 2, 3), "look_at": Vector3.ZERO},
		"light_change": "full_color",          # 从怀旧色变为全彩 / From sepia to full color
		"light_energy": 1.2,
		"light_color": Color(1.0, 1.0, 1.0),   # 全彩白光 / Full color white
		"bg_color": Color(0.05, 0.05, 0.08),
		"saturation": 1.0,                     # 恢复全饱和度 / Restore full saturation
		"narration": "多年后我打开那封信，泪流满面。/ Years later I opened that letter, tears streaming down.",
		"reveal_text": "信上写着：孩子，妈妈把一切都留给了你。/ The letter read: Child, I've left everything for you.",
		"visual_effect": "letter_appear",      # 信件出现效果 / Letter appear effect
		"pause_before_reveal": 2.0             # 揭示前暂停(秒) / Pause before reveal (sec)
	}
# END BLOCK: twist


# ============================================================================
# _setup_emotion_lines() — 设置关键情感台词 / Setup key emotion lines
# ============================================================================
# BLOCK: emotion_lines
func _setup_emotion_lines() -> void:
	# AI_FILL: emotion_lines
	# 关键情感台词：在反转之后播放，传递核心情感
	# Key emotion lines: played after twist, conveying core emotion

	emotion_lines_data = [
		{"speaker": 1, "text": "妈，对不起，我以前不懂事。/ Mom, I'm sorry, I was foolish before.", "emotion": "regret"},
		{"speaker": 1, "text": "我现在才明白，你做的一切都是为了我。/ Now I understand, everything you did was for me.", "emotion": "realization"},
		{"speaker": 0, "text": "傻孩子，妈妈从来不怪你。/ Silly child, Mom never blamed you.", "emotion": "forgiveness"},
		{"speaker": 1, "text": "妈，我回来了。/ Mom, I'm home.", "emotion": "love"},
	]
# END BLOCK: emotion_lines


# ============================================================================
# _apply_memory_lighting(scene) — 应用回忆场景灯光（怀旧色调）
# _apply_memory_lighting(scene) — Apply memory scene lighting (sepia tone)
# ============================================================================
func _apply_memory_lighting(scene: Dictionary) -> void:
	light.light_energy = scene.get("light_energy", 0.8)
	light.light_color = scene.get("light_color", Color(1.0, 0.85, 0.6))
	if world_env and world_env.environment:
		world_env.environment.background_color = scene.get("bg_color", Color.BLACK)
		world_env.environment.ambient_light_energy = 0.4
		# 调整饱和度模拟怀旧效果 / Adjust saturation for sepia effect
		world_env.environment.adjustment_saturation = scene.get("saturation", 0.4)
		# 色彩校正偏暖 / Warm color correction
		world_env.environment.adjustment_color_correction = Color(1.0, 0.9, 0.7, 1)


# ============================================================================
# _apply_twist_lighting() — 应用反转场景灯光（全彩）
# _apply_twist_lighting() — Apply twist scene lighting (full color)
# ============================================================================
func _apply_twist_lighting() -> void:
	var light_change: String = twist_data.get("light_change", "full_color")
	light.light_energy = twist_data.get("light_energy", 1.2)
	light.light_color = twist_data.get("light_color", Color.WHITE)
	if world_env and world_env.environment:
		world_env.environment.background_color = twist_data.get("bg_color", Color(0.05, 0.05, 0.08))
		world_env.environment.ambient_light_energy = 0.6
		# 恢复全饱和度 / Restore full saturation
		world_env.environment.adjustment_saturation = twist_data.get("saturation", 1.0)
		# 中性色彩校正 / Neutral color correction
		world_env.environment.adjustment_color_correction = Color(1.0, 1.0, 1.0, 1)
	print("[main] 应用反转灯光 / Applied twist lighting: ", light_change)


# ============================================================================
# _get_character_name(index) — 获取角色名称 / Get character name by index
# ============================================================================
func _get_character_name(index: int) -> String:
	if index >= 0 and index < characters_list.size():
		return characters_list[index].get_meta("name", "Unknown")
	return "Unknown"


# ============================================================================
# _show_dialogue(speaker_index, text) — 显示对话 / Show dialogue
# ============================================================================
func _show_dialogue(speaker_index: int, text: String) -> void:
	speaker_label.text = _get_character_name(speaker_index)
	dialogue_box.text = text
	dialogue_box.visible_characters = -1


# ============================================================================
# _show_narration(text) — 显示旁白 / Show narration
# ============================================================================
func _show_narration(text: String) -> void:
	narration_label.text = text
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 1.0, 0.8)


# ============================================================================
# _hide_narration() — 隐藏旁白 / Hide narration
# ============================================================================
func _hide_narration() -> void:
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 0.0, 0.8)
	await tween.finished
	narration_label.text = ""


# ============================================================================
# _show_era(era_str) — 显示年代标签 / Show era label
# ============================================================================
func _show_era(era_str: String) -> void:
	era_label.text = era_str


# ============================================================================
# _clear_dialogue() — 清除对话 / Clear dialogue
# ============================================================================
func _clear_dialogue() -> void:
	dialogue_box.text = ""
	speaker_label.text = ""


# ============================================================================
# _spawn_reveal_object() — 生成反转揭示物（信件）
# _spawn_reveal_object() — Spawn twist reveal object (letter)
# ============================================================================
func _spawn_reveal_object() -> Node3D:
	# 用平面+文字模拟信件 / Simulate letter with plane + text
	var letter := Node3D.new()
	letter.name = "RevealLetter"

	# 信件平面 / Letter plane
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 0.7)
	mesh.mesh = plane
	mesh.position = Vector3(0, 1.2, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.92, 0.8)  # 信纸色 / Paper color
	mat.roughness = 0.8
	mesh.material_override = mat
	letter.add_child(mesh)

	# 信件文字 / Letter text
	var text_label := Label3D.new()
	text_label.text = twist_data.get("reveal_text", "")
	text_label.position = Vector3(0, 1.2, 0.01)
	text_label.font_size = 20
	text_label.outline_size = 4
	text_label.width = 800
	text_label.modulate = Color(0.2, 0.15, 0.1)
	letter.add_child(text_label)

	# 淡入动画 / Fade in animation
	letter.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(letter, "modulate:a", 1.0, 1.5)

	return letter


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
