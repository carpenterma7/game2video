# ============================================================================
# main.gd — 3D柱状图根脚本 / 3D Bar Chart root script
# 双输出模式：视频模式柱体依次增长，游戏模式悬停显示数值
# Dual-output: video mode bars grow sequentially, game mode hover shows value
# ============================================================================
extends Node3D

# --- 预置节点引用 / Preset node references ---
# @onready 在 _ready() 前自动解析节点路径 / Auto-resolves node paths before _ready()
@onready var camera: Camera3D = $Camera3D
@onready var bars_container: Node = $Bars
@onready var labels_container: Node = $Labels
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var light: DirectionalLight3D = $DirectionalLight3D

# --- 运行模式标志 / Run mode flag ---
var _is_video_mode: bool = false

# 生成的柱体列表（供测试与游戏模式使用）/ Spawned bar list (for tests & game mode)
var bars: Array[Node] = []

# 数据列表（AI 填充）/ Data list (AI fills)
var chart_data: Array = []

# 柱体间距 / Bar spacing
const BAR_SPACING: float = 2.0

# 柱体宽度 / Bar width
const BAR_WIDTH: float = 1.0

# 数值到高度的缩放 / Value to height scale
const HEIGHT_SCALE: float = 0.5


# ============================================================================
# _ready() — 入口：检测模式并分发 / Entry: detect mode and dispatch
# ============================================================================
func _ready() -> void:
	# 检测是否在 Movie Maker 视频录制模式 / Check if in Movie Maker video mode
	_is_video_mode = Engine.is_in_movie_maker_mode()

	# 先生成柱体（两种模式都需要）/ Spawn bars first (needed by both modes)
	_spawn_bars()

	# 摄像机看向柱体中心 / Camera looks at bars center
	camera.look_at(Vector3(0, 3, 0))

	if _is_video_mode:
		# 视频模式：播放增长动画 / Video mode: play growth animation
		_run_cinematic()
	else:
		# 游戏模式：启用悬停交互 / Game mode: enable hover interaction
		_enable_gameplay()


# ============================================================================
# 视频模式 / Video Mode
# ============================================================================

func _run_cinematic() -> void:
	# 视频模式：加载视频编排器并播放增长动画
	# Video mode: load video orchestrator and play growth animation

	var cinematic := preload("res://scripts/cinematic.gd").new()
	add_child(cinematic)

	# 播放柱体增长动画 / Play bar growth animation
	await cinematic.play_growth_animation(bars, chart_data, camera, animation_player)

	# 录制结束自动退出 / Auto-quit after recording finishes
	get_tree().quit()


# ============================================================================
# 游戏模式 / Game Mode
# ============================================================================

func _enable_gameplay() -> void:
	# 游戏模式：启用悬停检测与排序切换
	# Game mode: enable hover detection and sort toggle

	camera.current = true

	var gameplay := preload("res://scripts/gameplay.gd").new()
	add_child(gameplay)

	# 设置交互处理器 / Setup interaction handler
	gameplay.setup(camera, bars_container, labels_container)

	# 连接悬停信号 / Connect hover signal
	gameplay.bar_hovered.connect(_on_bar_hovered)

	# 连接排序信号 / Connect sort signal
	gameplay.sort_requested.connect(_on_sort_requested)


func _on_bar_hovered(bar: Node, value: float) -> void:
	# 悬停柱体回调：显示数值 / Hover bar callback: show value
	# AI_FILL: gameplay_hover — 悬停时显示数值标签
	# AI_FILL: gameplay_hover — show value label on hover
	pass


func _on_sort_requested(order: String) -> void:
	# 排序请求回调：重新排列柱体 / Sort request callback: rearrange bars
	# AI_FILL: gameplay_sort — 按升序/降序重新排列柱体
	# AI_FILL: gameplay_sort — rearrange bars by ascending/descending order
	pass


# ============================================================================
# 柱体生成 / Bar Spawning
# ============================================================================

func _spawn_bars() -> void:
	# 从数据创建柱体节点 / Create bar nodes from data
	# AI_FILL: data — 数据列表，含标签和数值
	# AI_FILL: data — data list with label and value

	# BLOCK: data — AI 在此填充柱体创建代码
	# BLOCK: data — AI fills bar creation code here
	#
	# 示例 / Example:
	# chart_data = [
	#     {"label": "Jan", "value": 30},
	#     {"label": "Feb", "value": 45},
	#     {"label": "Mar", "value": 62},
	#     {"label": "Apr", "value": 58},
	#     {"label": "May", "value": 71},
	#     ...
	# ]
	# var count := chart_data.size()
	# var total_width := (count - 1) * BAR_SPACING
	# for i in count:
	#     var data := chart_data[i]
	#     var bar := CSGBox3D.new()
	#     bar.name = "Bar_%s" % data["label"]
	#     bar.size = Vector3(BAR_WIDTH, 0.01, BAR_WIDTH)
	#     bar.position = Vector3(i * BAR_SPACING - total_width / 2.0, 0, 0)
	#     var mat := StandardMaterial3D.new()
	#     mat.albedo_color = Color(0.3, 0.6, 0.9)
	#     bar.material = mat
	#     bars_container.add_child(bar)
	#     bars.append(bar)
	#     # 添加标签 / Add label
	#     var label := Label3D.new()
	#     label.text = data["label"]
	#     label.position = Vector3(i * BAR_SPACING - total_width / 2.0, -1.0, 0)
	#     labels_container.add_child(label)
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
#     {"time": 0.0, "text": "这是季度销售数据 / This is quarterly sales data"},
#     {"time": 5.0, "text": "一月销售额30万 / January sales 30k"},
#     ...
# ]
