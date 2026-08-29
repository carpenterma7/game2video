# ============================================================================
# main.gd — 产品展示主脚本（双输出根脚本）
# main.gd — Product Showcase Main Script (Dual-Output Root)
# ============================================================================
# 模板 / Template: marketing/product_showcase
# 模式切换 / Mode switch: Engine.is_in_movie_maker_mode() 区分视频/游戏模式
#   视频模式 → 委托 cinematic.gd 自动编排
#   Video mode → delegates to cinematic.gd for auto-orchestration
#   游戏模式 → 委托 gameplay.gd 启用交互
#   Game mode → delegates to gameplay.gd for interaction
# ============================================================================

extends Node3D

# === 节点引用 / Node References ===
# 使用 @onready 在 _ready() 前自动获取节点 / Auto-get nodes before _ready()
@onready var camera: Camera3D = $Camera3D
@onready var spotlight: SpotLight3D = $SpotLight3D
@onready var platform: MeshInstance3D = $Platform
@onready var product_root: Node3D = $ProductRoot
@onready var selling_point_label: Label3D = $SellingPointLabel
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var bgm_player: AudioStreamPlayer = $BGM
@onready var cinematic: Node = $Cinematic
@onready var gameplay: Node = $Gameplay

# === 导出变量 / Exported Variables ===
@export var default_duration: float = 30.0  # 默认时长(秒) / Default duration (sec)

# === 内部状态 / Internal State ===
var product_node: Node3D = null       # 加载的产品节点 / Loaded product node
var selling_points: Array = []         # 卖点数据列表 / Selling point data list
var is_video_mode: bool = false        # 是否视频模式 / Is video mode
var _start_time: float = 0.0           # 计时起点 / Timer start


# ============================================================================
# _ready() — 入口：根据运行模式分发 / Entry: dispatch by run mode
# ============================================================================
func _ready() -> void:
	# 编辑器中不执行 / Skip in editor
	if Engine.is_editor_hint():
		return

	# 判断运行模式 / Determine run mode
	is_video_mode = Engine.is_in_movie_maker_mode()

	# 加载产品模型 / Load product model
	_load_product()

	# 设置卖点数据 / Setup selling points data
	_setup_selling_points()

	# 播放背景音乐 / Play background music
	_play_bgm()

	# 记录开始时间 / Record start time
	_start_time = Time.get_ticks_msec() / 1000.0

	if is_video_mode:
		# 视频模式：启动电影编排 / Video mode: start cinematic sequence
		print("[main] 视频模式启动 / Video mode started")
		cinematic.start_sequence(self)
	else:
		# 游戏模式：启用交互 / Game mode: enable interaction
		print("[main] 游戏模式启动 / Game mode started")
		gameplay.enable_interaction(self)


# ============================================================================
# _load_product() — 加载产品3D模型 / Load product 3D model
# ============================================================================
# BLOCK: product_model
func _load_product() -> void:
	# AI_FILL: product_model
	# 以下为示例占位代码，AI 应替换为实际产品加载逻辑
	# Below is placeholder; AI should replace with actual product loading logic

	var product_path: String = ""  # AI 填入 GLB 路径 / AI fills GLB path

	if product_path.is_empty():
		# 无产品路径时生成占位立方体 / Generate placeholder cube when no path
		print("[main] 无产品路径，使用占位模型 / No product path, using placeholder")
		var placeholder := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.5, 1.5, 1.5)
		placeholder.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.7, 0.9, 1)
		mat.metallic = 0.5
		mat.roughness = 0.3
		placeholder.material_override = mat
		product_root.add_child(placeholder)
		product_node = placeholder
	else:
		# 加载 GLB/GLTF 文件 / Load GLB/GLTF file
		var packed := load(product_path) as PackedScene
		if packed:
			var instance := packed.instantiate()
			product_root.add_child(instance)
			product_node = instance
			print("[main] 产品加载成功 / Product loaded: ", product_path)
		else:
			push_warning("[main] 产品加载失败 / Product load failed: " + product_path)
# END BLOCK: product_model


# ============================================================================
# _setup_selling_points() — 设置卖点数据 / Setup selling point data
# ============================================================================
# BLOCK: selling_points
func _setup_selling_points() -> void:
	# AI_FILL: selling_points
	# 以下为示例卖点数据，AI 应替换为实际内容
	# Below is sample data; AI should replace with actual content

	selling_points = [
		{"text": "精美设计 / Elegant Design", "time": 2.0},
		{"text": "坚固耐用 / Durable Build", "time": 8.0},
		{"text": "智能科技 / Smart Technology", "time": 14.0},
		{"text": "超长续航 / Long Battery Life", "time": 20.0},
	]
# END BLOCK: selling_points


# ============================================================================
# _show_selling_points() — 按时间线显示卖点（视频模式用）
# _show_selling_points() — Show selling points on timeline (for video mode)
# ============================================================================
# BLOCK: selling_points
func _show_selling_points() -> void:
	# AI_FILL: selling_points
	# 按时间线依次显示卖点 / Show selling points sequentially on timeline

	for sp in selling_points:
		var text: String = sp.get("text", "")
		var time: float = sp.get("time", 0.0)
		# 计算等待时间（基于已过时间）/ Calculate wait based on elapsed time
		var elapsed := _get_elapsed_time()
		var wait_time := max(0.0, time - elapsed)
		if wait_time > 0.0:
			await get_tree().create_timer(wait_time).timeout
		# 显示卖点 / Display selling point
		_display_selling_point(text)
		# 显示 3 秒后淡出 / Display for 3 seconds then fade out
		await get_tree().create_timer(3.0).timeout
		_hide_selling_point()
# END BLOCK: selling_points


# ============================================================================
# _display_selling_point(text) — 显示单条卖点（淡入）
# _display_selling_point(text) — Display a single selling point (fade in)
# ============================================================================
func _display_selling_point(text: String) -> void:
	selling_point_label.text = text
	# 淡入动画 / Fade in animation
	var tween := create_tween()
	tween.tween_property(selling_point_label, "modulate:a", 1.0, 0.3)


# ============================================================================
# _hide_selling_point() — 隐藏卖点（淡出）
# _hide_selling_point() — Hide selling point (fade out)
# ============================================================================
func _hide_selling_point() -> void:
	var tween := create_tween()
	tween.tween_property(selling_point_label, "modulate:a", 0.0, 0.3)


# ============================================================================
# _play_bgm() — 播放背景音乐 / Play background music
# ============================================================================
# BLOCK: bgm
func _play_bgm() -> void:
	# AI_FILL: bgm
	# AI 填入音乐路径并加载 / AI fills music path and loads

	var bgm_path: String = ""  # AI 填入 BGM 路径 / AI fills BGM path

	if not bgm_path.is_empty():
		var audio := load(bgm_path) as AudioStream
		if audio:
			bgm_player.stream = audio
			bgm_player.play()
			print("[main] BGM 播放 / BGM playing: ", bgm_path)
		else:
			push_warning("[main] BGM 加载失败 / BGM load failed: " + bgm_path)
# END BLOCK: bgm


# ============================================================================
# _get_elapsed_time() — 获取已过时间（秒）/ Get elapsed time (seconds)
# ============================================================================
func _get_elapsed_time() -> float:
	return Time.get_ticks_msec() / 1000.0 - _start_time


# ============================================================================
# _exit_tree() — 节点销毁时清理 / Cleanup when node is destroyed
# ============================================================================
func _exit_tree() -> void:
	print("[main] 清理退出 / Cleanup exit")
