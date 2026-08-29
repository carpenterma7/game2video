extends "res://assets/scene_base.gd"
## @id   scene_house_room
## @name 民居房间 / Commoner's Room
## @category scene
## @tags scene,house,room,interior,furniture,场景,民居,房间,内景,家什,窗棂
## @desc 夯土地面+木梁柱架+格栅窗棂（透光暖板）+矮案席+陶罐+油灯（火苗 _process 摇曳）；正面敞开便于取景。
## @usage preload("res://assets/scene_house_room.gd").new()

const EARTH := Color(0.50, 0.42, 0.32)
const WOOD := Color(0.42, 0.28, 0.16)
const WOOD_D := Color(0.30, 0.20, 0.12)

var _t := 0.0
var _flame: MeshInstance3D
var _lamp := OmniLight3D.new()

func _ready() -> void:
	## 中文：地面、墙柱、梁架、窗、家什与油灯 / floor, walls & posts, beams, windows, furniture & oil lamp
	## English: floor, walls & posts, beams, windows, furniture & oil lamp
	# 中文：夯土地面 / rammed-earth floor
	_ground(self, 14.0, 10.0, Color(0.45, 0.37, 0.26), 1.0)
	# 中文：后墙与两侧土墙（正面敞开）/ back & side earth walls, front open
	_box(self, Vector3(14.0, 3.2, 0.35), Vector3(0, 1.6, -4.8), EARTH)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.35, 3.2, 9.6), Vector3(side * 6.8, 1.6, 0), EARTH)
	# 中文：木柱与梁枋 / timber posts & beams
	for px in [-6.6, 6.6]:
		for pz in [-4.6, 4.6]:
			_box(self, Vector3(0.18, 3.2, 0.18), Vector3(px, 1.6, pz), WOOD_D)
	for pz in [-4.6, 0.0, 4.6]:
		_box(self, Vector3(13.8, 0.2, 0.2), Vector3(0, 3.1, pz), WOOD)
	for px in [-6.6, 6.6]:
		_box(self, Vector3(0.2, 0.2, 9.4), Vector3(px, 3.1, 0), WOOD)
	# 中文：两扇格栅窗（框+直棂+暖光透板）/ two lattice windows with warm light panels
	_window(2.8, 1.8, 1.9, 1.5)
	_window(-3.4, 1.8, 1.2, 1.1)
	# 中文：矮案+食器 / low table with dishes
	_box(self, Vector3(1.3, 0.09, 0.7), Vector3(-2.2, 0.42, 1.2), WOOD_D)
	for dx in [-0.56, 0.56]:
		for dz in [-0.26, 0.26]:
			_box(self, Vector3(0.07, 0.38, 0.07), Vector3(-2.2 + dx, 0.19, 1.2 + dz), WOOD_D)
	_cyl(self, 0.09, 0.07, 0.045, Vector3(-2.5, 0.49, 1.1), Color(0.55, 0.50, 0.42))
	_cyl(self, 0.07, 0.055, 0.04, Vector3(-1.9, 0.49, 1.3), Color(0.55, 0.50, 0.42))
	_sph(self, 0.09, Vector3(-2.2, 0.53, 1.3), Color(0.40, 0.32, 0.24), Vector3(1.0, 0.8, 1.0))
	# 中文：坐席 / woven sitting mat
	_box(self, Vector3(2.2, 0.04, 1.5), Vector3(1.5, 0.02, 1.5), Color(0.62, 0.52, 0.34))
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.1, 0.05, 1.5), Vector3(1.5 + side * 1.1, 0.025, 1.5), Color(0.48, 0.40, 0.26))
	# 中文：两只陶罐 / two pottery jars
	_jar(-4.8, -3.5)
	_jar(-5.5, -2.7)
	# 中文：油灯（矮案一隅）/ oil lamp on the table corner
	_oil_lamp(-2.75, 0.47, 1.45)

