# ============================================================================
# main.gd — 治愈系日常主脚本（双输出根脚本）
# main.gd — Healing Daily Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: story/healing_daily
# 特点 / Features: 单人主角 + 治愈旁白 + 情绪视觉元素
#   Single protagonist + healing narration + mood visual elements
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode()
#   视频模式 → 委托 cinematic.gd 场景流转+旁白+情绪元素
#   Video mode → delegates to cinematic.gd for scenes + narration + mood items
#   游戏模式 → 委托 gameplay.gd 点击推进
#   Game mode → delegates to gameplay.gd for click-to-advance
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
@onready var camera: Camera3D = $Camera3D
@onready var light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var characters_node: Node = $Characters
@onready var mood_items_node: Node = $MoodItems
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var narration_label: Label = $UI/NarrationLabel
@onready var time_label: Label = $UI/TimeLabel
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 45.0  # 默认时长(秒) / Default duration (sec)

# === 数据状态 / Data State ===
var character_node: Node3D = null      # 单个角色节点 / Single character node
var daily_scenes_data: Array = []       # 日常场景数据 / Daily scene data
var narration_data: Array = []          # 旁白数据 / Narration data
var mood_items_data: Array = []         # 情绪物品数据 / Mood items data
var is_video_mode: bool = false         # 是否视频模式 / Is video mode


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	is_video_mode = Engine.is_in_movie_maker_mode()

	# 生成主角 / Spawn protagonist
	_spawn_character()

	# 设置日常场景 / Setup daily scenes
	_setup_daily_scenes()

	# 设置旁白 / Setup narration
	_setup_narration()

	# 设置情绪物品 / Setup mood items
	_setup_mood_items()

	if is_video_mode:
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _spawn_character() — 生成单个主角 / Spawn single protagonist
# ============================================================================
# BLOCK: character
func _spawn_character() -> void:
	# AI_FILL: character
	# 以下为示例角色数据，AI 应替换为实际主角设定
	# Below is sample data; AI should replace with actual protagonist settings
	# 治愈系日常为单人主角 / Healing daily has a single protagonist

	var character_data: Dictionary = {
		"name": "小暖 / Xiao Nuan",
		"color": Color(0.9, 0.8, 0.7),         # 暖色调 / Warm tone
		"position": Vector3(0, 0, 0),
		"model_path": ""
	}

	character_node = _create_character(character_data)
	characters_node.add_child(character_node)
	print("[main] 主角生成 / Protagonist spawned: ", character_data.get("name", ""))
