extends "res://assets/wp_base.gd"
## @id   wp_trident_blade
## @name 三尖两刃刀 / Three-Pointed Double-Edged Saber
## @category weapon
## @tags 西游,二郎神,神兵,三尖两刃刀,分刃,红缨
## @desc 三尖两刃刀：中央四棱主刃带中脊，两侧对称弧形分刃各配翼尖，金杆护手红缨。The Three-Pointed Saber: central four-sided blade with mid ridge, symmetric arc wings with tip spikes on both sides, golden shaft with guard and red tassel.
## @usage preload("res://assets/wp_trident_blade.gd").new()

const GOLD_POLE := Color(0.83, 0.64, 0.22)  ## 金杆 / golden pole
const GOLD := Color(0.88, 0.7, 0.28)       ## 金饰 / gold trims
const BLADE := Color(0.74, 0.76, 0.80)     ## 刃钢 / blade steel
const RED := Color(0.74, 0.13, 0.09)       ## 红缨 / red tassel

func _ready() -> void:
	## 中文：构建三尖两刃刀——金杆 + 主刃 + 双弧分刃 + 红缨。
	## English: build the saber — golden pole + main blade + twin arc
	##          wings + red tassel.
	# —— 金杆 / golden pole ——
	_cyl(self, 0.027, 0.032, 2.1, Vector3(0, 0.15, 0), GOLD_POLE, Vector3.ZERO, 0.85, 0.3, 12)
	# —— 缠绳握把 / wrapped grip ——
	_grip(self, 0.031, 0.3, Vector3(0, -0.2, 0))
	# —— 杆箍 ×2 / shaft rings ×2 ——
	_torus(self, 0.033, 0.006, Vector3(0, -0.55, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
	_torus(self, 0.033, 0.006, Vector3(0, 0.35, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
	# —— 杆尾鐏 / butt cap ——
	_cyl(self, 0.032, 0.015, 0.09, Vector3(0, -0.9, 0), GOLD, Vector3(180, 0, 0), 0.85, 0.3, 10)
	# —— 护手盘 / guard disc ——
	_cyl(self, 0.055, 0.02, 0.05, Vector3(0, 0.75, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 12)
	# ===== 中央主刃 + 中脊 / central blade + mid ridge =====
	_taper_blade(self, 0.52, 0.075, 0.006, 0.017, BLADE, Vector3(0, 1.0, 0))
	_box(self, Vector3(0.009, 0.46, 0.012), Vector3(0, 1.0, 0), Color(0.85, 0.7, 0.35), Vector3.ZERO, 0.9, 0.3)
	# ===== 两侧对称弧形分刃 / symmetric arc side-blades =====
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(0, 0.80, 0)
		wing.rotation_degrees = Vector3(0, 0, side * 65.0)
		add_child(wing)
		_arc_band(wing, 0.17, 0.034, 0.012, 95.0, BLADE, Vector3.ZERO, Vector3(90, 0, 0))
		_taper_blade(wing, 0.1, 0.02, 0.001, 0.005, BLADE, Vector3(0.11, 0.12, 0))
	# ===== 红缨 / red tassel =====
	_cyl(self, 0.033, 0.02, 0.05, Vector3(0, 0.70, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 10)
	for i in range(6):
		var a := TAU * i / 6.0
		_sph(self, 0.023, Vector3(cos(a) * 0.048, 0.655 + sin(a) * 0.018, sin(a) * 0.048),
			RED, Vector3(1.0, 1.6, 1.0), 0.0, 0.85)
	_box(self, Vector3(0.013, 0.08, 0.003), Vector3(-0.028, 0.61, 0), RED, Vector3(0, 0, -14))
	_box(self, Vector3(0.013, 0.08, 0.003), Vector3(0.028, 0.61, 0), RED, Vector3(0, 0, 14))
