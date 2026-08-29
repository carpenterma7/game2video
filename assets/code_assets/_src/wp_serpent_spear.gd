extends "res://assets/wp_base.gd"
## @id   wp_serpent_spear
## @name 丈八蛇矛 / Serpent Spear
## @category weapon
## @tags 三国,长柄,矛,张飞,蛇形
## @desc 张飞丈八蛇矛：乌木长杆、矛尖多段微弯圆柱错位成波状蛇形、矛头分叉带血槽、暗红缨。/ Zhang Fei's Serpent Spear: dark shaft, wavy snake-neck tip built from alternating bent segments, forked head with fullers, dark red tassel.
## @usage preload("res://assets/wp_serpent_spear.gd").new()

const SHAFT_TOP := 1.44    ## 杆顶（蛇颈起点）/ shaft top where snake-neck begins
const SHAFT_BOT := -1.34   ## 杆底 / shaft bottom

func _ready() -> void:
	var dark_wood := Color(0.13, 0.11, 0.10)   ## 乌杆 / ebony shaft
	var steel := Color(0.74, 0.77, 0.82)       ## 矛钢 / spear steel
	var dark_red := Color(0.55, 0.1, 0.08)     ## 暗红缨 / dark crimson
	# ===== 乌杆（旋转体）/ dark shaft
	_lathe(self, [
		[0.0, 0.0], [0.017, 0.0], [0.021, 0.6], [0.022, 1.6],
		[0.018, 2.76], [0.0, 2.78],
	], dark_wood, Vector3(0, SHAFT_BOT, 0), Vector3.ZERO, 10, 0.05, 0.75)
	# ===== 握把缠绳 / wrapped grip
	_grip(self, 0.029, 0.34, Vector3.ZERO)
	# 杆箍 ×2 / shaft collars
	_torus(self, 0.023, 0.008, Vector3(0, 0.7, 0), Color(0.3, 0.28, 0.26), Vector3.ZERO, 0.7, 0.4)
	_torus(self, 0.023, 0.008, Vector3(0, -0.7, 0), Color(0.3, 0.28, 0.26), Vector3.ZERO, 0.7, 0.4)
	# ===== 刃座铜套 / steel socket
	_cyl(self, 0.026, 0.03, 0.16, Vector3(0, SHAFT_TOP + 0.02, 0), steel, Vector3.ZERO, 0.85, 0.3, 10)
	_torus(self, 0.03, 0.009, Vector3(0, SHAFT_TOP - 0.05, 0), steel, Vector3.ZERO, 0.85, 0.3)
	# ===== 蛇颈（多段微弯圆柱左右错位成波状）/ snake neck: alternating bent segments
	var cur := _pivot_like(self, Vector3(0, SHAFT_TOP + 0.1, 0))
	var bend := 1.0
	for i in range(6):
		var rr := 0.02 - i * 0.0012
		_cyl(cur, rr, rr + 0.0015, 0.15, Vector3(0, 0.075, 0), steel, Vector3.ZERO, 0.9, 0.25, 10)
		# 蛇鳞环 / scale ring
		_torus(cur, rr * 0.95, rr * 0.28, Vector3(0, 0.14, 0), Color(0.6, 0.63, 0.7), Vector3.ZERO, 0.9, 0.3)
		var nxt := _pivot_like(cur, Vector3(0, 0.15, 0))
		nxt.rotation_degrees.z = 9.5 * bend
		nxt.rotation_degrees.x = 4.0 * bend
		bend = -bend
		cur = nxt
	# ===== 矛头（锥形主刃+分叉侧刃，挂于链末枢轴）/ head on last chain pivot
	_cyl(cur, 0.016, 0.019, 0.07, Vector3(0, 0.035, 0), steel, Vector3.ZERO, 0.9, 0.25, 10)
	_taper_blade(cur, 0.36, 0.055, 0.004, 0.022, steel, Vector3(0, 0.25, 0))
	# 血槽（主刃两侧凹槽）/ fullers on both faces
	_box(cur, Vector3(0.012, 0.26, 0.005), Vector3(0, 0.24, 0.013), Color(0.45, 0.47, 0.52))
	_box(cur, Vector3(0.012, 0.26, 0.005), Vector3(0, 0.24, -0.013), Color(0.45, 0.47, 0.52))
	# 分叉侧刃 / forked side prongs
	for side in [-1.0, 1.0]:
		var fork := _taper_blade(cur, 0.17, 0.03, 0.003, 0.013, steel,
			Vector3(side * 0.018, 0.13, 0), Vector3(0, 0, -side * 26))
		fork.scale.z = 0.7
	# ===== 暗红缨（刃座下）/ dark crimson tassel below socket
	_torus(self, 0.03, 0.011, Vector3(0, SHAFT_TOP - 0.1, 0), dark_red, Vector3.ZERO, 0.0, 0.95)
	for i in range(8):
		var ang := i / 8.0 * TAU
		var tp := _cap(self, 0.006, 0.18, Vector3(cos(ang) * 0.032, SHAFT_TOP - 0.21, sin(ang) * 0.032), dark_red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(15))
	# ===== 杆末镦 / butt cap
	_lathe(self, [
		[0.0, -0.1], [0.017, -0.09], [0.026, -0.03], [0.019, 0.01], [0.0, 0.01],
	], Color(0.3, 0.28, 0.26), Vector3(0, SHAFT_BOT + 0.1, 0), Vector3.ZERO, 10, 0.8, 0.35)

## 轻量枢轴 / lightweight pivot helper
func _pivot_like(p: Node, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n
