extends "res://assets/scene_base.gd"
## @id   scene_battlefield_ruins
## @name 古战场 / Ancient Battlefield Ruins
## @category scene
## @tags scene,battlefield,ruins,banner,bones,crow,场景,古战场,残旗,白骨
## @desc 焦土古战场：折断残旗布面破损飘动、散落断戟、白骨与骷髅、栖鸦静立、余烬硝烟缭绕。/ Scorched ancient battlefield: torn tattered banners fluttering, scattered broken halberds, bones and a skull, perched crows, embers and drifting smoke.
## @usage preload("res://assets/scene_battlefield_ruins.gd").new()

var _t := 0.0
var _shreds: Array[MeshInstance3D] = []      ## 旗面碎片 / flag shreds
var _shred_base: Array[float] = []           ## 碎片基准转角 / shred base rotation
var _smokeballs: Array[MeshInstance3D] = []  ## 硝烟球 / smoke balls
var _embers: Array[MeshInstance3D] = []      ## 余烬 / embers

func _ready() -> void:
	## 中文：焦土、残旗、断戟、白骨、乌鸦与余烬 / scorched ground, banners, broken arms, bones, crows & embers
	## English: scorched ground, banners, broken arms, bones, crows & embers
	_ground(self, 64.0, 44.0, Color(0.23, 0.18, 0.14))
	# 焦黑坑洼 / charred pit
	var pit := _cyl(self, 3.2, 4.0, 0.06, Vector3(4, 0.03, -6), Color(0.1, 0.08, 0.07), Vector3.ZERO, 0.0, 1.0, 16)
	pit.scale = Vector3(1.3, 1.0, 1.0)
	# ===== 残旗 ×2 / broken banners
	_banner(Vector3(-8, 0, 4), 9.0)
	_banner(Vector3(14, 0, -10), -7.0)
	# ===== 散落断戟 / scattered broken halberds
	_broken_spear(Vector3(-2, 0, 10), 62.0, 30.0)
	_broken_spear(Vector3(10, 0, 2), -48.0, -70.0)
	_broken_spear(Vector3(-14, 0, -8), 30.0, 120.0)
	# ===== 白骨 / bones
	_bone(Vector3(2, 0.05, 8), 0.4)
	_bone(Vector3(3.2, 0.05, 8.8), 1.9)
	_bone(Vector3(-6, 0.05, -12), 2.7)
	# 骷髅 / skull
	_sph(self, 0.1, Vector3(2.6, 0.1, 8.3), Color(0.88, 0.85, 0.76))
	_sph(self, 0.024, Vector3(2.66, 0.11, 8.4), Color(0.08, 0.07, 0.06))
	_sph(self, 0.024, Vector3(2.54, 0.11, 8.4), Color(0.08, 0.07, 0.06))
	_box(self, Vector3(0.09, 0.03, 0.07), Vector3(2.6, 0.04, 8.24), Color(0.84, 0.8, 0.7), Vector3(-8, 0, 0))
	# ===== 乌鸦 ×2 / crows
	_crow(Vector3(-8, 3.35, 4), 40.0)
	_crow(Vector3(7.5, 0.12, -5.5), -110.0)
	# ===== 余烬与硝烟 / embers & drifting smoke
	for i in range(4):
		var em := _sph(self, 0.035, Vector3(3.0 + i * 0.7, 0.12 + i * 0.04, -6.2 + i * 0.5), Color(1.0, 0.45, 0.12))
		em.material_override = _glow(Color(1.0, 0.45, 0.12), 2.2)
		_embers.append(em)
	for i in range(3):
		var sb := _sph(self, 0.8, Vector3(4.0 + i * 0.9, 1.0 + i * 0.8, -6.0 + i * 0.4), Color(0.3, 0.28, 0.26))
		var sm := _mat(Color(0.3, 0.28, 0.26, 0.3), 0.0, 1.0)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sb.material_override = sm
		_smokeballs.append(sb)

