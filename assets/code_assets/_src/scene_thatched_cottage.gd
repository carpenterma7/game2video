extends "res://assets/scene_base.gd"
## @id   scene_thatched_cottage
## @name 草庐柴门 / Thatched Cottage
## @category scene
## @tags scene,cottage,thatch,fence,vegetable,场景,茅庐,草屋,篱笆,柴门,菜畦
## @desc 厚草束多层坡顶（棕黄相间）+土墙木门+竹篱笆院+柴门+三畦菜地+踏石小径，静景无动态。
## @usage preload("res://assets/scene_thatched_cottage.gd").new()

const EARTH := Color(0.50, 0.42, 0.30)
const WOOD := Color(0.42, 0.30, 0.18)
const WOOD_D := Color(0.32, 0.22, 0.13)
const STRAW_A := Color(0.62, 0.50, 0.28)
const STRAW_B := Color(0.54, 0.43, 0.23)
const STRAW_C := Color(0.58, 0.47, 0.25)

func _ready() -> void:
	## 中文：庐体、草顶、院落、柴门与菜畦 / cottage body, thatch roof, yard, wicker gate & vegetable beds
	## English: cottage body, thatch roof, yard, wicker gate & vegetable beds
	_ground(self, 20.0, 17.0, Color(0.34, 0.36, 0.26))
	_build_body()
	_build_roof()
	_build_yard()
	# 中文：踏石小径 / stepping-stone path
	for si in range(5):
		var st := _cyl(self, 0.3, 0.32, 0.07, Vector3(_hash_noise(si * 13, 1) * 0.4, 0.04, 6.4 - si * 0.95),
			Color(0.52, 0.50, 0.46), Vector3.ZERO, 0.0, 0.9, 9)
		st.rotation_degrees.y = _hash_noise(si * 17, 2) * 90.0
	# 中文：檐下一口陶缸 / a pottery vat under the eaves
	_sph(self, 0.3, Vector3(2.9, 0.32, 1.3), Color(0.55, 0.32, 0.22), Vector3(1.0, 1.1, 1.0))
	_cyl(self, 0.12, 0.16, 0.16, Vector3(2.9, 0.72, 1.3), Color(0.48, 0.28, 0.20))

func _build_body() -> void:
	## 中文：台基+土墙+木门+小窗 / stone plinth, earth walls, timber door & small window
	## English: stone plinth, earth walls, timber door & small window
	_box(self, Vector3(7.2, 0.3, 4.8), Vector3(0, 0.15, 0), Color(0.44, 0.42, 0.38))
	# 中文：三面实墙+前墙留门洞 / three solid walls & front wall with a doorway
	_box(self, Vector3(6.6, 2.2, 0.25), Vector3(0, 1.4, -2.05), EARTH)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.25, 2.2, 4.2), Vector3(side * 3.3, 1.4, 0), EARTH)
		_box(self, Vector3(1.9, 2.2, 0.25), Vector3(side * 2.3, 1.4, 2.05), EARTH)
	_box(self, Vector3(2.8, 0.45, 0.25), Vector3(0, 2.32, 2.05), WOOD_D)
	# 中文：木门（枢轴半启）/ timber door, ajar on a hinge
	var hp := Node3D.new()
	hp.position = Vector3(-0.85, 0, 2.1)
	hp.rotation_degrees.y = -28.0
	add_child(hp)
	_box(hp, Vector3(1.55, 1.95, 0.09), Vector3(0.78, 1.08, 0), WOOD, Vector3(0, 0, 1.5))
	_box(hp, Vector3(1.4, 0.14, 0.05), Vector3(0.78, 1.6, 0.06), WOOD_D)
	_box(hp, Vector3(1.4, 0.14, 0.05), Vector3(0.78, 0.6, 0.06), WOOD_D)
	# 中文：小窗黑洞 / small dark window hole
	_box(self, Vector3(0.55, 0.55, 0.06), Vector3(-2.3, 1.7, 2.19), Color(0.06, 0.05, 0.04))
	_box(self, Vector3(0.65, 0.06, 0.08), Vector3(-2.3, 1.45, 2.19), WOOD_D)
	_box(self, Vector3(0.65, 0.06, 0.08), Vector3(-2.3, 1.95, 2.19), WOOD_D)

