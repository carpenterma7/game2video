extends Node
## 电影编排脚本 / Cinematic orchestration script
## 视频模式：摄像机巡游生态层，旁白讲解食物链 / Video mode: camera surveys ecosystem layers, narration explains food chain
## 仅在电影制作模式下激活 / Only active in movie maker mode

# === 外部引用 / External references ===
var camera: Camera3D = null
var creatures_node: Node = null
var narration: String = ""
var anim_player: AnimationPlayer = null

# === 摄像机路径点 / Camera waypoints ===
var _waypoints: Array = []
var _current_wp: int = 0
var _start_pos: Vector3 = Vector3.ZERO
var _move_time: float = 0.0

# === 旁白 / Narration ===
## AI_FILL: narration
## 旁白文本行（按段落分割）/ Narration text lines (split by paragraph)
## 示例 / Example:
## var narration_lines: Array = [
##     "欢迎来到森林生态系统 / Welcome to the forest ecosystem",
##     "能量从植物开始流动 / Energy flows starting from plants",
##     "捕食者位于食物链顶端 / Predators sit at the top of the food chain"
## ]
var narration_lines: Array = []


func _ready() -> void:
	## 初始化 / Initialize
	_setup_waypoints()


func start() -> void:
	## 启动电影编排 / Start cinematic
	_setup_waypoints()
	if _waypoints.size() > 0:
		_start_pos = camera.position
		_move_time = 0.0
		_current_wp = 0
		## 打印开场旁白 / Print opening narration
		_play_narration(0)


func _setup_waypoints() -> void:
	## 设置摄像机巡游路径 / Setup camera survey path
	# BLOCK: camera_path
	## AI_FILL: narration — 根据生态层设置路径点和旁白 / Set waypoints and narration based on ecosystem layers

	## 默认路径：俯瞰 -> 地面层 -> 中层 -> 树冠层 / Default path: overview -> ground -> mid -> canopy
	_waypoints = [
		{
			"pos": Vector3(0, 20, 20),
			"look": Vector3(0, 0, 0),
			"duration": 8.0,
			"narration": "俯瞰整片森林，生命在此繁衍生息 / Overview of the forest, where life thrives"
		},
		{
			"pos": Vector3(8, 3, 8),
			"look": Vector3(0, 0, 0),
			"duration": 8.0,
			"narration": "地面层：植物作为生产者，是食物链的起点 / Ground layer: plants as producers, the start of the food chain"
		},
		{
			"pos": Vector3(-8, 6, 5),
			"look": Vector3(0, 2, 0),
			"duration": 8.0,
			"narration": "中层：初级消费者以植物为食 / Mid layer: primary consumers feed on plants"
		},
		{
			"pos": Vector3(0, 12, -10),
			"look": Vector3(0, 5, 0),
			"duration": 8.0,
			"narration": "顶层：捕食者维持着生态平衡 / Top layer: predators maintain ecological balance"
		}
	]

	## 如果有自定义旁白行，覆盖默认旁白 / Override with custom narration lines if available
	if not narration_lines.is_empty():
		for i in range(mini(_waypoints.size(), narration_lines.size())):
			_waypoints[i]["narration"] = narration_lines[i]

	## 如果有完整旁白文本，在开场播放 / If full narration text exists, play at opening
	if narration != "" and narration_lines.is_empty():
		print("[旁白 / Narration] " + narration)


func _process(delta: float) -> void:
	## 每帧更新摄像机位置 / Update camera position each frame
	if _current_wp >= _waypoints.size():
		return

	var wp: Dictionary = _waypoints[_current_wp]
	var target_pos: Vector3 = wp["pos"]
	var target_look: Vector3 = wp["look"]
	var duration: float = wp.get("duration", 5.0)

	_move_time += delta
	var t: float = clamp(_move_time / duration, 0.0, 1.0)

	## 使用 smoothstep 缓动 / Use smoothstep easing
	t = t * t * (3.0 - 2.0 * t)

	## 平滑移动摄像机 / Smoothly move camera
	camera.position = _start_pos.lerp(target_pos, t)

	## 让摄像机看向目标 / Make camera look at target
	camera.look_at(target_look)

	## 检查是否到达目标 / Check if reached target
	if t >= 1.0:
		_current_wp += 1
		if _current_wp < _waypoints.size():
			_start_pos = camera.position
			_move_time = 0.0
			_play_narration(_current_wp)
		else:
			## 所有路径点完成 / All waypoints completed
			_on_cinematic_complete()


func _play_narration(wp_index: int) -> void:
	## 播放当前路径点的旁白 / Play narration for current waypoint
	# BLOCK: narration
	## AI_FILL: narration — 在此处添加旁白播放逻辑 / Add narration playback logic here
	if wp_index < _waypoints.size():
		var text: String = _waypoints[wp_index].get("narration", "")
		if text != "":
			print("[旁白 / Narration] " + text)
			## 可扩展：集成 TTS 或字幕系统 / Extensible: integrate TTS or subtitle system


func _on_cinematic_complete() -> void:
	## 电影编排完成 / Cinematic complete
	# BLOCK: cinematic_end
	## AI_FILL: narration — 在此处添加结束逻辑 / Add ending logic here
	print("[电影编排完成 / Cinematic complete]")
	## 视频模式下自动退出（录制结束）/ Auto-quit in video mode (recording ends)
	if Engine.is_in_movie_maker_mode():
		get_tree().quit()
