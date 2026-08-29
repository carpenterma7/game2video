extends Node
## 游戏交互脚本 / Game interaction script
## 游戏模式：自由飞行视角，WASD移动 / Game mode: free flight view, WASD movement
## 仅在非电影制作模式下激活 / Only active outside movie maker mode

# === 外部引用 / External references ===
var camera: Camera3D = null
var landmarks_node: Node = null

# === 飞行参数 / Flight parameters ===
@export var move_speed: float = 30.0       # 移动速度 / Movement speed
@export var boost_speed: float = 80.0      # 加速速度 / Boost speed
@export var mouse_sensitivity: float = 0.003  # 鼠标灵敏度 / Mouse sensitivity
@export var roll_speed: float = 1.5        # 翻滚速度 / Roll speed

# === 旋转状态 / Rotation state ===
var _yaw: float = 0.0      # 偏航 / Yaw (around Y axis)
var _pitch: float = 0.0    # 俯仰 / Pitch (around X axis)
var _roll: float = 0.0     # 翻滚 / Roll (around Z axis)

# === 鼠标捕获状态 / Mouse capture state ===
var _mouse_captured: bool = false


func _ready() -> void:
	## 初始化游戏模式 / Initialize game mode
	## 设置摄像机为当前摄像机 / Set camera as current
	if camera:
		camera.current = true
		## 初始化旋转 / Initialize rotation from camera
		var rot: Vector3 = camera.rotation
		_yaw = rot.y
		_pitch = rot.x
		_roll = rot.z

	## 捕获鼠标 / Capture mouse
	_capture_mouse()

	## 打印操作提示 / Print control hints
	print("=== 城市航拍自由飞行模式 / Aerial Tour Free Flight Mode ===")
	print("WASD: 前后左右移动 / WASD: move forward/back/left/right")
	print("Q/E: 上升/下降 / Q/E: ascend/descend")
	print("Shift: 加速 / Shift: boost")
	print("鼠标: 视角控制 / Mouse: look around")
	print("ESC: 释放/捕获鼠标 / ESC: release/capture mouse")


func start() -> void:
	## 启动游戏模式 / Start game mode
	## _ready 已处理初始化 / _ready already handles initialization
	pass


func _capture_mouse() -> void:
	## 捕获鼠标 / Capture mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_mouse_captured = true


func _release_mouse() -> void:
	## 释放鼠标 / Release mouse
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse_captured = false


func _process(delta: float) -> void:
	## 每帧处理移动输入 / Handle movement input each frame
	if not camera:
		return

	## 计算移动方向 / Calculate movement direction
	var direction := Vector3.ZERO
	var speed: float = move_speed

	## WASD 移动 / WASD movement
	if Input.is_key_pressed(KEY_W):
		direction -= camera.basis.z  # 前进 / Forward
	if Input.is_key_pressed(KEY_S):
		direction += camera.basis.z  # 后退 / Backward
	if Input.is_key_pressed(KEY_A):
		direction -= camera.basis.x  # 左移 / Left
	if Input.is_key_pressed(KEY_D):
		direction += camera.basis.x  # 右移 / Right

	## Q/E 上升下降 / Q/E ascend/descend
	if Input.is_key_pressed(KEY_Q):
		direction -= camera.basis.y  # 下降 / Descend
	if Input.is_key_pressed(KEY_E):
		direction += camera.basis.y  # 上升 / Ascend

	## Shift 加速 / Shift boost
	if Input.is_key_pressed(KEY_SHIFT):
		speed = boost_speed

	## 应用移动 / Apply movement
	if direction != Vector3.ZERO:
		camera.position += direction.normalized() * speed * delta

	## 应用旋转到摄像机 / Apply rotation to camera
	camera.rotation = Vector3(_pitch, _yaw, _roll)


func _unhandled_input(event: InputEvent) -> void:
	## 处理输入事件 / Handle input events

	## 鼠标移动控制视角 / Mouse movement controls view
	if event is InputEventMouseMotion and _mouse_captured:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch -= motion.relative.y * mouse_sensitivity
		## 限制俯仰角度 / Clamp pitch angle
		_pitch = clamp(_pitch, -PI / 2.0 + 0.01, PI / 2.0 - 0.01)

	## ESC 切换鼠标捕获 / ESC toggles mouse capture
	if event.is_action_pressed("ui_cancel"):
		if _mouse_captured:
			_release_mouse()
		else:
			_capture_mouse()

	## R 重置位置 / R reset position
	if event.is_action_pressed("ui_text_clear_carets") or Input.is_key_pressed(KEY_R):
		_reset_position()

	## 翻滚控制 / Roll control
	if Input.is_key_pressed(KEY_Z):
		_roll += roll_speed * 0.016  # 左翻滚 / Roll left
	if Input.is_key_pressed(KEY_X):
		_roll -= roll_speed * 0.016  # 右翻滚 / Roll right
	## 自动回正翻滚 / Auto-center roll
	if not Input.is_key_pressed(KEY_Z) and not Input.is_key_pressed(KEY_X):
		_roll = lerp(_roll, 0.0, 0.1)


func _reset_position() -> void:
	## 重置摄像机位置 / Reset camera position
	if camera:
		camera.position = Vector3(0, 30, 50)
		_yaw = 0.0
		_pitch = 0.0
		_roll = 0.0
	print("[位置已重置 / Position reset]")


func _exit_tree() -> void:
	## 清理：释放鼠标 / Cleanup: release mouse
	_release_mouse()
