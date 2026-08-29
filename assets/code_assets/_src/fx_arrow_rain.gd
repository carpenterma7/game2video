extends "res://assets/fx_base.gd"
## @id   fx_arrow_rain
## @name 箭雨 / Arrow Rain
## @category fx
## @tags fx,battle,arrow,rain,volley,特效,打斗,箭雨,齐射
## @desc 24支箭从天而降（随机落点与延迟），插地保持姿态后渐隐，伴随落地尘点与掠空风线；new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_arrow_rain.gd").new(); add_child(fx)

@export var count := 24          ## 箭数 / arrow count
@export var spread := 5.0        ## 落点散布半径（米）/ landing spread radius (m)
@export var fall_speed := 26.0   ## 下落速度 / falling speed

var _arrows: Array[Arrow] = []

## 中文：单箭数据体（位置+速度+落地状态+材质表）
## English: per-arrow record (transform, velocity, stuck state, materials)
class Arrow:
	extends Node3D
	var vel := Vector3.DOWN
	var delay := 0.0
	var stuck_t := -1.0
	var mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	life = 3.0
	for i in range(count):
		var a := Arrow.new()
		# 中文：随机落点与高空起点 / random landing spot & high start point
		var rx := randf_range(-spread, spread)
		var rz := randf_range(-spread, spread)
		var top := Vector3(rx + randf_range(-1.2, 1.2), 8.5 + randf() * 2.5,
			rz - 2.5 + randf() * 1.5)
		a.position = top
		a.vel = (Vector3(rx, 0, rz) - top).normalized() * fall_speed
		a.delay = randf() * 0.55
		a.basis = Basis.looking_at(a.vel.normalized(), Vector3.UP)
		_build_arrow(a)
		add_child(a)
		_arrows.append(a)
	_winds()

func _process(d: float) -> void:
	super._process(d)
	for a in _arrows:
		if a.delay > 0.0:
			# 中文：延迟入镜 / staggered entrance
			a.delay -= d
			a.visible = false
			continue
		if a.stuck_t >= 1.3:
			continue
		a.visible = true
		if a.stuck_t < 0.0:
			# 中文：下落 / falling
			a.position += a.vel * d
			if a.position.y <= 0.36:
				a.position.y = 0.36
				a.stuck_t = 0.0
				_sparks(self, a.position + Vector3(0, -0.2, 0), 4,
					Color(0.6, 0.5, 0.36), 1.3, Vector3(0, -2.0, 0), 0.45, 0.05)
		else:
			# 中文：插地渐隐 / stuck in ground, fading out
			a.stuck_t += d
			# 中文：clamp 返回 Variant，显式标注 float 避免推断告警
			# English: clamp() returns Variant; annotate float explicitly to avoid inference warning
			var k: float = clamp(a.stuck_t / 1.3, 0.0, 1.0)
			for m in a.mats:
				m.albedo_color.a = 1.0 - k
			if k >= 1.0:
				a.visible = false

func _build_arrow(a: Arrow) -> void:
	# 中文：箭体——杆+镞+缠环+两片尾羽 / shaft + head + ring + two fletches
	var wood := Color(0.52, 0.36, 0.18)
	_am(a, _cyl(a, 0.012, 0.012, 0.75, Vector3.ZERO, wood, Vector3(-90, 0, 0)))
	_am(a, _cyl(a, 0.002, 0.03, 0.09, Vector3(0, 0, -0.4), Color(0.6, 0.62, 0.66), Vector3(-90, 0, 0), 0.85, 0.3))
	_am(a, _torus(a, 0.016, 0.005, Vector3(0, 0, -0.35), Color(0.3, 0.2, 0.1), Vector3(90, 0, 0)))
	for i in range(2):
		var ang := i * PI
		var dir := Vector3(cos(ang), sin(ang), 0)
		var f := _box(a, Vector3(0.045, 0.005, 0.09), dir * 0.042 + Vector3(0, 0, 0.31),
			Color(0.8, 0.75, 0.65), Vector3(0, 0, rad_to_deg(-ang)))
		_am(a, f)

func _am(a: Arrow, mi: MeshInstance3D) -> void:
	# 中文：登记可透明材质供渐隐 / register alpha-capable material for fading
	var mat: StandardMaterial3D = mi.material_override
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	a.mats.append(mat)

func _winds() -> void:
	# 中文：三道掠空风线，强化箭雨风势 / three streaking wind lines
	for i in range(3):
		var mi := _box(self, Vector3(0.02, 0.02, 1.6),
			Vector3(randf_range(-4.0, 4.0), 5.5 + i * 0.9, -3.0 + i * 1.5),
			Color(0.9, 0.92, 0.95))
		mi.material_override = _glow(Color(0.9, 0.92, 0.95), 1.4)
		mi.rotation_degrees.x = 62.0
		var mat: StandardMaterial3D = mi.material_override
		var tw := create_tween()
		tw.set_parallel(true)
		var _d1 := tw.tween_property(mi, "position",
			mi.position + Vector3(0.4, -3.4, 2.6), 0.55).set_delay(i * 0.12)
		var _d2 := tw.tween_property(mat, "albedo_color:a", 0.0, 0.5).set_delay(i * 0.12)