func _banner(at: Vector3, lean: float) -> void:
	## 中文：斜插残旗——断杆+横杆+破损旗面三片 / leaning broken banner — pole, crossbar, three shreds
	## English: leaning broken banner — pole, crossbar, three shreds
	var wood := Color(0.28, 0.18, 0.11)
	var cloth := Color(0.42, 0.14, 0.11)
	var piv := Node3D.new()
	piv.position = at
	piv.rotation_degrees.z = lean
	add_child(piv)
	_cyl(piv, 0.035, 0.05, 3.6, Vector3(0, 1.8, 0), wood)
	# 断口斜茬 / splintered break at the top
	_box(piv, Vector3(0.09, 0.09, 0.09), Vector3(0.01, 3.62, 0), wood, Vector3(0, 0, 40))
	_cyl(piv, 0.02, 0.02, 1.1, Vector3(0, 3.3, 0), wood, Vector3(90, 0, 0))
	# 破损旗面三片（错落垂挂）/ three tattered shreds hanging staggered
	for s in range(3):
		var shred := _box(piv, Vector3(0.02, 0.66 - s * 0.12, 0.32 - s * 0.07),
			Vector3(0, 2.86 - s * 0.34, 0.18 + s * 0.28), cloth, Vector3(0, 8.0 - s * 5.0, 0))
		_shreds.append(shred)
		_shred_base.append(8.0 - s * 5.0)

func _broken_spear(at: Vector3, rz: float, ry: float) -> void:
	## 中文：歪斜断戟 / tilted broken halberd
	## English: tilted broken halberd
	var wood := Color(0.3, 0.2, 0.12)
	var steel := Color(0.55, 0.56, 0.6)
	_cyl(self, 0.025, 0.03, 1.1, at + Vector3(0, 0.2, 0), wood, Vector3(rz, ry, rz * 0.6))
	_box(self, Vector3(0.05, 0.3, 0.015), at + Vector3(0.3, 0.62, 0), steel, Vector3(0, ry, 24))
	# 断口劈茬 / splintered end
	_box(self, Vector3(0.05, 0.06, 0.05), at + Vector3(-0.5, 0.1, 0.06), wood, Vector3(0, ry, -18))

func _bone(at: Vector3, a: float) -> void:
	## 中文：一根骨棒——杆+双端骨节 / one bone — shaft with knobbed ends
	## English: one bone — shaft with knobbed ends
	var bone := Color(0.88, 0.85, 0.76)
	var dir := Vector3(cos(a), 0.0, sin(a))
	var bn := _cyl(self, 0.022, 0.022, 0.5, at, bone, Vector3.ZERO, 0.0, 0.6, 8)
	bn.quaternion = Quaternion(Vector3.UP, dir)
	_sph(self, 0.038, at + dir * 0.27, bone)
	_sph(self, 0.038, at - dir * 0.27, bone)

func _crow(at: Vector3, ry: float) -> void:
	## 中文：栖鸦静态小件 / perched crow, static
	## English: perched crow, static
	var blk := Color(0.06, 0.06, 0.08)
	var piv := Node3D.new()
	piv.position = at
	piv.rotation_degrees.y = ry
	add_child(piv)
	_sph(piv, 0.09, Vector3.ZERO, blk, Vector3(1.0, 0.85, 1.5))
	_sph(piv, 0.055, Vector3(0.14, 0.05, 0), blk)
	_cyl(piv, 0.0, 0.014, 0.07, Vector3(0.2, 0.05, 0), Color(0.15, 0.12, 0.1), Vector3(0, 0, -90), 0.0, 0.5, 6)
	_box(piv, Vector3(0.14, 0.015, 0.09), Vector3(-0.02, 0.02, 0.1), blk, Vector3(12, 0, -16))
	_box(piv, Vector3(0.14, 0.015, 0.09), Vector3(-0.02, 0.02, -0.1), blk, Vector3(-12, 0, 16))
	_box(piv, Vector3(0.16, 0.012, 0.07), Vector3(-0.16, 0.03, 0), blk, Vector3(0, 0, -10))

func _process(d: float) -> void:
	## 中文：旗面破损飘动、硝烟上升、余烬明灭 / shreds flutter, smoke rises, embers flicker
	## English: shreds flutter, smoke rises, embers flicker
	_t += d
	for i in range(_shreds.size()):
		var s: MeshInstance3D = _shreds[i]
		s.rotation_degrees.x = sin(_t * 3.0 + i * 1.3) * 9.0
		s.rotation_degrees.y = _shred_base[i] + sin(_t * 2.2 + i) * 6.0
	for i in range(_smokeballs.size()):
		var sb: MeshInstance3D = _smokeballs[i]
		sb.position.y += d * 0.55
		sb.scale = Vector3.ONE * (0.8 + sb.position.y * 0.08)
		if sb.position.y > 6.0:
			sb.position.y = 1.0 + i * 0.8
	for i in range(_embers.size()):
		var em: MeshInstance3D = _embers[i]
		em.scale = Vector3.ONE * (0.7 + absf(sin(_t * 5.0 + i * 2.1)) * 0.6)