# END BLOCK: character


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
	label.font_size = 28
	label.outline_size = 6
	label.billboard = 1
	label.modulate = data.get("color", Color.WHITE)
	label.modulate.a = 0.7  # 半透明，不抢眼 / Semi-transparent, unobtrusive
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
	capsule.radius = 0.35
	capsule.height = 1.6
	mesh.mesh = capsule
	mesh.position = Vector3(0, 0.8, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6  # 柔和哑光 / Soft matte
	mesh.material_override = mat
	parent.add_child(mesh)


# ============================================================================
# _setup_daily_scenes() — 设置日常场景 / Setup daily scenes
# ============================================================================
# BLOCK: daily_scene
func _setup_daily_scenes() -> void:
	# AI_FILL: daily_scene
	# 以下为示例日常场景，AI 应替换为实际场景
	# Below is sample data; AI should replace with actual daily scenes
	# 每个场景定义时间、活动、灯光、机位 / Each scene defines time, activity, lighting, camera

	daily_scenes_data = [
		{
			"name": "清晨 / Morning",
			"time": "07:00",
			"activity": "泡一杯咖啡 / Making coffee",
			"camera": {"position": Vector3(2, 1.8, 3), "look_at": Vector3(0, 1, 0)},
			"light_energy": 0.6,
			"light_color": Color(1.0, 0.8, 0.5),    # 晨光 / Morning light
			"bg_color": Color(0.1, 0.08, 0.05),
			"character_position": Vector3(0, 0, 0),
			"ambient_energy": 0.4
		},
		{
			"name": "午后 / Afternoon",
			"time": "14:00",
			"activity": "窗边阅读 / Reading by the window",
			"camera": {"position": Vector3(-2, 2, 3), "look_at": Vector3(0, 1, 0)},
			"light_energy": 1.0,
			"light_color": Color(1.0, 0.95, 0.8),   # 午后阳光 / Afternoon sun
			"bg_color": Color(0.08, 0.07, 0.05),
			"character_position": Vector3(0.5, 0, 0),
			"ambient_energy": 0.6
		},
		{
			"name": "黄昏 / Dusk",
			"time": "18:00",
			"activity": "散步回家 / Walking home",
			"camera": {"position": Vector3(3, 2, 4), "look_at": Vector3(0, 1, 0)},
			"light_energy": 0.7,
			"light_color": Color(1.0, 0.6, 0.3),    # 黄昏暖光 / Dusk warm light
			"bg_color": Color(0.12, 0.07, 0.04),
			"character_position": Vector3(0, 0, -1),
			"ambient_energy": 0.5
		},
	]
# END BLOCK: daily_scene


# ============================================================================
# _setup_narration() — 设置治愈旁白 / Setup healing narration
# ============================================================================
# BLOCK: narration
func _setup_narration() -> void:
	# AI_FILL: narration
	# 治愈系旁白：温柔、诗意、引人共鸣
	# Healing narration: gentle, poetic, resonant
	# 每个 scene 对应一句旁白 / One narration line per scene

	narration_data = [
		"每一个清晨，都是生活写给我们的情书。/ Every morning is a love letter from life.",
		"阳光落在书页上，时光也变得温柔。/ Sunlight falls on the pages, and time grows gentle.",
		"回家的路上，晚风轻拂，心也归于平静。/ On the way home, the evening breeze soothes the heart.",
	]
# END BLOCK: narration


# ============================================================================
# _setup_mood_items() — 设置情绪视觉元素 / Setup mood visual elements
# ============================================================================
# BLOCK: mood_items
func _setup_mood_items() -> void:
	# AI_FILL: mood_items
	# 情绪视觉元素：粒子/光晕等，增强场景氛围
	# Mood visual elements: particles/glow etc., enhancing scene atmosphere
	# scene_index 指定在哪个场景显示 / scene_index specifies which scene to show in

	mood_items_data = [
		{
			"name": "morning_dust",
			"type": "particles",               # GPUParticles3D
			"color": Color(1.0, 0.9, 0.6, 0.3),
			"position": Vector3(0, 2.5, 0),
			"amount": 30,                       # 粒子数量 / Particle count
			"scene_index": 0
		},
		{
			"name": "reading_glow",
			"type": "glow",                     # 发光球体 / Glowing sphere
			"color": Color(1.0, 0.95, 0.7, 0.4),
			"position": Vector3(0.5, 1.5, 0),
			"scale": 0.3,
			"scene_index": 1
		},
		{
			"name": "evening_leaves",
			"type": "particles",
			"color": Color(1.0, 0.7, 0.4, 0.25),
			"position": Vector3(0, 2, 1),
			"amount": 20,
			"scene_index": 2
		},
	]
# END BLOCK: mood_items


# ============================================================================
# _apply_scene_lighting(scene) — 应用场景灯光 / Apply scene lighting
# ============================================================================
func _apply_scene_lighting(scene: Dictionary) -> void:
	light.light_energy = scene.get("light_energy", 0.8)
	light.light_color = scene.get("light_color", Color.WHITE)
	if world_env and world_env.environment:
		world_env.environment.background_color = scene.get("bg_color", Color.BLACK)
		world_env.environment.ambient_light_energy = scene.get("ambient_energy", 0.4)


# ============================================================================
# _spawn_mood_item(item_data) — 生成情绪视觉元素 / Spawn mood visual element
# ============================================================================
func _spawn_mood_item(item_data: Dictionary) -> Node3D:
	var item_type: String = item_data.get("type", "particles")
	var color: Color = item_data.get("color", Color.WHITE)
	var pos: Vector3 = item_data.get("position", Vector3.ZERO)

	match item_type:
		"particles":
			# 粒子系统 / Particle system
			var particles := GPUParticles3D.new()
			particles.position = pos
			particles.amount = item_data.get("amount", 30)
			# 简单粒子材质 / Simple particle material
			var mat := ParticleProcessMaterial.new()
			mat.color = color
			mat.direction = Vector3(0, 0.3, 0)
			mat.spread = 30.0
			mat.gravity = Vector3(0, -0.1, 0)
			mat.initial_velocity_min = 0.2
			mat.initial_velocity_max = 0.5
			mat.scale_min = 0.05
			mat.scale_max = 0.1
			particles.process_material = mat
			# 粒子用的简单球体网格 / Simple sphere mesh for particles
			var mesh := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.05
			sphere.height = 0.1
			mesh.mesh = sphere
			particles.draw_pass_1 = sphere
			return particles
		"glow":
			# 发光球体 / Glowing sphere
			var mesh := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			var s: float = item_data.get("scale", 0.3)
			sphere.radius = s
			sphere.height = s * 2
			mesh.mesh = sphere
			mesh.position = pos
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 2.0
			mat.roughness = 0.3
			mesh.material_override = mat
			return mesh
		_:
			return Node3D.new()


# ============================================================================
# _clear_mood_items() — 清除所有情绪元素 / Clear all mood items
# ============================================================================
func _clear_mood_items() -> void:
	for child in mood_items_node.get_children():
		child.queue_free()


# ============================================================================
# _show_mood_items_for_scene(scene_index) — 显示指定场景的情绪元素
# _show_mood_items_for_scene(scene_index) — Show mood items for given scene
# ============================================================================
func _show_mood_items_for_scene(scene_index: int) -> void:
	_clear_mood_items()
	for item in mood_items_data:
		if item.get("scene_index", -1) == scene_index:
			var node: Node3D = _spawn_mood_item(item)
			if node:
				node.name = item.get("name", "MoodItem")
				mood_items_node.add_child(node)
				print("[main] 情绪元素生成 / Mood item spawned: ", item.get("name", ""))


# ============================================================================
# _show_narration(text) — 显示旁白 / Show narration
# ============================================================================
func _show_narration(text: String) -> void:
	narration_label.text = text
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 0.95, 1.0)


# ============================================================================
# _hide_narration() — 隐藏旁白 / Hide narration
# ============================================================================
func _hide_narration() -> void:
	var tween := create_tween()
	tween.tween_property(narration_label, "modulate:a", 0.0, 1.0)
	await tween.finished
	narration_label.text = ""


# ============================================================================
# _show_time(time_str) — 显示时间标签 / Show time label
# ============================================================================
func _show_time(time_str: String) -> void:
	time_label.text = time_str


# ============================================================================
# _move_character(pos) — 移动主角到位置 / Move protagonist to position
# ============================================================================
func _move_character(target_pos: Vector3, duration: float = 1.5) -> void:
	if character_node:
		var tween := create_tween()
		tween.tween_property(character_node, "position", target_pos, duration)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
