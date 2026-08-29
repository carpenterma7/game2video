extends "res://assets/scene_base.gd"
## @id   scene_palace_hall
## @name 殿堂内景 / Palace Hall Interior
## @category scene
## @tags scene,palace,hall,interior,throne,architecture,场景,宫殿,殿堂,王座,内景,建筑
## @desc 金柱对列（红柱金箍金础）+藻井天花（三层叠涩方格）+王座台基+两侧铜灯（火焰 _process 摇曳）+金字匾额；@export open_air 切换露天无顶。
## @usage var h := preload("res://assets/scene_palace_hall.gd").new(); h.open_air = true; add_child(h)

@export var open_air := false:
	set(v):
		open_air = v
		if is_node_ready():
			_rebuild()

const LACQUER := Color(0.60, 0.12, 0.09)
const GOLD := Color(0.82, 0.65, 0.20)
const WOOD := Color(0.42, 0.28, 0.16)
const TILE := Color(0.20, 0.23, 0.28)

var _t := 0.0
var _flames: Array[MeshInstance3D] = []
var _lamps: Array[OmniLight3D] = []

func _ready() -> void:
	## 中文：全殿构建 / build the whole hall
	## English: build the whole hall
	_build()

func _process(d: float) -> void:
	## 中文：铜灯火苗摇曳（缩放+光能）/ lamp flames flicker via scale & light energy
	## English: lamp flames flicker via scale & light energy
	_t += d
	for fi in range(_flames.size()):
		var f: MeshInstance3D = _flames[fi]
		var k := 1.0 + sin(_t * 11.0 + fi * 2.1) * 0.22 + sin(_t * 17.0 + fi) * 0.12
		f.scale = Vector3(1.0, k, 1.0)
	for li in range(_lamps.size()):
		var l: OmniLight3D = _lamps[li]
		l.light_energy = 1.5 + sin(_t * 9.0 + li * 3.0) * 0.3

func _rebuild() -> void:
	## 中文：切 open_air 时整殿重建 / full rebuild when open_air toggles
	## English: full rebuild when open_air toggles
	for c in get_children():
		remove_child(c)
		c.free()
	_flames.clear()
	_lamps.clear()
	_build()

