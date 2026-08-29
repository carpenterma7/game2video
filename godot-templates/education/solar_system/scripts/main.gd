# ============================================================================
# main.gd — 太阳系科普根脚本 / Solar System root script
# 双输出模式：视频模式自动巡游，游戏模式自由查看并点击行星
# Dual-output: video mode auto-tour, game mode free view with click interaction
# ============================================================================
extends Node3D

# --- 预置节点引用 / Preset node references ---
# @onready 在 _ready() 前自动解析节点路径 / Auto-resolves node paths before _ready()
@onready var camera: Camera3D = $Camera3D
@onready var planets_container: Node = $Planets
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var sun_light: DirectionalLight3D = $SunLight

# --- 运行模式标志 / Run mode flag ---
var _is_video_mode: bool = false

# 生成的行星列表（供测试与游戏模式使用）/ Spawned planet list (for tests & game mode)
var planets: Array[Node] = []


# ============================================================================
# _ready() — 入口：检测模式并分发 / Entry: detect mode and dispatch
# ============================================================================
func _ready() -> void:
	# 检测是否在 Movie Maker 视频录制模式 / Check if in Movie Maker video mode
	_is_video_mode = Engine.is_in_movie_maker_mode()

	# 先生成行星（两种模式都需要）/ Spawn planets first (needed by both modes)
	_spawn_planets()

	# 摄像机看向原点 / Camera looks at origin
	camera.look_at(Vector3.ZERO)

	if _is_video_mode:
		# 视频模式：播放巡游动画 / Video mode: play tour animation
		_run_cinematic()
	else:
		# 游戏模式：启用自由查看与交互 / Game mode: enable free view & interaction
		_enable_gameplay()


# ============================================================================
# 视频模式 / Video Mode
# ============================================================================

func _run_cinematic() -> void:
	# 视频模式：加载巡游编排器并播放 / Video mode: load cinematic orchestrator and play
	# AI_FILL: cinematic_setup — 加载行星数据，播放巡游动画，配合旁白时序
	# AI_FILL: cinematic_setup — load planet data, play tour animation with narration timing

	var cinematic := preload("res://scripts/cinematic.gd").new()
	add_child(cinematic)

	# 播放摄像机巡游 / Play camera tour
	await cinematic.play_tour(camera, animation_player, planets_container)

	# 录制结束自动退出 / Auto-quit after recording finishes
	get_tree().quit()


# ============================================================================
# 游戏模式 / Game Mode
# ============================================================================

func _enable_gameplay() -> void:
	# 游戏模式：启用自由视角，连接点击信号
	# AI_FILL: gameplay_setup — 启用摄像机自由视角，连接行星点击信号
	# AI_FILL: gameplay_setup — enable camera freelook, connect planet click signals

	camera.current = true

	var gameplay := preload("res://scripts/gameplay.gd").new()
	add_child(gameplay)

	# 设置交互处理器 / Setup interaction handler
	gameplay.setup(camera, planets_container)

	# 连接点击信号 / Connect click signal
	gameplay.planet_clicked.connect(_on_planet_clicked)


func _on_planet_clicked(planet: Node) -> void:
	# 点击行星回调：显示信息卡片 / Click planet callback: show info card
	# AI_FILL: interaction_info — 根据行星名称显示对应信息卡片
	# AI_FILL: interaction_info — show info card based on planet name
	pass


# ============================================================================
# 行星生成 / Planet Spawning
# ============================================================================

func _spawn_planets() -> void:
	# 从数据创建行星节点 / Create planet nodes from data
	# AI_FILL: planets — 行星列表，含名称/颜色/大小/轨道半径
	# AI_FILL: planets — planet list with name/color/size/orbit_radius

	# BLOCK: planets — AI 在此填充行星创建代码
	# BLOCK: planets — AI fills planet creation code here
	#
	# 示例 / Example:
	# var planet_data = [
	#     {"name": "Mercury", "color": Color.GRAY, "size": 0.4, "orbit_radius": 3.0},
	#     {"name": "Venus", "color": Color.ORANGE, "size": 0.9, "orbit_radius": 4.5},
	#     ...
	# ]
	# for data in planet_data:
	#     var planet = MeshInstance3D.new()
	#     planet.name = data["name"]
	#     var sphere = SphereMesh.new()
	#     sphere.radius = data["size"]
	#     sphere.height = data["size"] * 2.0
	#     planet.mesh = sphere
	#     var mat = StandardMaterial3D.new()
	#     mat.albedo_color = data["color"]
	#     planet.material_override = mat
	#     planet.position = Vector3(data["orbit_radius"], 0, 0)
	#     planets_container.add_child(planet)
	#     planets.append(planet)
	pass


# ============================================================================
# 旁白数据 / Narration Data
# ============================================================================

# BLOCK: narration — AI 在此填充旁白文本数据
# BLOCK: narration — AI fills narration text data here
#
# AI_FILL: narration — 旁白文本，按场景分段
# AI_FILL: narration — narration text per scene
#
# 示例 / Example:
# var narration_segments = [
#     {"time": 0.0, "text": "欢迎来到太阳系 / Welcome to the Solar System"},
#     {"time": 5.0, "text": "这是水星，最靠近太阳 / This is Mercury, closest to the Sun"},
#     ...
# ]
