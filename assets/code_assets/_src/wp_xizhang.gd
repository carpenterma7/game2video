extends "res://assets/wp_base.gd"
## @id   wp_xizhang
## @name 九环锡杖 / Nine-Ring Tin Staff
## @category weapon
## @tags 西游,唐僧,法器,九环锡杖,佛门,塔形宝顶
## @desc 九环锡杖：锡杆缠木握把、杖头竖立大环上串九枚垂挂小环、塔形宝顶托金色宝珠。The Nine-Ring Tin Staff: tin shaft with wooden grip, a large upright ring carrying nine dangling rings, topped by a pagoda finial with a golden pearl.
## @usage preload("res://assets/wp_xizhang.gd").new()

const TIN := Color(0.72, 0.73, 0.76)      ## 锡杆 / tin shaft
const WOOD := Color(0.32, 0.20, 0.12)     ## 木握把 / wood grip
const GOLD := Color(0.86, 0.66, 0.24)     ## 金饰 / gold trims

func _ready() -> void:
	## 中文：构建九环锡杖——锡杆 + 大环串九小环 + 塔形宝顶。
	## English: build the staff — tin shaft + big ring with nine small
	##          rings + pagoda-shaped finial.
	# —— 锡杆 / tin shaft ——
	_cyl(self, 0.023, 0.027, 2.2, Vector3(0, -0.1, 0), TIN, Vector3.ZERO, 0.7, 0.4, 12)
	# —— 木握把 / wooden grip ——
	_grip(self, 0.028, 0.3, Vector3(0, -0.15, 0))
	# —— 杆箍 ×2 / shaft rings ×2 ——
	_torus(self, 0.028, 0.007, Vector3(0, -0.7, 0), GOLD, Vector3.ZERO, 0.85, 0.3)
	_torus(self, 0.028, 0.007, Vector3(0, 0.5, 0), GOLD, Vector3.ZERO, 0.85, 0.3)
	# —— 杆尾鐏 / butt cap ——
	_cyl(self, 0.027, 0.016, 0.05, Vector3(0, -1.22, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 10)
	# ===== 大环 + 九小环 / big ring with nine small rings =====
	_torus(self, 0.11, 0.009, Vector3(0, 0.90, 0), GOLD, Vector3(90, 0, 0), 0.9, 0.28)
	for i in range(9):
		var a := TAU * i / 9.0 + 0.31
		var px := cos(a) * 0.11
		var py := 0.90 + sin(a) * 0.11
		_torus(self, 0.026, 0.007, Vector3(px, py, 0), GOLD, Vector3(90, 0, 0), 0.9, 0.3)
	# ===== 塔形宝顶 / pagoda finial =====
	var pts: Array = [
		[0.02, 0.99], [0.05, 1.0], [0.052, 1.04], [0.028, 1.06],
		[0.028, 1.12], [0.045, 1.14], [0.045, 1.17], [0.02, 1.19],
		[0.03, 1.23], [0.012, 1.26],
	]
	_lathe(self, pts, GOLD, Vector3.ZERO, Vector3.ZERO, 12, 0.9, 0.3)
	# 塔尖宝珠（发光）/ glowing pearl on top
	var pearl := _sph(self, 0.028, Vector3(0, 1.29, 0), Color(0.95, 0.86, 0.55), Vector3.ONE, 0.1, 0.3)
	pearl.material_override = _glow(Color(1.0, 0.88, 0.5))
	# 宝珠光圈 / halo ring
	var halo := _torus(self, 0.033, 0.005, Vector3(0, 1.29, 0), Color(1.0, 0.9, 0.6), Vector3(90, 0, 0))
	halo.material_override = _glow(Color(1.0, 0.92, 0.6))