func _build() -> void:
	## 中文：地面、金柱、梁架、藻井、王座、铜灯、匾额与外壳 / floor, columns, beams, caisson, throne, lamps, plaque & shell
	## English: floor, columns, beams, caisson, throne, lamps, plaque & shell
	# 中文：磨光深色地板+金边 / polished dark floor with gold border
	_box(self, Vector3(24.0, 0.3, 16.0), Vector3(0, 0.15, 0), Color(0.32, 0.20, 0.13), Vector3.ZERO, 0.0, 0.35)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(24.0, 0.05, 0.3), Vector3(0, 0.32, side * 7.6), GOLD, Vector3.ZERO, 0.6, 0.3)
	# 中文：金柱对列（红柱+金础+金箍+金栌）/ twin rows of columns (red shafts, gold bases & bands)
	for px in [-7.0, 7.0]:
		for pz in [-4.5, 4.5]:
			var col := Node3D.new()
			col.position = Vector3(px, 0, pz)
			add_child(col)
			_cyl(col, 0.55, 0.62, 0.5, Vector3(0, 0.25, 0), GOLD, Vector3.ZERO, 0.7, 0.3, 14)
			_cyl(col, 0.34, 0.38, 6.8, Vector3(0, 3.9, 0), LACQUER, Vector3.ZERO, 0.0, 0.5, 14)
			_torus(col, 0.36, 0.05, Vector3(0, 1.6, 0), GOLD, Vector3(90, 0, 0), 0.7, 0.3)
			_torus(col, 0.37, 0.05, Vector3(0, 5.6, 0), GOLD, Vector3(90, 0, 0), 0.7, 0.3)
			_cyl(col, 0.46, 0.36, 0.5, Vector3(0, 7.25, 0), GOLD, Vector3.ZERO, 0.7, 0.3, 14)
	# 中文：柱顶梁枋 / beams tying the column tops
	for pz in [-4.5, 4.5]:
		_box(self, Vector3(14.6, 0.5, 0.6), Vector3(0, 7.55, pz), LACQUER)
	for px in [-7.0, 7.0]:
		_box(self, Vector3(0.6, 0.5, 9.6), Vector3(px, 7.55, 0), LACQUER)
	# 中文：藻井——三层叠涩方格向心收拢，中心金盖垂珠 / caisson — three inset frames to a gold hub & pendant
	var frames: Array[float] = [4.6, 3.3, 2.0]
	for lvl in range(3):
		var hs: float = frames[lvl]
		var fy := 8.0 + lvl * 0.38
		var fc := LACQUER if lvl % 2 == 0 else GOLD
		for side in [-1.0, 1.0]:
			_box(self, Vector3(hs * 2.0, 0.3, 0.45), Vector3(0, fy, side * hs), fc,
				Vector3.ZERO, 0.6 if lvl % 2 == 1 else 0.0, 0.35)
			_box(self, Vector3(0.45, 0.3, hs * 2.0), Vector3(side * hs, fy, 0), fc,
				Vector3.ZERO, 0.6 if lvl % 2 == 1 else 0.0, 0.35)
	_box(self, Vector3(1.7, 0.16, 1.7), Vector3(0, 9.1, 0), GOLD, Vector3.ZERO, 0.7, 0.3)
	_sph(self, 0.18, Vector3(0, 8.75, 0), GOLD, Vector3.ONE, 0.7, 0.3)
	# 中文：王座台基+宝座 / throne dais & seat
	_box(self, Vector3(6.5, 0.5, 4.6), Vector3(0, 0.25, -4.5), WOOD)
	_box(self, Vector3(5.2, 0.5, 3.7), Vector3(0, 0.75, -4.6), Color(0.50, 0.42, 0.30))
	_box(self, Vector3(2.0, 0.55, 1.5), Vector3(0, 1.35, -4.8), LACQUER)
	_box(self, Vector3(1.7, 0.5, 1.2), Vector3(0, 1.0, -4.7), LACQUER)
	var back := _box(self, Vector3(2.0, 2.6, 0.28), Vector3(0, 2.7, -5.55), LACQUER, Vector3(-8, 0, 0))
	back.scale.x = 0.95
	_box(self, Vector3(2.2, 0.2, 0.34), Vector3(0, 4.05, -5.62), GOLD, Vector3(-8, 0, 0), 0.7, 0.3)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.34, 0.55, 1.3), Vector3(side * 0.95, 1.85, -4.8), LACQUER)
		_box(self, Vector3(0.4, 0.12, 0.5), Vector3(side * 0.95, 2.18, -4.5), GOLD, Vector3.ZERO, 0.7, 0.3)
	# 中文：两盏铜灯（立杆+灯碗+三簇火苗+点光）/ two bronze lamps with triple flames & lights
	for side in [-1.0, 1.0]:
		_lamp(side * 4.6, -2.2)
	# 中文：匾额——蓝底金框金字 / plaque — navy board, gold frame & glyphs
	_box(self, Vector3(4.2, 1.4, 0.14), Vector3(0, 5.6, -6.68), Color(0.10, 0.08, 0.16))
	_box(self, Vector3(4.4, 0.16, 0.18), Vector3(0, 6.3, -6.68), GOLD, Vector3.ZERO, 0.7, 0.3)
	_box(self, Vector3(4.4, 0.16, 0.18), Vector3(0, 4.9, -6.68), GOLD, Vector3.ZERO, 0.7, 0.3)
	for gi in range(3):
		_box(self, Vector3(0.55, 0.8, 0.05), Vector3(-1.0 + gi * 1.0, 5.6, -6.6), GOLD, Vector3.ZERO, 0.7, 0.3)
	# 中文：红毯甬道 / red carpet aisle
	_box(self, Vector3(3.0, 0.04, 11.0), Vector3(0, 0.33, 1.5), Color(0.5, 0.10, 0.08))
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.14, 0.05, 11.0), Vector3(side * 1.52, 0.33, 1.5), GOLD, Vector3.ZERO, 0.6, 0.3)
	# 中文：外壳或露台 / shell (roof & walls) or open-air balustrade
	if not open_air:
		_box(self, Vector3(24.0, 8.2, 0.5), Vector3(0, 4.1, -7.75), LACQUER)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(0.5, 8.2, 16.0), Vector3(side * 11.75, 4.1, 0), LACQUER)
			# 中文：前檐屏门留中门道 / front screen walls leaving a central doorway
			_box(self, Vector3(3.6, 8.2, 0.5), Vector3(side * 10.1, 4.1, 7.75), LACQUER)
		# 中文：瓦顶两坡+正脊 / twin tiled roof slopes & ridge
		for side in [-1.0, 1.0]:
			_box(self, Vector3(26.0, 0.3, 9.6), Vector3(0, 9.35, side * 3.9), TILE,
				Vector3(side * 21.0, 0, 0))
		_box(self, Vector3(26.4, 0.42, 0.8), Vector3(0, 10.85, 0), TILE)
	else:
		# 中文：露台矮栏 / open-air low balustrade around the dais
		for bi in range(6):
			_cyl(self, 0.07, 0.09, 0.9, Vector3(-2.5 + bi * 1.0, 0.45, -2.3), LACQUER)
		_box(self, Vector3(5.6, 0.14, 0.16), Vector3(0, 0.95, -2.3), LACQUER)

func _lamp(px: float, pz: float) -> void:
	## 中文：一盏铜灯——座、杆、碗、三簇火苗与点光 / one bronze lamp — base, pole, bowl, flames & light
	## English: one bronze lamp — base, pole, bowl, flames & light
	var g := Node3D.new()
	g.position = Vector3(px, 0, pz)
	add_child(g)
	var bronze := Color(0.45, 0.34, 0.18)
	_cyl(g, 0.3, 0.36, 0.12, Vector3(0, 0.06, 0), bronze, Vector3.ZERO, 0.6, 0.4, 12)
	_cyl(g, 0.06, 0.1, 2.5, Vector3(0, 1.3, 0), bronze, Vector3.ZERO, 0.6, 0.4, 10)
	_cyl(g, 0.03, 0.06, 0.7, Vector3(0, 2.85, 0), bronze, Vector3(15, 0, 0), 0.6, 0.4, 8)
	_cyl(g, 0.2, 0.06, 0.3, Vector3(0, 2.6, 0), bronze, Vector3.ZERO, 0.6, 0.4, 12)
	var fire := Color(1.0, 0.72, 0.30)
	for k in range(3):
		var fr := 0.05 + k * 0.025
		var fm := _sph(g, fr, Vector3(0, 2.78 + k * 0.1, 0), fire)
		fm.material_override = _glow(fire, 2.8)
		_flames.append(fm)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 1.5
	l.omni_range = 10.0
	l.position = Vector3(0, 3.0, 0)
	g.add_child(l)
	_lamps.append(l)
