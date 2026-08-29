extends "res://assets/scene_base.gd"
## @id   scene_chibi_fire
## @name 赤壁火海 / Chibi Sea of Fire
## @category scene
## @tags scene,river,fire,ships,war,场景,赤壁,火海,战船
## @desc 大江连环战船火染、水面火光倒影、冲天火柱跳动、浓烟蔽日。/ Chained warships ablaze on the river, fiery reflections on the water, leaping fire pillars and heavy smoke.
## @usage preload("res://assets/scene_chibi_fire.gd").new()

var _t := 0.0
var _pillars: Array[MeshInstance3D] = []    ## 火柱 / fire pillars
var _cores: Array[MeshInstance3D] = []      ## 火柱亮核 / pillar cores
var _refl: Array[MeshInstance3D] = []       ## 水面火光倒影 / water reflections

func _ready() -> void:
	## 中文：江面、连环战船、火光倒影与浓烟 / river, chained ships, reflections & smoke
	## English: river, chained ships, reflections & smoke
	# 夜火江面 / night fire river
	_water(self, 100.0, 38.0, Color(0.05, 0.1, 0.18, 0.92), 0.05)
	# ===== 连环战船 ×3（木板相连）/ three chained ships lashed together
	_ship(Vector3(-14, 0, 0))
	_ship(Vector3.ZERO)
	_ship(Vector3(14, 0, 0))
	# 连环跳板 ×2 处 / connecting planks
	for gx: float in [-7.0, 7.0]:
		_box(self, Vector3(8.6, 0.07, 0.5), Vector3(gx, 0.78, 0.28), Color(0.42, 0.28, 0.15))
		_box(self, Vector3(8.6, 0.07, 0.5), Vector3(gx, 0.78, -0.28), Color(0.38, 0.25, 0.13))
	# ===== 水面火光倒影 / fire reflections on the water
	var refl_cols: Array[Color] = [Color(1.0, 0.5, 0.15), Color(1.0, 0.62, 0.2), Color(0.95, 0.4, 0.1)]
	for i in range(6):
		var rx := -16.0 + i * 6.4
		var rz := 4.5 + absf(_hash_noise(i * 13, 1)) * 5.0 * (1.0 if i % 2 == 0 else -1.0)
		var rf := _cyl(self, 0.5 + absf(_hash_noise(i * 17, 2)) * 0.7, 0.62 + absf(_hash_noise(i * 17, 2)) * 0.7,
			0.02, Vector3(rx, 0.03, rz), refl_cols[i % 3])
		var rm := _glow(refl_cols[i % 3], 1.4)
		rm.albedo_color.a = 0.55
		rf.material_override = rm
		_refl.append(rf)
	# ===== 对岸火光天际线 / burning far shore glow
	_box(self, Vector3(100.0, 1.4, 3.0), Vector3(0, 0.5, -20.5), Color(0.1, 0.09, 0.08))
	var band := _box(self, Vector3(100.0, 0.5, 0.5), Vector3(0, 1.5, -20.0), Color(1.0, 0.45, 0.12))
	var bm := _glow(Color(1.0, 0.45, 0.12), 1.2)
	bm.albedo_color.a = 0.4
	band.material_override = bm

func _ship(at: Vector3) -> void:
	## 中文：一艘火染木船 / one fire-dyed wooden ship
	## English: one fire-dyed wooden ship
	var hull := Color(0.32, 0.2, 0.12)
	var deck := Color(0.5, 0.36, 0.2)
	_box(self, Vector3(5.2, 0.8, 1.6), at + Vector3(0, 0.4, 0), hull)
	# 艏艉翘头 / raised bow & stern
	_box(self, Vector3(1.1, 0.7, 1.4), at + Vector3(2.6, 0.95, 0), hull, Vector3(0, 0, -14))
	_box(self, Vector3(1.1, 0.7, 1.4), at + Vector3(-2.6, 0.95, 0), hull, Vector3(0, 0, 14))
	# 甲板与舷墙 / deck strip and bulwarks
	_box(self, Vector3(4.8, 0.06, 1.3), at + Vector3(0, 0.83, 0), deck)
	_box(self, Vector3(4.6, 0.28, 0.08), at + Vector3(0, 1.0, 0.72), hull)
	_box(self, Vector3(4.6, 0.28, 0.08), at + Vector3(0, 1.0, -0.72), hull)
	# 桅杆与横桁 / mast & yard
	_cyl(self, 0.06, 0.08, 3.8, at + Vector3(0.2, 2.7, 0), Color(0.3, 0.2, 0.11))
	_cyl(self, 0.03, 0.03, 2.6, at + Vector3(0.2, 3.6, 0), Color(0.3, 0.2, 0.11), Vector3(0, 0, 90))
	# 火染船帆（三段渐红、破口错位）/ fire-dyed sail in three fading strips
	_box(self, Vector3(2.4, 0.9, 0.04), at + Vector3(0.2, 3.15, 0), Color(0.85, 0.4, 0.15))
	_box(self, Vector3(2.2, 0.8, 0.04), at + Vector3(0.26, 2.35, 0.02), Color(0.7, 0.22, 0.1))
	_box(self, Vector3(1.8, 0.7, 0.04), at + Vector3(0.14, 1.6, -0.02), Color(0.55, 0.15, 0.08))
	# 冲天火柱+亮核 / sky fire pillar & bright core
	var fp := _cyl(self, 0.0, 0.5, 3.0, at + Vector3(-0.8, 2.3, 0), Color(1.0, 0.5, 0.15))
	fp.material_override = _glow(Color(1.0, 0.5, 0.15), 2.2)
	_pillars.append(fp)
	var fc := _cyl(self, 0.0, 0.3, 2.0, at + Vector3(-0.8, 1.8, 0), Color(1.0, 0.8, 0.3))
	fc.material_override = _glow(Color(1.0, 0.8, 0.3), 2.8)
	_cores.append(fc)
	# 浓烟团 / heavy smoke ball
	var sb := _sph(self, 1.1, at + Vector3(-0.8, 4.6, 0), Color(0.13, 0.12, 0.11))
	var sm := _mat(Color(0.13, 0.12, 0.11, 0.5), 0.0, 1.0)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sb.material_override = sm

func _process(d: float) -> void:
	## 中文：火柱跳动、火核闪动、倒影荡漾 / pillars flicker, cores flash, reflections ripple
	## English: pillars flicker, cores flash, reflections ripple
	_t += d
	for i in range(_pillars.size()):
		_pillars[i].scale.y = 1.0 + sin(_t * 7.0 + i * 2.1) * 0.16
		_pillars[i].rotation_degrees.z = sin(_t * 3.1 + i) * 2.0
		_cores[i].scale.y = 1.0 + cos(_t * 9.0 + i * 1.7) * 0.2
	for i in range(_refl.size()):
		var r: MeshInstance3D = _refl[i]
		r.scale = Vector3.ONE * (1.0 + sin(_t * 2.4 + i * 1.9) * 0.18)
		r.position.x += d * 0.25
		if r.position.x > 22.0:
			r.position.x = -22.0
