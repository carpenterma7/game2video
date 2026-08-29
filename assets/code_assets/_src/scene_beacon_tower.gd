extends "res://assets/scene_base.gd"
## @id   scene_beacon_tower
## @name 烽火台 / Beacon Tower
## @category scene
## @tags scene,beacon,tower,smoke,watchtower,场景,烽火台,烽烟,哨亭
## @desc 夯土高台两层收分、顶设哨亭与柴堆烽火，狼粪烟直柱上升，侧有登梯。/ Two-level rammed-earth beacon platform with a watch pavilion and a blazing log pile on top, a straight column of wolf-dung smoke rising, ladder on the side.
## @usage preload("res://assets/scene_beacon_tower.gd").new()

var _t := 0.0
var _flame: MeshInstance3D        ## 烽火火舌 / beacon flame
var _flame_core: MeshInstance3D   ## 火心 / flame core
var _smokeballs: Array[MeshInstance3D] = []   ## 烟柱球 / smoke column balls
var _smoke_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	## 中文：土丘、夯土台、哨亭、梯、烽火与烟柱 / mound, platform, pavilion, ladder, fire & smoke
	## English: mound, platform, pavilion, ladder, fire & smoke
	_ground(self, 60.0, 44.0, Color(0.48, 0.4, 0.28))
	# 土丘底座 / earthen mound base
	_sph(self, 9.0, Vector3(0, -6.3, 0), Color(0.5, 0.42, 0.3), Vector3(1.5, 0.8, 1.3))
	# ===== 夯土高台两层收分（四棱台）/ two tapering rammed-earth tiers
	var earth := Color(0.55, 0.44, 0.32)
	var t1 := _cyl(self, 4.4, 5.2, 3.6, Vector3(0, 1.8, 0), earth, Vector3.ZERO, 0.0, 0.95, 4)
	t1.rotation_degrees.y = 45.0
	var t2 := _cyl(self, 3.1, 3.8, 2.8, Vector3(0, 5.0, 0), earth * 0.94, Vector3.ZERO, 0.0, 0.95, 4)
	t2.rotation_degrees.y = 45.0
	# 台顶沿口 / parapet lip on the top
	_torus(self, 3.0, 0.14, Vector3(0, 6.45, 0), earth * 0.88, Vector3.ZERO, 0.0, 0.95)
	# ===== 顶部哨亭 / watch pavilion
	var wood := Color(0.36, 0.24, 0.14)
	for k in range(4):
		var px := 1.1 if k % 2 == 0 else -1.1
		var pz := 1.1 if k < 2 else -1.1
		_cyl(self, 0.06, 0.07, 1.4, Vector3(px, 7.1, pz), wood)
	# 横梁 / lintels
	_box(self, Vector3(2.5, 0.1, 0.1), Vector3(0, 7.8, 1.1), wood)
	_box(self, Vector3(2.5, 0.1, 0.1), Vector3(0, 7.8, -1.1), wood)
	_box(self, Vector3(0.1, 0.1, 2.5), Vector3(1.1, 7.8, 0), wood)
	_box(self, Vector3(0.1, 0.1, 2.5), Vector3(-1.1, 7.8, 0), wood)
	# 攒尖顶（双坡+脊）/ gabled roof
	var tile := Color(0.35, 0.34, 0.36)
	_box(self, Vector3(3.0, 0.1, 1.5), Vector3(0, 8.35, 0.62), tile, Vector3(36, 0, 0))
	_box(self, Vector3(3.0, 0.1, 1.5), Vector3(0, 8.35, -0.62), tile, Vector3(-36, 0, 0))
	_cyl(self, 0.05, 0.05, 3.0, Vector3(0, 8.72, 0), wood, Vector3(0, 0, 90))
	# 檐角小旗 / small pennant on the roof
	_cyl(self, 0.02, 0.02, 0.8, Vector3(1.3, 8.9, 0), wood)
	_box(self, Vector3(0.02, 0.3, 0.45), Vector3(1.3, 9.05, 0.25), Color(0.6, 0.15, 0.12), Vector3(0, 6, 0))
	# ===== 登台木梯 / ladder up the side
	var lad := Node3D.new()
	lad.position = Vector3(0.0, 0.0, 3.3)
	lad.rotation_degrees.x = -10.0
	add_child(lad)
	_cyl(lad, 0.03, 0.03, 6.8, Vector3(-0.35, 3.3, 0), wood)
	_cyl(lad, 0.03, 0.03, 6.8, Vector3(0.35, 3.3, 0), wood)
	for k in range(8):
		_box(lad, Vector3(0.75, 0.05, 0.05), Vector3(0, 0.6 + k * 0.78, 0), wood * 0.9)
	# ===== 烽火柴堆 / log pile
	for k in range(3):
		var la := k / 3.0 * 180.0
		var log := _cyl(self, 0.09, 0.09, 1.7, Vector3(cos(deg_to_rad(la)) * 0.2, 6.75 + k * 0.12, sin(deg_to_rad(la)) * 0.2), Color(0.3, 0.19, 0.1), Vector3(90, la, 0), 0.0, 0.9, 8)
		log.scale = Vector3(1.0, 1.0, 1.0)
	_flame = _cyl(self, 0.0, 0.5, 1.7, Vector3(0, 7.6, 0), Color(1.0, 0.5, 0.12))
	_flame.material_override = _glow(Color(1.0, 0.5, 0.12), 2.4)
	_flame_core = _sph(self, 0.32, Vector3(0, 7.15, 0), Color(1.0, 0.85, 0.4))
	_flame_core.material_override = _glow(Color(1.0, 0.85, 0.4), 3.0)
	# ===== 狼粪烟直柱（7 球循环上升）/ straight smoke column of seven rising balls
	for i in range(7):
		var sb := _sph(self, 0.38, Vector3(0, 8.6 + i * 0.8, 0), Color(0.82, 0.82, 0.84))
		var sm := _mat(Color(0.82, 0.82, 0.84, 0.5), 0.0, 1.0)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sb.material_override = sm
		_smokeballs.append(sb)
		_smoke_mats.append(sm)
	# 台脚散石 / scattered rocks at the foot
	for k in range(4):
		var rs := 0.5 + absf(_hash_noise(k * 7, 1)) * 0.7
		_box(self, Vector3(rs, rs * 0.7, rs * 0.85), Vector3(-6.0 + k * 3.6, rs * 0.3, 5.4 + _hash_noise(k * 11, 2) * 1.5),
			Color(0.45, 0.42, 0.38), Vector3(_hash_noise(k * 13, 3) * 15.0, _hash_noise(k * 13, 4) * 90.0, 0))

func _process(d: float) -> void:
	## 中文：火舌跳动、狼烟直柱上升渐淡 / flame flickers, smoke column rises and fades
	## English: flame flickers, smoke column rises and fades
	_t += d
	_flame.scale.y = 1.0 + sin(_t * 8.0) * 0.18
	_flame.rotation_degrees.z = sin(_t * 3.4) * 3.0
	_flame_core.scale = Vector3.ONE * (0.9 + absf(sin(_t * 10.0)) * 0.25)
	# 直柱烟——仅纵向位移，保持直柱感 / straight column — vertical travel only
	var h_top := 13.5
	for i in range(_smokeballs.size()):
		var sb: MeshInstance3D = _smokeballs[i]
		sb.position.y += d * 1.1
		var k: float = clampf((sb.position.y - 8.6) / (h_top - 8.6), 0.0, 1.0)
		sb.scale = Vector3.ONE * (0.7 + k * 1.3)
		_smoke_mats[i].albedo_color.a = 0.5 * (1.0 - k)
		if sb.position.y > h_top:
			sb.position.y = 8.6