func _build_roof() -> void:
	## 中文：两坡草顶——底板+三行草束×两坡+脊草+脊杆 / twin thatch slopes, ridge bundles & ridge pole
	## English: twin thatch slopes, ridge bundles & ridge pole
	for side in [-1.0, 1.0]:
		var slope := Node3D.new()
		slope.position = Vector3(0, 3.35, 0)
		slope.rotation_degrees.x = side * 33.0
		add_child(slope)
		_box(slope, Vector3(7.8, 0.1, 3.3), Vector3(0, -0.1, 1.5), WOOD_D)
		# 中文：三行九束厚草，色相错落 / three rows × three bundles, varied straw tones
		for row in range(3):
			for bi in range(3):
				var off := Vector3(-2.55 + bi * 2.55 + _hash_noise(row * 7 + bi, 1) * 0.3, -0.12, 0.35 + row * 0.85)
				var col := STRAW_A if (row + bi) % 3 == 0 else (STRAW_B if (row + bi) % 3 == 1 else STRAW_C)
				_box(slope, Vector3(2.4, 0.16, 0.72), off, col,
					Vector3(_hash_noise(row * 11 + bi, 2) * 6.0, 0, _hash_noise(row * 11 + bi, 3) * 8.0))
	# 中文：脊上五束压顶草+圆脊杆 / five ridge cap bundles & a round ridge pole
	for bi in range(5):
		_box(self, Vector3(1.55, 0.18, 0.6), Vector3(-3.1 + bi * 1.55, 3.6, 0), STRAW_C,
			Vector3(0, 0, 6.0 if bi % 2 == 0 else -6.0))
	_cyl(self, 0.06, 0.06, 7.6, Vector3(0, 3.74, 0), WOOD_D, Vector3(0, 0, 90.0))

func _build_yard() -> void:
	## 中文：竹篱笆前院+柴门+三畦菜 / bamboo fence yard, wicker gate & three vegetable beds
	## English: bamboo fence yard, wicker gate & three vegetable beds
	var bamboo := Color(0.62, 0.55, 0.35)
	# 中文：前篱两段（中留门道）+侧篱各三根 / two front fence runs with a gate gap, plus side stubs
	for seg in range(2):
		var x0 := -7.0 + seg * 8.0
		var len := 6.0
		for pi in range(6):
			var px := x0 + 0.5 + pi * 1.1
			_cyl(self, 0.035, 0.04, 1.05, Vector3(px, 0.52, 7.0), bamboo, Vector3.ZERO, 0.0, 0.85, 5)
		for rz in [0.45, 0.85]:
			_cyl(self, 0.02, 0.02, len, Vector3(x0 + len * 0.5, rz, 7.0), bamboo, Vector3(0, 0, 90.0))
	for side in [-1.0, 1.0]:
		for pi in range(3):
			_cyl(self, 0.035, 0.04, 1.05, Vector3(side * 7.0, 0.52, 4.0 + pi * 1.2), bamboo,
				Vector3.ZERO, 0.0, 0.85, 5)
		_cyl(self, 0.02, 0.02, 3.0, Vector3(side * 7.0, 0.65, 5.2), bamboo, Vector3(90.0, 0, 0))
	# 中文：柴门——双柱+横梁+斜编柴枝 / wicker gate — twin posts, crossbar & woven twigs
	for side in [-1.0, 1.0]:
		_cyl(self, 0.05, 0.06, 1.3, Vector3(side * 1.05, 0.65, 7.0), WOOD_D, Vector3.ZERO, 0.0, 0.8, 6)
	_box(self, Vector3(2.4, 0.09, 0.09), Vector3(0, 1.28, 7.0), WOOD_D)
	for wi in range(5):
		_box(self, Vector3(0.07, 1.15, 0.07), Vector3(-0.85 + wi * 0.42, 0.68, 7.02), WOOD,
			Vector3(0, 0, 14.0 - wi * 7.0))
	# 中文：三畦菜地——土垄+成行菜苗 / three raised beds with rows of seedlings
	_bed(-4.2, 8.8)
	_bed(0.2, 9.6)
	_bed(4.0, 8.4)

func _bed(px: float, pz: float) -> void:
	## 中文：一畦——垄土+五棵菜苗（锥苗+叶球）/ one bed — soil ridge & five seedlings (cone + leaf head)
	## English: one bed — soil ridge & five seedlings (cone + leaf head)
	_box(self, Vector3(2.4, 0.22, 1.15), Vector3(px, 0.11, pz), Color(0.30, 0.22, 0.14))
	for vi in range(5):
		var vx := px - 1.0 + vi * 0.5
		_cyl(self, 0.02, 0.13, 0.24, Vector3(vx, 0.34, pz), Color(0.25, 0.42, 0.18),
			Vector3.ZERO, 0.0, 0.9, 7)
		_sph(self, 0.09, Vector3(vx, 0.5, pz), Color(0.30, 0.50, 0.22), Vector3(1.1, 0.7, 1.1))
