extends "res://assets/wp_base.gd"
## @id   wp_jingu_bang
## @name 金箍棒 / Golden-Hooped Rod
## @category weapon
## @tags 西游,孙悟空,神兵,如意金箍棒,金箍,乌铁
## @desc 如意金箍棒：乌铁棒身、两端各两道鎏金凸箍与锥形鎏金帽、箍间凹槽、通体微光；stretch 可如意缩放棒长。The As-You-Will rod: dark iron shaft, twin gilded hoops and tapered caps on each end, grooves between hoops, faint golden glow; stretch scales the length.
## @usage preload("res://assets/wp_jingu_bang.gd").new()

@export var stretch := 1.0  ## 棒长缩放（如意变化）/ rod length scale (as-you-wish)

const IRON := Color(0.16, 0.15, 0.19)      ## 乌铁棒身 / dark iron shaft
const GOLD := Color(0.87, 0.67, 0.23)      ## 鎏金 / gilded gold
const GOLD_DIM := Color(0.60, 0.44, 0.15)  ## 暗金凹槽 / dim gold groove

func _ready() -> void:
	## 中文：构建金箍棒——乌铁棒身 + 两端对称鎏金帽/金箍凸环/凹槽 + 微光。
	## English: build the cudgel — dark iron shaft + symmetric gilded caps,
	##          raised gold hoops and grooves at both ends + faint glow.
	var L := 1.9 * stretch                 # 全长 / total length
	var r := 0.034                          # 棒半径 / rod radius
	# —— 乌铁棒身 / dark iron shaft ——
	_cyl(self, r, r, L - 0.34, Vector3(0, 0, 0), IRON, Vector3.ZERO, 0.6, 0.38, 16)
	# —— 中央缠绳握把（双手持中）/ wrapped grip at the middle ——
	_grip(self, r * 0.95, 0.26, Vector3(0, 0, 0))
	# —— 两端对称帽箍 / symmetric end caps & hoops ——
	for side in [-1.0, 1.0]:
		var e: float = side * L * 0.5      # 端面 y / end face y
		# 鎏金锥帽（旋转体，保持 y 递增使法线朝外）/ gilded tapered cap
		var pts: Array = [
			[0.0, e], [0.026, e - side * 0.022], [r + 0.013, e - side * 0.055],
			[r + 0.013, e - side * 0.125], [r * 0.66, e - side * 0.16],
		]
		if side < 0.0:
			pts.reverse()
		_lathe(self, pts, GOLD, Vector3.ZERO, Vector3.ZERO, 14, 0.9, 0.26)
		# 金箍凸环 ×2 / raised gold hoops ×2
		for k in range(2):
			_torus(self, r + 0.004, 0.013, Vector3(0, e - side * (0.075 + k * 0.05), 0),
				GOLD, Vector3.ZERO, 0.92, 0.24)
		# 箍间凹槽 / groove between hoops
		_torus(self, r - 0.004, 0.007, Vector3(0, e - side * 0.10, 0),
			GOLD_DIM, Vector3.ZERO, 0.5, 0.55)
		# 端面微光环 / faint glow ring on the end face
		var g := _torus(self, 0.007, 0.008, Vector3(0, e - side * 0.163, 0),
			GOLD, Vector3(90, 0, 0), 0.9, 0.3)
		g.material_override = _glow(Color(1.0, 0.83, 0.38))
	# —— 棒身中央微光金线 / faint glowing gold core line ——
	var line := _cyl(self, r * 0.42, r * 0.42, L * 0.52, Vector3(0, 0, 0),
		GOLD_DIM, Vector3.ZERO, 0.9, 0.3, 8)
	line.material_override = _glow(Color(0.92, 0.74, 0.32))
	line.transparency = 0.62
