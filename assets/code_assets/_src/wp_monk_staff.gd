extends "res://assets/wp_base.gd"
## @id   wp_monk_staff
## @name 降妖宝杖 / Demon-Subduing Treasure Staff
## @category weapon
## @tags 西游,沙僧,神兵,降妖宝杖,月牙铲,宝珠
## @desc 降妖宝杖：一头月牙铲（双弧刃带中尖）、另一端发光宝珠配莲座，乌木杆铜箍缠绳。The Demon-Subduing Staff: crescent spade (double arc blade with mid spike) on one end, a glowing pearl in a lotus seat on the other, dark wood shaft with bronze rings and wrapped grip.
## @usage preload("res://assets/wp_monk_staff.gd").new()

const EBONY := Color(0.16, 0.10, 0.07)    ## 乌木杆 / ebony shaft
const BRONZE := Color(0.62, 0.45, 0.24)   ## 铜箍 / bronze rings
const BLADE := Color(0.70, 0.72, 0.76)    ## 铲刃钢 / spade steel

func _ready() -> void:
	## 中文：构建降妖宝杖——乌木杆 + 月牙铲端 + 宝珠端。
	## English: build the staff — ebony shaft + crescent spade end + pearl end.
	# —— 乌木杆 / ebony shaft ——
	_cyl(self, 0.025, 0.03, 2.2, Vector3(0, 0.05, 0), EBONY, Vector3.ZERO, 0.0, 0.72, 12)
	# —— 缠绳握把 / wrapped grip ——
	_grip(self, 0.029, 0.3, Vector3(0, 0.0, 0))
	# —— 铜箍 ×2 / bronze rings ×2 ——
	_torus(self, 0.031, 0.008, Vector3(0, -0.55, 0), BRONZE, Vector3.ZERO, 0.8, 0.4)
	_torus(self, 0.031, 0.008, Vector3(0, 0.6, 0), BRONZE, Vector3.ZERO, 0.8, 0.4)
	# ===== 月牙铲端（+Y）/ crescent spade end =====
	# 铲座 / spade collar
	_cyl(self, 0.048, 0.026, 0.09, Vector3(0, 1.06, 0), BRONZE, Vector3.ZERO, 0.8, 0.35, 12)
	# 外月牙弧刃（开口向下）/ outer crescent arc (opening downward)
	_arc_band(self, 0.16, 0.055, 0.012, 150.0, BLADE, Vector3(0, 1.10, 0), Vector3(90, 0, 90))
	# 内月牙弧刃（贴衬成厚度）/ inner crescent arc (adds thickness)
	_arc_band(self, 0.115, 0.05, 0.008, 130.0, Color(0.55, 0.58, 0.63), Vector3(0, 1.13, 0), Vector3(90, 0, 90))
	# 铲心中尖 / mid spike of the spade
	_taper_blade(self, 0.18, 0.03, 0.002, 0.009, BLADE, Vector3(0, 1.17, 0))
	# ===== 宝珠端（-Y）/ treasure pearl end =====
	# 莲座托（锥台）/ lotus pedestal
	_cyl(self, 0.02, 0.05, 0.08, Vector3(0, -1.02, 0), BRONZE, Vector3(180, 0, 0), 0.8, 0.35, 10)
	# 发光宝珠 / glowing pearl
	var pearl := _sph(self, 0.05, Vector3(0, -1.09, 0), Color(0.95, 0.88, 0.62), Vector3.ONE, 0.1, 0.3)
	pearl.material_override = _glow(Color(1.0, 0.9, 0.55))
	# 宝珠光圈 / halo ring around the pearl
	var halo := _torus(self, 0.06, 0.006, Vector3(0, -1.09, 0), Color(1.0, 0.9, 0.6), Vector3(90, 0, 0))
	halo.material_override = _glow(Color(1.0, 0.92, 0.6))
