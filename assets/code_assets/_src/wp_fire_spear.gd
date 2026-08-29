extends "res://assets/wp_base.gd"
## @id   wp_fire_spear
## @name 火尖枪 / Fire-Tipped Spear
## @category weapon
## @tags 西游,哪吒,红孩儿,神兵,火尖枪,火焰纹,红缨
## @desc 火尖枪：鎏金枪杆、四棱锥形枪尖根侧三片橙红发光火焰纹、缨座下红缨球阵与垂带。The Fire-Tipped Spear: gilded shaft, four-sided tapered tip with three glowing flame-pattern blades at its root, red tassel ball cluster and ribbons below the collar.
## @usage preload("res://assets/wp_fire_spear.gd").new()

const GOLD_POLE := Color(0.82, 0.62, 0.20)  ## 鎏金杆 / gilded pole
const GOLD := Color(0.87, 0.68, 0.25)       ## 金饰 / gold trims
const BLADE := Color(0.72, 0.74, 0.78)      ## 枪尖钢 / spear steel
const RED := Color(0.75, 0.14, 0.10)        ## 红缨 / red tassel

func _ready() -> void:
	## 中文：构建火尖枪——鎏金杆 + 枪尖 + 火焰纹 + 红缨。
	## English: build the spear — gilded pole + tip + flame pattern + tassel.
	# —— 鎏金枪杆 / gilded pole ——
	_cyl(self, 0.023, 0.027, 1.8, Vector3(0, 0.15, 0), GOLD_POLE, Vector3.ZERO, 0.85, 0.32, 12)
	# —— 缠绳握把 / wrapped grip ——
	_grip(self, 0.027, 0.32, Vector3(0, -0.25, 0))
	# —— 杆箍 / shaft ring ——
	_torus(self, 0.028, 0.006, Vector3(0, -0.48, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
	# —— 杆尾鐏 / butt cap ——
	_cyl(self, 0.027, 0.014, 0.09, Vector3(0, -0.75, 0), GOLD, Vector3(180, 0, 0), 0.85, 0.3, 10)
	# —— 缨座 / tassel collar ——
	_cyl(self, 0.035, 0.02, 0.06, Vector3(0, 0.98, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 12)
	# —— 红缨球阵 ×7 / red tassel balls ×7 ——
	for i in range(7):
		var a := TAU * i / 7.0
		_sph(self, 0.024, Vector3(cos(a) * 0.05, 0.93 + sin(a) * 0.02, sin(a) * 0.05),
			RED, Vector3(1.0, 1.6, 1.0), 0.0, 0.85)
	# —— 缨带 ×2 / tassel ribbons ×2 ——
	_box(self, Vector3(0.014, 0.09, 0.003), Vector3(-0.03, 0.885, 0), RED, Vector3(0, 0, -14))
	_box(self, Vector3(0.014, 0.09, 0.003), Vector3(0.03, 0.885, 0), RED, Vector3(0, 0, 14))
	# —— 四棱枪尖 / four-sided tapered tip ——
	_taper_blade(self, 0.30, 0.048, 0.004, 0.011, BLADE, Vector3(0, 1.19, 0))
	# —— 火焰纹 ×3（橙红发光羽片）/ flame pattern ×3 (glowing blades) ——
	for k in range(3):
		var pv := Node3D.new()
		pv.position = Vector3(0, 1.02, 0)
		pv.rotation_degrees = Vector3(0, 0, -35.0 + k * 35.0)
		add_child(pv)
		var flame := _taper_blade(pv, 0.15, 0.018, 0.001, 0.004,
			Color(1.0, 0.45, 0.12), Vector3(0, 0.06, 0))
		flame.material_override = _glow(Color(1.0, 0.42, 0.10))
