extends "res://assets/wp_base.gd"
## @id   wp_silver_spear
## @name 龙胆亮银枪 / Silver Spear
## @category weapon
## @tags 三国,长柄,枪,赵云,亮银,白缨
## @desc 赵云龙胆亮银枪：菱形锥刃银白枪头、素白缨、亮银杆描银箍。/ Zhao Yun's Silver Spear: diamond-tapered bright head, pure white tassel, polished silver shaft.
## @usage preload("res://assets/wp_silver_spear.gd").new()

const SHAFT_TOP := 1.6     ## 杆顶 / shaft top
const SHAFT_BOT := -1.36   ## 杆底 / shaft bottom

func _ready() -> void:
	var silver := Color(0.83, 0.85, 0.9)      ## 亮银 / bright silver
	var white := Color(0.93, 0.93, 0.96)      ## 白缨 / white tassel
	# ===== 亮银杆（旋转体，高金属低粗糙）/ bright silver shaft
	_lathe(self, [
		[0.0, 0.0], [0.016, 0.0], [0.02, 0.7], [0.021, 1.6],
		[0.017, 2.94], [0.0, 2.96],
	], silver, Vector3(0, SHAFT_BOT, 0), Vector3.ZERO, 10, 0.9, 0.2)
	# ===== 握把缠绳 / wrapped grip
	_grip(self, 0.029, 0.34, Vector3.ZERO)
	# 银箍 ×2 / silver collars
	_torus(self, 0.023, 0.008, Vector3(0, 0.58, 0), silver, Vector3.ZERO, 0.9, 0.2)
	_torus(self, 0.023, 0.008, Vector3(0, -0.58, 0), silver, Vector3.ZERO, 0.9, 0.2)
	# ===== 枪头座（旋转体束腰）/ spear neck socket
	_lathe(self, [
		[0.013, 0.0], [0.028, 0.04], [0.024, 0.1], [0.017, 0.13], [0.0, 0.13],
	], silver, Vector3(0, SHAFT_TOP + 0.02, 0), Vector3.ZERO, 12, 0.92, 0.18)
	_torus(self, 0.02, 0.008, Vector3(0, SHAFT_TOP + 0.15, 0), silver, Vector3.ZERO, 0.92, 0.18)
	# ===== 菱形锥刃枪头 / diamond tapered spearhead
	_taper_blade(self, 0.52, 0.05, 0.004, 0.022, white, Vector3(0, SHAFT_TOP + 0.42, 0))
	# 血槽 / fullers
	_box(self, Vector3(0.011, 0.36, 0.005), Vector3(0, SHAFT_TOP + 0.36, 0.012), Color(0.6, 0.63, 0.7))
	_box(self, Vector3(0.011, 0.36, 0.005), Vector3(0, SHAFT_TOP + 0.36, -0.012), Color(0.6, 0.63, 0.7))
	# ===== 素白缨 / pure white tassel below head
	_torus(self, 0.024, 0.01, Vector3(0, SHAFT_TOP - 0.06, 0), white, Vector3.ZERO, 0.0, 0.95)
	for i in range(9):
		var ang := i / 9.0 * TAU
		var tp := _cap(self, 0.006, 0.19, Vector3(cos(ang) * 0.03, SHAFT_TOP - 0.17, sin(ang) * 0.03), white, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(15))
	# ===== 杆末银镦 / silver butt cap
	_lathe(self, [
		[0.0, -0.1], [0.016, -0.09], [0.024, -0.03], [0.017, 0.01], [0.0, 0.01],
	], silver, Vector3(0, SHAFT_BOT + 0.1, 0), Vector3.ZERO, 10, 0.9, 0.2)
