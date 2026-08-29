extends "res://assets/wp_base.gd"
## @id   wp_sevenstar_sword
## @name 七星宝刀 / Seven-Star Sword
## @category weapon
## @tags 三国,短兵,剑,曹操,宝石,鎏金
## @desc 曹操七星宝刀：短剑刀身嵌七颗微光宝石（北斗排列），鎏金柄首。/ Cao Cao's Seven-Star Sword: short blade inlaid with seven faintly glowing gems in the Big Dipper pattern, gilded hilt.
## @usage preload("res://assets/wp_sevenstar_sword.gd").new()

## 北斗七星位（刀面局部 x/y）/ Big Dipper gem layout on blade face (x/y)
const STARS := [
	[-0.008, 0.20], [0.011, 0.26], [-0.006, 0.33], [0.013, 0.40],
	[-0.002, 0.47], [-0.015, 0.55], [-0.004, 0.63],
]

func _ready() -> void:
	var gold := Color(0.86, 0.68, 0.22)        ## 鎏金 / gilt gold
	var steel := Color(0.8, 0.82, 0.87)        ## 刃钢 / steel
	# ===== 短剑刃 / short blade
	_taper_blade(self, 0.62, 0.046, 0.005, 0.015, steel, Vector3(0, 0.47, 0))
	# 中脊血槽 / central fuller
	_box(self, Vector3(0.011, 0.44, 0.004), Vector3(0, 0.46, 0.01), Color(0.5, 0.52, 0.58))
	_box(self, Vector3(0.011, 0.44, 0.004), Vector3(0, 0.46, -0.01), Color(0.5, 0.52, 0.58))
	# ===== 七颗宝石（微发光）/ seven faintly glowing gems
	var gem_col := Color(0.62, 0.95, 0.88)
	for st in STARS:
		var g := _sph(self, 0.008, Vector3(st[0], st[1], 0.014), gem_col)
		g.material_override = _glow(gem_col)
	# ===== 鎏金护手（梁+双翼）/ gilded guard with wings
	_box(self, Vector3(0.15, 0.016, 0.036), Vector3(0, 0.14, 0), gold, Vector3.ZERO, 0.9, 0.28)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.06, 0.012, 0.024), Vector3(side * 0.09, 0.165, 0), gold, Vector3(0, 0, -side * 24), 0.9, 0.28)
		_sph(self, 0.008, Vector3(side * 0.117, 0.185, 0), gold, Vector3.ONE, 0.9, 0.28)
	# ===== 鎏金柄（杆+三道环）/ gilded grip with three rings
	_cyl(self, 0.02, 0.022, 0.2, Vector3(0, 0.02, 0), gold, Vector3.ZERO, 0.9, 0.28, 10)
	for i in range(3):
		_torus(self, 0.02, 0.007, Vector3(0, -0.05 + i * 0.07, 0), Color(0.72, 0.55, 0.16), Vector3.ZERO, 0.9, 0.28)
	# ===== 柄首（金球+红宝）/ pommel: gold orb + red gem
	_sph(self, 0.023, Vector3(0, -0.095, 0), gold, Vector3.ONE, 0.9, 0.28)
	var pg := _sph(self, 0.009, Vector3(0, -0.095, 0.02), Color(0.85, 0.15, 0.12))
	pg.material_override = _glow(Color(0.85, 0.15, 0.12))
	# 柄首短穗 / short pommel tassel
	for j in range(4):
		var off := (j - 1.5) * 0.01
		_cap(self, 0.004, 0.1, Vector3(off * 0.5, -0.16, off), Color(0.7, 0.1, 0.08), Vector3.ZERO, 0.0, 0.95)
