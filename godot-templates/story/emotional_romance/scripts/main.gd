# ============================================================================
# main.gd — 情感爱情主脚本（双输出根脚本）
# main.gd — Emotional Romance Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/emotional_romance
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 多地点转换+打字机对话+情绪BGM
#   Video mode → delegates to cinematic.gd for location transitions + typewriter + mood BGM
#   游戏模式 → 委托 gameplay.gd 点击推进对话
#   Game mode → delegates to gameplay.gd for click-to-advance dialogue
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
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 60.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var characters_list: Array = []     # 角色节点列表 / Character node list
var script_data: Array = []          # 剧本数据 / Script data
var locations_data: Array = []       # 场景地点数据 / Location data
var bgm_mood_data: Dictionary = {}   # BGM 情绪配置 / BGM mood config
var is_video_mode: bool = false      # 是否视频模式 / Is video mode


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

	# 设置场景地点 / Setup locations
	_setup_locations()

	# 设置背景音乐情绪 / Setup BGM mood
	_setup_bgm_mood()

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
	# 情感爱情模板通常为 2 位主角 / Romance template typically has 2 leads

	var characters_data: Array = [
		{
			"name": "林晨 / Lin Chen",
			"color": Color(0.5, 0.7, 1.0),       # 清新蓝 / Fresh blue
			"position": Vector3(-1.5, 0, 0),
			"model_path": ""
		},
		{
			"name": "苏晚 / Su Wan",
			"color": Color(1.0, 0.6, 0.7),        # 温柔粉 / Gentle pink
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
	mat.roughness = 0.4  # 柔和质感 / Soft finish
	mesh.material_override = mat
	parent.add_child(mesh)


# ============================================================================
# _setup_locations() — 设置场景地点 / Setup scene locations
# ============================================================================
# BLOCK: locations
func _setup_locations() -> void:
	# AI_FILL: locations
	# 以下为示例地点数据，AI 应替换为实际场景地点
	# Below is sample data; AI should replace with actual location settings
	# 每个地点定义灯光、氛围色、雾效等 / Each location defines lighting, mood color, fog, etc.

	locations_data = [
		{
			"name": "cafe",
			"display_name": "咖啡馆 / Cafe",
			"light_energy": 0.7,
			"light_color": Color(1.0, 0.85, 0.6),  # 暖黄光 / Warm yellow
			"bg_color": Color(0.12, 0.08, 0.05),
			"fog_enabled": false,
			"ambient_energy": 0.4
		},
		{
			"name": "park",
			"display_name": "公园 / Park",
			"light_energy": 1.3,
			"light_color": Color(1.0, 0.98, 0.9),  # 自然日光 / Natural daylight
			"bg_color": Color(0.1, 0.15, 0.1),
			"fog_enabled": false,
			"ambient_energy": 0.6
		},
		{
			"name": "sunset_bridge",
			"display_name": "日落桥头 / Sunset Bridge",
			"light_energy": 1.0,
			"light_color": Color(1.0, 0.5, 0.2),   # 橙红夕阳 / Orange sunset
			"bg_color": Color(0.15, 0.08, 0.05),
			"fog_enabled": true,
			"ambient_energy": 0.5
		},
		{
			"name": "starry_night",
			"display_name": "星空之下 / Starry Night",
			"light_energy": 0.3,
			"light_color": Color(0.5, 0.6, 1.0),   # 冷蓝月光 / Cool blue moonlight
			"bg_color": Color(0.02, 0.02, 0.06),
			"fog_enabled": false,
			"ambient_energy": 0.2
		},
	]
# END BLOCK: locations


# ============================================================================
# _setup_bgm_mood() — 设置背景音乐情绪 / Setup BGM mood
# ============================================================================
# BLOCK: bgm_mood
func _setup_bgm_mood() -> void:
	# AI_FILL: bgm_mood
	# AI 配置背景音乐的情绪、音量、淡入时长等
	# AI configures BGM mood, volume, fade-in duration, etc.
	# 若无音频文件，bgm_player 将不播放，但不影响视频生成
	# If no audio file, bgm_player won't play, but video generation still works

	bgm_mood_data = {
		"mood": "warm_romantic",       # 情绪类型 / Mood type
		"volume_db": -6.0,             # 音量(dB) / Volume in dB
		"fade_in": 2.0,                # 淡入时长(秒) / Fade-in duration (sec)
		"tempo": "slow",               # 节奏 / Tempo
		"audio_path": ""               # 音频文件路径（空则不播放）/ Audio path (empty = no playback)
	}

	# 应用 BGM 配置 / Apply BGM configuration
	bgm_player.volume_db = bgm_mood_data.get("volume_db", -6.0)
	# 若有音频文件则加载 / Load audio if path provided
	var audio_path: String = bgm_mood_data.get("audio_path", "")
	if not audio_path.is_empty():
		var stream := load(audio_path)
		if stream:
			bgm_player.stream = stream
			bgm_player.play()
# END BLOCK: bgm_mood


# ============================================================================
# _apply_location(location_name) — 应用场景地点的灯光与氛围
# _apply_location(location_name) — Apply location lighting and atmosphere
# ============================================================================
func _apply_location(location_name: String) -> void:
	for loc in locations_data:
		if loc.get("name", "") == location_name:
			# 调整方向光 / Adjust directional light
			light.light_energy = loc.get("light_energy", 1.0)
			light.light_color = loc.get("light_color", Color.WHITE)
			# 调整环境 / Adjust environment
			if world_env and world_env.environment:
				world_env.environment.background_color = loc.get("bg_color", Color.BLACK)
				world_env.environment.ambient_light_energy = loc.get("ambient_energy", 0.5)
				world_env.environment.fog_enabled = loc.get("fog_enabled", false)
			print("[main] 应用地点 / Applied location: ", loc.get("display_name", location_name))
			return
	print("[main] 地点未找到 / Location not found: ", location_name)


# ============================================================================
# _play_script() — 加载剧本数据 / Load script data
# ============================================================================
# BLOCK: script
func _play_script() -> void:
	# AI_FILL: script
	# 以下为示例剧本，AI 应替换为实际剧本内容
	# Below is sample script; AI should replace with actual content
	# 情感爱情剧本：邂逅 → 相知 → 心动 → 表白 / Encounter → Knowing → Heartbeat → Confession
	# 每个场景可引用 locations_data 中的地点名称
	# Each scene can reference a location name from locations_data

	script_data = [
		{
			"scene": "邂逅 / Encounter",
			"location": "cafe",
			"camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
			"narration": "那是一个秋日的午后，阳光透过窗洒在桌面。/ A quiet autumn afternoon, sunlight streaming through the window.",
			"dialogue": [
				{"speaker": 0, "text": "你好，这里有人坐吗？/ Hi, is anyone sitting here?"},
				{"speaker": 1, "text": "没有，请坐。/ No, please go ahead."},
			],
			"actions": [
				{"character": 0, "action": "walk", "target": Vector3(-0.5, 0, 0), "duration": 1.5},
			]
		},
		{
			"scene": "相知 / Knowing",
			"location": "park",
			"camera": {"position": Vector3(3, 2, 3), "look_at": Vector3.ZERO},
			"narration": "他们开始一起散步，聊着彼此的故事。/ They began walking together, sharing their stories.",
			"dialogue": [
				{"speaker": 0, "text": "你平时喜欢做什么？/ What do you like to do in your free time?"},
				{"speaker": 1, "text": "我喜欢看书，还有看日落。/ I like reading and watching sunsets."},
				{"speaker": 0, "text": "那我们一起去看日落吧。/ Let's watch the sunset together then."},
			],
			"actions": []
		},
		{
			"scene": "心动 / Heartbeat",
			"location": "sunset_bridge",
			"camera": {"position": Vector3(0, 3, 4), "look_at": Vector3.ZERO},
			"narration": "夕阳染红了天际，她的侧脸被金光温柔包裹。/ The sunset painted the sky red, her profile bathed in golden light.",
			"dialogue": [
				{"speaker": 1, "text": "真美啊……/ It's so beautiful..."},
				{"speaker": 0, "text": "是啊，很美。/ Yeah, it really is."},
			],
			"actions": [
				{"character": 0, "action": "turn", "angle": -0.3},
			]
		},
		{
			"scene": "表白 / Confession",
			"location": "starry_night",
			"camera": {"position": Vector3(-2, 2, 4), "look_at": Vector3.ZERO},
			"narration": "星空下，他终于鼓起勇气。/ Under the stars, he finally gathered his courage.",
			"dialogue": [
				{"speaker": 0, "text": "苏晚，从遇见你的那天起，我的世界就亮了。/ Su Wan, since the day I met you, my world has been brighter."},
				{"speaker": 0, "text": "你愿意……和我一起走下去吗？/ Would you... walk this path with me?"},
				{"speaker": 1, "text": "嗯，我愿意。/ Yes, I will."},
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
