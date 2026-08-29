extends "res://assets/wp_base.gd"
## @id   wp_double_halberd
## @name 双铁戟 / Twin Iron Halberds
## @category weapon
## @tags 三国,短柄,戟,双持,典韦,钩镰,halberd,dual wield
## @desc 双铁戟单件：短铁杆直刃枪锋，一侧小弧侧钩，另一侧月牙刺，镦末铁球；双持时 load 两次各 new() 一件。/ One of the twin iron halberds: short iron staff with a straight spear top, a small arc side hook and a crescent prong on the other side; load twice and new() twice for dual wielding.
## @usage var h := load("res://assets/wp_double_halberd.gd").new(); weapon_anchor.add_child(h)

func _ready() -> void:
	var iron := Color(0.35, 0.34, 0.38)     ## 黑铁 / dark iron
	var dark := Color(0.28, 0.27, 0.30)     ## 杆色 / staff color
	var steel := Color(0.78, 0.80, 0.84)    ## 刃钢 / blade steel
	var edge := Color(0.88, 0.90, 0.93)     ## 亮锋 / bright edge
	# ===== 短杆（旋转体）/ short staff
	_lathe(self, [
		[0.0, 0.0], [0.017, 0.0], [0.02, 0.3], [0.019, 0.9], [0.016, 1.18], [0.0, 1.18],
	], dark, Vector3(0, -0.44, 0), Vector3.ZERO, 10, 0.55, 0.5)
	# ===== 握把与铁箍 / grip and iron collars
	_grip(self, 0.03, 0.3, Vector3.ZERO)
	_torus(self, 0.024, 0.008, Vector3(0, 0.42, 0), iron, Vector3.ZERO, 0.8, 0.4)
	_torus(self, 0.024, 0.008, Vector3(0, -0.4, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 镦末铁球与倒锋 / pommel ball and downward spike
	_sph(self, 0.045, Vector3(0, -0.52, 0), iron, Vector3.ONE, 0.8, 0.4)
	_taper_blade(self, 0.1, 0.03, 0.003, 0.014, steel, Vector3(0, -0.63, 0), Vector3(180, 0, 0))
	# ===== 刃座 / blade socket
	_cyl(self, 0.026, 0.032, 0.16, Vector3(0, 0.74, 0), iron, Vector3.ZERO, 0.8, 0.4, 10)
	_torus(self, 0.03, 0.009, Vector3(0, 0.8, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 主枪锋（直刃）/ main straight spear tip
	_taper_blade(self, 0.34, 0.05, 0.004, 0.018, steel, Vector3(0, 1.02, 0))
	# ===== 侧钩（+X 小弧上翘）/ small arc side hook on +X
	_arc_band(self, 0.11, 0.02, 0.03, 70.0, steel, Vector3(0.05, 0.72, 0), Vector3(90, 0, -18), 8)
	_arc_band(self, 0.14, 0.016, 0.01, 70.0, edge, Vector3(0.05, 0.72, 0), Vector3(90, 0, -18), 8)
	_torus(self, 0.028, 0.009, Vector3(0.03, 0.66, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 月牙刺（-X 弧刃）/ crescent prong on -X
	_arc_band(self, 0.09, 0.018, 0.032, 150.0, steel, Vector3(-0.04, 0.7, 0), Vector3(90, 180, 0), 10)
	_arc_band(self, 0.118, 0.014, 0.008, 150.0, edge, Vector3(-0.04, 0.7, 0), Vector3(90, 180, 0), 10)
	# 戟鼻小锋（月牙外伸尖刺）/ small nose spike off the crescent
	_taper_blade(self, 0.12, 0.024, 0.003, 0.012, steel, Vector3(-0.18, 0.7, 0), Vector3(0, 0, 90))