func _process(d: float) -> void:
	## 中文：油灯火苗摇曳+光能微闪 / lamp flame flickers, light energy shivers
	## English: lamp flame flickers, light energy shivers
	_t += d
	if _flame != null:
		var k := 1.0 + sin(_t * 12.0) * 0.3 + sin(_t * 19.0 + 1.0) * 0.15
		_flame.scale = Vector3(1.0, k, 1.0)
		_flame.rotation_degrees.z = sin(_t * 9.0) * 8.0
	_lamp.light_energy = 1.1 + sin(_t * 10.0) * 0.25

func _window(cx: float, cy: float, w: float, h: float) -> void:
	## 中文：一扇格栅窗——木框+直棂横棂+墙外暖光板 / lattice window — frame, bars & warm glow panel behind
	## English: lattice window — frame, bars & warm glow panel behind
	var z := -4.62
	_box(self, Vector3(w + 0.16, 0.1, 0.14), Vector3(cx, cy + h * 0.5 + 0.05, z), WOOD_D)
	_box(self, Vector3(w + 0.16, 0.1, 0.14), Vector3(cx, cy - h * 0.5 - 0.05, z), WOOD_D)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.1, h + 0.2, 0.14), Vector3(cx + side * (w * 0.5 + 0.05), cy, z), WOOD_D)
	# 中文：竖棂 / vertical muntins
	var nb := 5 if w > 1.5 else 3
	for bi in range(nb):
		var bx := cx - w * 0.36 + bi * (w * 0.72 / float(nb - 1))
		_box(self, Vector3(0.05, h, 0.06), Vector3(bx, cy, z), WOOD)
	# 中文：横棂 / horizontal muntins
	for hi in range(2):
		_box(self, Vector3(w, 0.05, 0.06), Vector3(cx, cy - h * 0.22 + hi * h * 0.44, z), WOOD)
	# 中文：透光暖板（墙外天光）/ warm glowing panel (daylight beyond the wall)
	var glow := _box(self, Vector3(w, h, 0.06), Vector3(cx, cy, z - 0.12), Color(1.0, 0.9, 0.7))
	var gm := _glow(Color(1.0, 0.9, 0.7, 0.85), 2.0)
	glow.material_override = gm

func _jar(px: float, pz: float) -> void:
	## 中文：一只陶罐——鼓腹+颈+口沿 / one pottery jar — belly, neck & rim
	## English: one pottery jar — belly, neck & rim
	var terra := Color(0.55, 0.32, 0.22)
	_sph(self, 0.24, Vector3(px, 0.28, pz), terra, Vector3(1.0, 1.15, 1.0))
	_cyl(self, 0.09, 0.13, 0.18, Vector3(px, 0.58, pz), terra)
	_torus(self, 0.1, 0.028, Vector3(px, 0.67, pz), Color(0.48, 0.28, 0.2))

func _oil_lamp(px: float, py: float, pz: float) -> void:
	## 中文：一盏油灯——灯座、灯盏、火苗与点光 / one oil lamp — stand, bowl, flame & light
	## English: one oil lamp — stand, bowl, flame & light
	var bronze := Color(0.35, 0.26, 0.14)
	_cyl(self, 0.07, 0.05, 0.05, Vector3(px, py + 0.02, pz), bronze, Vector3.ZERO, 0.5, 0.5, 10)
	_cyl(self, 0.02, 0.035, 0.12, Vector3(px, py + 0.09, pz), bronze, Vector3.ZERO, 0.5, 0.5, 8)
	_cyl(self, 0.1, 0.02, 0.09, Vector3(px, py + 0.2, pz), bronze, Vector3.ZERO, 0.5, 0.5, 12)
	var fire := Color(1.0, 0.68, 0.25)
	_flame = _sph(self, 0.045, Vector3(px, py + 0.3, pz), fire)
	_flame.material_override = _glow(fire, 3.0)
	_lamp.light_color = Color(1.0, 0.72, 0.35)
	_lamp.light_energy = 1.1
	_lamp.omni_range = 5.5
	_lamp.position = Vector3(px, py + 0.35, pz)
	add_child(_lamp)
