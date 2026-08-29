extends "res://assets/wp_base.gd"
## @id   wp_demon_blade
## @name 妖骨刀 / Demon Bone Blade
## @category weapon
## @tags 妖怪,白骨,弯刀,幽绿,骷髅,妖兵,骨柄
## @desc 妖骨刀：白骨节圆柱阵列骨柄、暗色四段弯刃、刃缘幽绿光纹、刃根骷髅饰（眼窝凹点+额间鬼火）。/ Demon Bone Blade: white knuckle-bone grip from a cylinder array, dark curved blade in four tapered segments, ghost-green glow strips along the edge and a skull ornament (pitted eye sockets, ghost-fire gem) at the blade root.
## @usage preload("res://assets/wp_demon_blade.gd").new()

const BONE := Color(0.84, 0.80, 0.70)    ## 白骨 / bone white
const BLADE := Color(0.11, 0.12, 0.14)   ## 暗刃 / dark blade
const CORD := Color(0.30, 0.10, 0.10)    ## 缠筋暗红 / sinew cord
const PIT := Color(0.05, 0.06, 0.05)     ## 眼窝凹点 / eye-socket pits
const GHOST := Color(0.35, 1.0, 0.45)    ## 幽绿鬼火 / ghost green

func _ready() -> void:
	## 中文：构建妖骨刀——原点在骨柄中点；白骨节圆柱阵列骨柄（骨节球+缠筋），
	##      骨横档护手与刃根骷髅饰（眼窝凹点、额间鬼火宝珠），
	##      四段锥刃逐段偏转成弯刀，刃缘贴幽绿发光细条。
	## English: origin at the bone grip midpoint; knuckle cylinders with joint
	##          spheres and sinew cords, a bone crossguard and a skull at the
	##          blade root (pitted sockets, ghost-fire gem); four tapered
	##          segments curve the blade, edged with ghost-green glow strips.
	blade_metal = 0.85
	blade_rough = 0.32
	# ===== 骨柄（三节圆柱+两颗骨节球）/ bone grip: three cylinders + joint spheres
	for yy: float in [-0.115, 0.0, 0.115]:
		_cyl(self, 0.020, 0.020, 0.088, Vector3(0, yy, 0), BONE, Vector3.ZERO, 0.05, 0.6, 10)
	for yy: float in [-0.058, 0.058]:
		_sph(self, 0.026, Vector3(0, yy, 0), BONE, Vector3(1.0, 0.82, 1.0), 0.05, 0.6)
	# 缠筋环 ×2 / sinew cord wraps
	for yy: float in [-0.028, 0.028]:
		_torus(self, 0.020, 0.005, Vector3(0, yy, 0), CORD, Vector3.ZERO, 0.0, 0.8)
	# 柄尾骨球与獠牙 / pommel bone ball and fang
	_sph(self, 0.032, Vector3(0, -0.175, 0), BONE, Vector3.ONE, 0.05, 0.6)
	_cyl(self, 0.011, 0.001, 0.055, Vector3(0, -0.218, 0), BONE, Vector3.ZERO, 0.05, 0.6, 8)
	# ===== 骨横档护手 / bone crossguard
	_cyl(self, 0.013, 0.013, 0.17, Vector3(0, 0.195, 0), BONE, Vector3(0, 0, 90), 0.05, 0.6, 10)
	_sph(self, 0.019, Vector3(0.085, 0.195, 0), BONE, Vector3.ONE, 0.05, 0.6)
	_sph(self, 0.019, Vector3(-0.085, 0.195, 0), BONE, Vector3.ONE, 0.05, 0.6)
	# ===== 刃根骷髅饰（小球+眼窝凹点）/ skull ornament at the blade root
	_sph(self, 0.038, Vector3(0, 0.245, 0), BONE, Vector3(1.0, 0.88, 0.95), 0.05, 0.55)
	_sph(self, 0.011, Vector3(0.031, 0.250, 0.016), PIT, Vector3.ONE, 0.0, 0.9)
	_sph(self, 0.011, Vector3(0.031, 0.250, -0.016), PIT, Vector3.ONE, 0.0, 0.9)
	# 鼻凹点 / nose pit
	_box(self, Vector3(0.012, 0.012, 0.012), Vector3(0.034, 0.238, 0), PIT, Vector3(0, 0, 45), 0.0, 0.9)
	# 颌骨与齿 / jaw and teeth
	_box(self, Vector3(0.030, 0.018, 0.052), Vector3(0.020, 0.216, 0), BONE, Vector3.ZERO, 0.05, 0.6)
	_box(self, Vector3(0.004, 0.012, 0.007), Vector3(0.036, 0.215, 0.013), BONE, Vector3.ZERO, 0.05, 0.6)
	_box(self, Vector3(0.004, 0.012, 0.007), Vector3(0.036, 0.215, -0.013), BONE, Vector3.ZERO, 0.05, 0.6)
	# 额间鬼火宝珠 / ghost-fire gem on the forehead
	var fg := _sph(self, 0.008, Vector3(0.031, 0.268, 0), GHOST, Vector3.ONE, 0.0, 0.4)
	fg.material_override = _glow(GHOST)
	# ===== 四段弯刃（逐段偏转，弯向背侧）/ curved blade in four segments
	var angles: Array[float] = [0.0, 9.0, 19.0, 30.0]
	var w_base: Array[float] = [0.085, 0.075, 0.060, 0.042]
	var w_tip: Array[float] = [0.075, 0.060, 0.042, 0.004]
	var tip := Vector3(0, 0.30, 0)
	for i: int in range(4):
		var a := deg_to_rad(angles[i])
		var d := Vector3(-sin(a), cos(a), 0.0)
		var c := tip + d * 0.12
		_taper_blade(self, 0.24, w_base[i], w_tip[i], 0.020, BLADE, c, Vector3(0, 0, angles[i]))
		# 刃缘幽绿光纹（凸侧发光细条）/ ghost-green glow strip along the edge
		var cf: float = 0.30 if i < 3 else 0.22
		var sl: float = 0.15 if i < 3 else 0.10
		var wm: float = lerpf(w_base[i], w_tip[i], cf) * 0.5
		var sc := c + Vector3(cos(a), sin(a), 0.0) * wm
		var gs := _box(self, Vector3(0.005, sl, 0.005), sc, GHOST, Vector3(0, 0, angles[i]))
		gs.material_override = _glow(GHOST)
		tip += d * 0.24
	# 刀尖鬼火点 / ghost-fire wisp at the tip
	var wg := _sph(self, 0.010, tip, GHOST, Vector3.ONE, 0.0, 0.4)
	wg.material_override = _glow(GHOST)
