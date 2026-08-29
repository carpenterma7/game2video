extends "res://assets/wp_base.gd"
## @id   wp_meteor_hammer
## @name 流星锤 / Meteor Hammer
## @category weapon
## @tags 三国,软兵,流星锤,铁索,锤球,meteor hammer
## @desc 流星锤：木柄引编织长索（细索+链环阵列），末端铁锤球带棱纹与铆钉，_process 索链微摆。/ Meteor hammer: wooden handle leading to a braided rope with chain links, ending in a ridged riveted iron ball; the rope sways gently in _process.
## @usage preload("res://assets/wp_meteor_hammer.gd").new()

var _pivot: Node3D   ## 索链摆动枢轴 / rope sway pivot
var _t := 0.0

func _ready() -> void:
	var wood := Color(0.42, 0.19, 0.1)      ## 木柄 / wooden handle
	var rope := Color(0.62, 0.5, 0.32)      ## 索绳 / rope
	var iron := Color(0.34, 0.33, 0.37)     ## 铁件 / iron
	# ===== 柄与缠绳 / handle and grip
	_lathe(self, [
		[0.0, 0.0], [0.02, 0.0], [0.023, 0.24], [0.02, 0.5], [0.0, 0.5],
	], wood, Vector3(0, -0.22, 0), Vector3.ZERO, 10, 0.05, 0.7)
	_grip(self, 0.03, 0.34, Vector3.ZERO)
	# 柄底镦 / butt cap
	_sph(self, 0.026, Vector3(0, -0.24, 0), iron, Vector3.ONE, 0.8, 0.4)
	# 柄顶铁鼻环 / iron eye at handle top
	_torus(self, 0.02, 0.007, Vector3(0, 0.29, 0), iron, Vector3(90, 0, 0), 0.85, 0.35)
	# ===== 索链摆动枢轴 / swaying rope pivot
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 0.31, 0)
	add_child(_pivot)
	# 长索 / long rope
	_cyl(_pivot, 0.007, 0.007, 0.95, Vector3(0, 0.475, 0), rope, Vector3.ZERO, 0.0, 0.95, 8)
	# 链环阵列（交替垂直排列）/ chain links in alternating planes
	for i in range(7):
		var yy := 0.09 + i * 0.14
		_torus(_pivot, 0.02, 0.006, Vector3(0, yy, 0), iron,
			Vector3(90, 0, 0) if i % 2 == 0 else Vector3(0, 0, 90), 0.85, 0.35)
	# ===== 末端铁锤球 / iron hammer ball
	var hb := Vector3(0, 1.04, 0)
	_sph(_pivot, 0.1, hb, iron, Vector3.ONE, 0.8, 0.35)
	# 棱纹箍 ×2 / ridged bands
	_torus(_pivot, 0.096, 0.012, hb, Color(0.5, 0.5, 0.55), Vector3.ZERO, 0.85, 0.35)
	_torus(_pivot, 0.09, 0.011, hb, Color(0.5, 0.5, 0.55), Vector3(24, 0, 0), 0.85, 0.35)
	# 链鼻环 / connecting eye above the ball
	_torus(_pivot, 0.018, 0.006, hb + Vector3(0, 0.115, 0), iron, Vector3(90, 0, 0), 0.85, 0.35)
	# 环体铆钉 / rivets around the ball
	for i in range(6):
		var ang := i / 6.0 * TAU
		_sph(_pivot, 0.014, hb + Vector3(cos(ang) * 0.098, 0.0, sin(ang) * 0.098), Color(0.55, 0.55, 0.6), Vector3.ONE, 0.85, 0.35)

func _process(d: float) -> void:
	## 中文：索链微摆（锤球惯性甩动）/ the rope sways gently with the ball's inertia
	## English: the rope sways gently with the ball's inertia
	_t += d
	_pivot.rotation_degrees.z = sin(_t * 1.8) * 5.0
	_pivot.rotation_degrees.x = cos(_t * 1.3) * 3.0
