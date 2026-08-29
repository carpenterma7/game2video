extends "res://assets/wp_base.gd"
## @id   wp_iron_rod
## @name 混铁棍 / Mixed-Iron Rod
## @category weapon
## @tags 西游,神兵,混铁棍,乌铁,铁箍,铜箍,棍
## @desc 混铁棍：乌铁粗棍多段圆柱拼接、通体铁箍环阵、两端铜箍包头、中段缠绳握把，厚重朴实无华。/ The Mixed-Iron Rod: thick dark-iron shaft built from cylinder segments banded by an array of iron hoops, copper caps on both ends and a rope-wrapped mid grip — heavy and unadorned.
## @usage preload("res://assets/wp_iron_rod.gd").new()

const IRON := Color(0.17, 0.16, 0.18)       ## 乌铁棍身 / dark wrought iron
const IRON_DARK := Color(0.11, 0.10, 0.12)  ## 铁箍暗面 / dark iron hoops
const COPPER := Color(0.62, 0.34, 0.16)     ## 铜箍包头 / copper caps

func _ready() -> void:
	## 中文：构建混铁棍——三段乌铁圆柱拼棍（中段略细供缠绳），
	##      沿身布铁箍环阵，两端铜箍包头加唇环，原点在中段握把中点。
	## English: build the rod — three dark-iron cylinder segments (middle one
	##          slimmer for the wrap), an array of iron hoops along the shaft,
	##          copper caps with lip bands on both ends; origin at the mid grip.
	var r := 0.040  # 棍半径 / rod radius
	# ===== 三段棍身 / three shaft segments
	_cyl(self, r, r, 0.53, Vector3(0, -0.525, 0), IRON, Vector3.ZERO, 0.55, 0.5, 14)
	_cyl(self, 0.037, 0.037, 0.52, Vector3(0, 0, 0), IRON, Vector3.ZERO, 0.55, 0.5, 14)
	_cyl(self, r, r, 0.53, Vector3(0, 0.525, 0), IRON, Vector3.ZERO, 0.55, 0.5, 14)
	# ===== 中段缠绳握把（原点）/ rope-wrapped grip at origin
	_grip(self, 0.039, 0.34, Vector3.ZERO)
	# ===== 铁箍环阵（节缝与两侧对称）/ iron hoop array along the shaft
	for yy: float in [-0.68, -0.50, -0.26, 0.26, 0.50, 0.68]:
		_torus(self, 0.037, 0.011, Vector3(0, yy, 0), IRON_DARK, Vector3.ZERO, 0.6, 0.45)
	# ===== 两端铜箍包头 / copper caps on both ends
	for side: float in [-1.0, 1.0]:
		var e: float = side * 0.90  # 端面 y / end face y
		var pts: Array = [
			[0.043, e - side * 0.125], [0.052, e - side * 0.100],
			[0.050, e - side * 0.055], [0.034, e - side * 0.028],
			[0.030, e - side * 0.004], [0.0, e],
		]
		if side < 0.0:
			pts.reverse()
		_lathe(self, pts, COPPER, Vector3.ZERO, Vector3.ZERO, 14, 0.9, 0.32)
		# 铜箍唇环 / copper lip band below the cap
		_torus(self, 0.041, 0.009, Vector3(0, e - side * 0.138, 0), COPPER, Vector3.ZERO, 0.9, 0.32)
