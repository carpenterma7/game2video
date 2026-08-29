extends "res://assets/wp_base.gd"
## @id   wp_horse_lance
## @name 马槊 / Horse Lance
## @category weapon
## @tags 三国,长柄,槊,破甲,菱刃,horse lance
## @desc 破甲马槊：两米九硬木长杆、窄长菱刃起脊衬亮边、皮条缠杆、镦末铁纂。/ Armor-piercing horse lance: 2.9m hardwood shaft, long narrow ridged diamond blade with bright edge strips, leather-bound grip and an iron butt spike.
## @usage preload("res://assets/wp_horse_lance.gd").new()

const POLE_TOP := 1.53  ## 杆顶 / shaft top
const POLE_BOT := -1.35 ## 杆底 / shaft bottom

func _ready() -> void:
	var wood := Color(0.44, 0.19, 0.1)    ## 漆杆 / lacquered wood
	var iron := Color(0.36, 0.35, 0.39)   ## 铁箍 / iron fittings
	var steel := Color(0.78, 0.80, 0.85)  ## 槊刃 / lance steel
	var leather := Color(0.32, 0.2, 0.11) ## 皮条 / leather straps
	# ===== 长杆（旋转体）/ long shaft
	_lathe(self, [
		[0.0, 0.0], [0.02, 0.0], [0.023, 0.5], [0.024, 2.2], [0.018, 2.88], [0.0, 2.88],
	], wood, Vector3(0, POLE_BOT, 0), Vector3.ZERO, 10, 0.05, 0.7)
	_grip(self, 0.031, 0.42, Vector3.ZERO)
	# 皮条缠杆 / leather straps beside the grip
	_torus(self, 0.03, 0.009, Vector3(0, 0.26, 0), leather, Vector3.ZERO, 0.0, 0.95)
	_torus(self, 0.03, 0.009, Vector3(0, -0.26, 0), leather, Vector3.ZERO, 0.0, 0.95)
	# 杆中铜箍 ×2 / mid-shaft collars
	_torus(self, 0.025, 0.008, Vector3(0, 0.78, 0), iron, Vector3.ZERO, 0.8, 0.4)
	_torus(self, 0.025, 0.008, Vector3(0, -0.78, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 刃座 / blade socket
	_cyl(self, 0.026, 0.032, 0.18, Vector3(0, POLE_TOP - 0.08, 0), iron, Vector3.ZERO, 0.8, 0.4, 10)
	_torus(self, 0.032, 0.01, Vector3(0, POLE_TOP - 0.01, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 窄长菱刃（起脊锥锋）/ long narrow ridged diamond blade
	_taper_blade(self, 0.55, 0.05, 0.004, 0.024, steel, Vector3(0, POLE_TOP + 0.3, 0))
	# 刃面亮边 ×2 / bright edge strips on both faces
	_box(self, Vector3(0.004, 0.44, 0.012), Vector3(0.019, POLE_TOP + 0.26, 0), Color(0.88, 0.9, 0.93))
	_box(self, Vector3(0.004, 0.44, 0.012), Vector3(-0.019, POLE_TOP + 0.26, 0), Color(0.88, 0.9, 0.93))
	# 刃根箍 / blade root collar
	_cyl(self, 0.02, 0.024, 0.04, Vector3(0, POLE_TOP + 0.03, 0), iron, Vector3.ZERO, 0.8, 0.4, 10)
	# ===== 红缨 / red tassel
	var red := Color(0.78, 0.1, 0.08)
	_torus(self, 0.03, 0.011, Vector3(0, POLE_TOP - 0.18, 0), red, Vector3.ZERO, 0.0, 0.95)
	for i in range(8):
		var ang := i / 8.0 * TAU
		var tp := _cap(self, 0.006, 0.18, Vector3(cos(ang) * 0.032, POLE_TOP - 0.28, sin(ang) * 0.032), red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(14))
	# ===== 槊纂（镦末铁尖）/ iron butt spike
	_lathe(self, [
		[0.0, -0.16], [0.017, -0.15], [0.026, -0.06], [0.014, 0.0], [0.0, 0.0],
	], iron, Vector3(0, POLE_BOT + 0.16, 0), Vector3.ZERO, 10, 0.8, 0.4)
