extends "res://assets/wp_base.gd"
## @id   wp_hook_spear
## @name 钩镰枪 / Hook-Sickle Spear
## @category weapon
## @tags 三国,枪,钩镰枪,侧钩,红缨,hook spear
## @desc 钩镰枪：长杆枪锋之下横出小弧镰钩、衬亮边并带倒刺，缨座垂红缨。/ Hook-sickle spear: below the spear tip a small arc sickle hook with bright lining and a barb, red tassels under the socket.
## @usage preload("res://assets/wp_hook_spear.gd").new()

const POLE_TOP := 1.38  ## 杆顶 / shaft top
const POLE_BOT := -1.05 ## 杆底 / shaft bottom

func _ready() -> void:
	var wood := Color(0.43, 0.18, 0.1)    ## 漆杆 / lacquered wood
	var iron := Color(0.35, 0.34, 0.38)   ## 铁箍 / iron fittings
	var steel := Color(0.78, 0.80, 0.84)  ## 刃钢 / blade steel
	var edge := Color(0.88, 0.9, 0.93)    ## 亮锋 / bright edge
	# ===== 长杆 / long shaft
	_lathe(self, [
		[0.0, 0.0], [0.019, 0.0], [0.022, 0.6], [0.023, 1.8], [0.019, 2.43], [0.0, 2.43],
	], wood, Vector3(0, POLE_BOT, 0), Vector3.ZERO, 10, 0.05, 0.7)
	_grip(self, 0.03, 0.38, Vector3.ZERO)
	_torus(self, 0.025, 0.008, Vector3(0, 0.72, 0), iron, Vector3.ZERO, 0.8, 0.4)
	_torus(self, 0.025, 0.008, Vector3(0, -0.72, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 刃座 / socket
	_cyl(self, 0.028, 0.034, 0.2, Vector3(0, POLE_TOP - 0.09, 0), iron, Vector3.ZERO, 0.8, 0.4, 10)
	_torus(self, 0.034, 0.01, Vector3(0, POLE_TOP - 0.02, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 枪锋 / spear tip
	_taper_blade(self, 0.42, 0.045, 0.004, 0.016, steel, Vector3(0, POLE_TOP + 0.19, 0))
	# ===== 侧钩镰（+X 小弧上翘+亮边）/ small arc sickle hook on +X with lining
	_arc_band(self, 0.12, 0.018, 0.026, 72.0, steel, Vector3(0.06, POLE_TOP - 0.02, 0), Vector3(90, 0, -16), 8)
	_arc_band(self, 0.15, 0.014, 0.009, 72.0, edge, Vector3(0.06, POLE_TOP - 0.02, 0), Vector3(90, 0, -16), 8)
	# 钩座箍 / hook base collar
	_torus(self, 0.03, 0.009, Vector3(0.035, POLE_TOP - 0.1, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# 倒刺（钩下小锋）/ downward barb under the hook
	_taper_blade(self, 0.1, 0.022, 0.003, 0.01, steel, Vector3(0.09, POLE_TOP - 0.12, 0), Vector3(0, 0, 150))
	# ===== 红缨 / red tassels
	var red := Color(0.78, 0.1, 0.08)
	_torus(self, 0.032, 0.012, Vector3(0, POLE_TOP - 0.2, 0), red, Vector3.ZERO, 0.0, 0.95)
	for i in range(10):
		var ang := i / 10.0 * TAU
		var tp := _cap(self, 0.007, 0.19, Vector3(cos(ang) * 0.034, POLE_TOP - 0.31, sin(ang) * 0.034), red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(15))
	# ===== 杆末镦 / butt ferrule
	_lathe(self, [
		[0.0, -0.14], [0.017, -0.13], [0.026, -0.05], [0.02, -0.01], [0.0, -0.01],
	], iron, Vector3(0, POLE_BOT + 0.15, 0), Vector3.ZERO, 10, 0.8, 0.4)
