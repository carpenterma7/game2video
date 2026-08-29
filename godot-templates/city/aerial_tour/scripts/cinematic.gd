extends Node
## 航拍编排脚本 / Aerial tour orchestration script
## 视频模式：无人机视角巡游城市，标注地标 / Video mode: drone view tours city, labels landmarks
## 仅在电影制作模式下激活 / Only active in movie maker mode

# === 外部引用 / External references ===
var camera: Camera3D = null
var landmarks_node: Node = null
var narration: String = ""
var flight_path: Array = []
var anim_player: AnimationPlayer = null

# === 飞行路径状态 / Flight path state ===
var _waypoints: Array = []
var _current_wp: int = 0
var _start_pos: Vector3 = Vector3.ZERO
var _start_look: Vector3 = Vector3.ZERO
var _move_time: float = 0.0

# === 旁白 / Narration ===
## AI_FILL: narration
## 旁白文本行（按路径点分割）/ Narration text lines (split by waypoint)
## 示例 / Example:
## var narration_lines: Array = [
##     "欢迎来到这座城市 / Welcome to the city",
##     "中央塔是城市的地标 / Central Tower is the city's landmark",
##     "从这里可以俯瞰全城 / From here you can see the whole city"
## ]
var narration_lines: Array = []


func _ready() -> void:
	## 初始化 / Initialize
	_setup_flight_path()


func start() -> void:
	## 启动航拍编排 / Start aerial tour
	_setup_flight_path()
	if _waypoints.size() > 0:
		_start_pos = camera.position
		_start_look = _waypoints[0].get("look", Vector3.ZERO)
		_move_time = 0.0
		_current_wp = 0
		## 打印开场旁白 / Print opening narration
		_play_narration(0)


func _setup_flight_path() -> void:
	## 设置航拍路径 / Setup flight path
	# BLOCK: flight_path
	## AI_FILL: flight_path — 设置无人机飞行路径点 / Set drone flight waypoints

	## 如果有外部传入的路径，直接使用 / Use externally provided flight path if available
	if not flight_path.is_empty():
		_waypoints = flight_path.duplicate(true)
	else:
		## 默认航拍路径 / Default flight path
		## 起飞 -> 环绕城市 -> 高空俯瞰 -> 低空穿越 -> 返回 / Takeoff -> orbit -> overhead -> low pass -> return
		_waypoints = [
			{
				"pos": Vector3(0, 40, 80),
				"look": Vector3(0, 10, 0),
				"duration": 6.0,
				"narration": "起飞，俯瞰城市全景 / Takeoff, overlooking the city panorama"
			},
			{
				"pos": Vector3(70, 35, 20),
				"look": Vector3(0, 15, 0),
				"duration": 7.0,
				"narration": "向东飞行，掠过建筑群 / Flying east, passing over buildings"
			},
			{
				"pos": Vector3(40, 60, -40),
				"look": Vector3(0, 20, 0),
				"duration": 7.0,
				"narration": "高空俯视，城市布局尽收眼底 / High altitude view, city layout in full view"
			},
			{
				"pos": Vector3(-30, 20, 30),
				"look": Vector3(-20, 10, 20),
				"duration": 7.0,
				"narration": "低空穿越，感受城市的尺度 / Low pass, experiencing the city's scale"
			},
			{
				"pos": Vector3(-60, 45, -20),
				"look": Vector3(0, 15, 0),
				"duration": 7.0,
				"narration": "向西环绕，远眺天际线 / Orbiting west, gazing at the skyline"
			},
			{
				"pos": Vector3(0, 50, 80),
				"look": Vector3(0, 10, 0),
				"duration": 6.0,
				"narration": "返回起点，航拍结束 / Returning to start, tour complete"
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
	var duration: float = wp.get("duration", 6.0)

	_move_time += delta
	var t: float = clamp(_move_time / duration, 0.0, 1.0)

	## 使用 smoothstep 缓动 / Use smoothstep easing
	t = t * t * (3.0 - 2.0 * t)

	## 平滑移动摄像机位置 / Smoothly move camera position
	camera.position = _start_pos.lerp(target_pos, t)

	## 平滑改变观察方向 / Smoothly change look direction
	var current_look: Vector3 = _start_look.lerp(target_look, t)
	camera.look_at(current_look)

	## 检查是否到达目标 / Check if reached target
	if t >= 1.0:
		_current_wp += 1
		if _current_wp < _waypoints.size():
			_start_pos = camera.position
			_start_look = _waypoints[_current_wp].get("look", Vector3.ZERO)
			_move_time = 0.0
			_play_narration(_current_wp)
		else:
			## 所有路径点完成 / All waypoints completed
			_on_tour_complete()


func _play_narration(wp_index: int) -> void:
	## 播放当前路径点的旁白 / Play narration for current waypoint
	# BLOCK: narration
	## AI_FILL: narration — 在此处添加旁白播放逻辑 / Add narration playback logic here
	if wp_index < _waypoints.size():
		var text: String = _waypoints[wp_index].get("narration", "")
		if text != "":
			print("[旁白 / Narration] " + text)
			## 可扩展：集成 TTS 或字幕系统 / Extensible: integrate TTS or subtitle system


func _on_tour_complete() -> void:
	## 航拍完成 / Tour complete
	# BLOCK: tour_end
	## AI_FILL: narration — 在此处添加结束逻辑 / Add ending logic here
	print("[航拍完成 / Aerial tour complete]")
	## 视频模式下自动退出（录制结束）/ Auto-quit in video mode (recording ends)
	if Engine.is_in_movie_maker_mode():
		get_tree().quit()
