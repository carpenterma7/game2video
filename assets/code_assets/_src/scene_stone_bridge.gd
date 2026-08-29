extends "res://assets/scene_base.gd"
## @id   scene_stone_bridge
## @name 石拱桥 / Stone Arch Bridge
## @category scene
## @tags scene,bridge,stone,river,architecture,场景,石桥,拱桥,江河,建筑
## @desc 拱形桥面（12 段石圆柱拼弧）+石栏望柱（柱头圆帽）+半圆桥孔券石+水下深色倒影盘；跨于动态水面之上，两端接引道。
## @usage preload("res://assets/scene_stone_bridge.gd").new()

const SPAN := 20.0        ## 桥跨 / bridge span (m)
const CROWN_RISE := 2.1   ## 拱高 / arch rise (m)
const DECK_R := 0.62      ## 桥面圆柱半径 / deck cylinder radius
const STONE := Color(0.54, 0.52, 0.48)      ## 桥面花岗 / deck granite
const STONE_L := Color(0.62, 0.60, 0.56)    ## 栏杆浅石 / light railing stone

func _ready() -> void:
	## 中文：河道、桥拱、栏杆、桥台与引道 / stream, arch, railings, abutments & approaches
	## English: stream, arch, railings, abutments & approaches
	# 中文：桥下动态水面 / animated water under the bridge
	_water(self, 20.0, 44.0, Color(0.07, 0.22, 0.38, 0.85), 0.045)
	# 中文：两岸（土堤+草皮+引道）/ both banks (earth, turf & approach paths)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(9.0, 1.1, 46.0), Vector3(side * 14.5, 0.4, 0), Color(0.40, 0.36, 0.28))
		_box(self, Vector3(9.2, 0.08, 46.4), Vector3(side * 14.5, 0.98, 0), Color(0.33, 0.42, 0.22))
		_box(self, Vector3(6.5, 0.06, 3.4), Vector3(side * 13.2, 1.03, 0), Color(0.35, 0.32, 0.26))
	# 中文：桥面弧——12 段石圆柱拼弧 / deck arc from 12 stone cylinder segments
	for i in range(12):
		var xi := -SPAN * 0.5 + (i + 0.5) * SPAN / 12.0
		var y1 := _deck_y(xi - 0.8)
		var y2 := _deck_y(xi + 0.8)
		var phi := rad_to_deg(atan2(y2 - y1, 1.6))
		var col := STONE.lerp(Color(0.70, 0.68, 0.62), absf(_hash_noise(i * 3, 1)) * 0.3)
		var seg := _cyl(self, DECK_R, DECK_R, 1.8, Vector3(xi, _deck_y(xi) - DECK_R * 0.9, 0), col,
			Vector3(0, 0, 90.0 + phi), 0.0, 0.85, 14)
		seg.scale.z = 2.7
	# 中文：桥孔券石——半圆拱环 / arch ring — semicircle of voussoirs
	for k in range(9):
		var th := deg_to_rad(10.0 + k * 20.0)
		var ax := cos(th) * 1.6
		var ay := 0.6 + sin(th) * 1.6
		var v := _box(self, Vector3(0.6, 0.55, 3.4), Vector3(ax, ay, 0),
			STONE.lerp(Color(0.44, 0.42, 0.38), 0.35), Vector3(0, 0, rad_to_deg(th)))
		v.scale.z = 1.0
	# 中文：桥台 / abutments
	for side in [-1.0, 1.0]:
		_box(self, Vector3(2.6, 2.6, 4.4), Vector3(side * 10.6, 1.0, 0), Color(0.46, 0.44, 0.40))
	# 中文：石栏+望柱（两列）/ stone railings & capped posts (both sides)
	for side in [-1.0, 1.0]:
		for j in range(7):
			var xj := -SPAN * 0.5 + j * SPAN / 6.0
			var py := _deck_y(xj)
			_box(self, Vector3(0.2, 0.95, 0.2), Vector3(xj, py + 0.42, side * 1.62), STONE_L)
			_sph(self, 0.16, Vector3(xj, py + 0.98, side * 1.62), STONE_L, Vector3(1.0, 0.8, 1.0))
		for j in range(6):
			var xm := -SPAN * 0.5 + (j + 0.5) * SPAN / 6.0
			var y1 := _deck_y(xm - 1.6)
			var y2 := _deck_y(xm + 1.6)
			var phi := rad_to_deg(atan2(y2 - y1, 3.2))
			_box(self, Vector3(3.3, 0.14, 0.12), Vector3(xm, _deck_y(xm) + 0.72, side * 1.62),
				STONE_L, Vector3(0, 0, phi))
			_box(self, Vector3(3.3, 0.12, 0.14), Vector3(xm, _deck_y(xm) + 0.3, side * 1.62),
				STONE_L, Vector3(0, 0, phi))
	# 中文：桥孔倒影感——水下两枚渐深圆盘 / arch reflection — twin darkening discs underwater
	var refl := _cyl(self, 2.0, 2.0, 0.06, Vector3(0, -0.38, 0), Color(0.03, 0.10, 0.18))
	var rm := _mat(Color(0.03, 0.10, 0.18, 0.45), 0.0, 0.6)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	refl.material_override = rm
	var refl2 := _cyl(self, 2.7, 2.7, 0.06, Vector3(0, -0.5, 0), Color(0.04, 0.12, 0.20))
	var rm2 := _mat(Color(0.04, 0.12, 0.20, 0.18), 0.0, 0.6)
	rm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	refl2.material_override = rm2

func _deck_y(x: float) -> float:
	## 中文：桥面纵断曲线（两端低、中央拱起）/ deck profile — low at ends, arched at mid
	## English: deck profile — low at ends, arched at mid
	var k := x / SPAN
	return 1.2 + CROWN_RISE * (1.0 - k * k)
