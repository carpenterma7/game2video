extends "res://assets/fx_base.gd"
## @id fx_transform_puff
## @name 变身烟雾 / Transform Puff
## @category fx
## @tags fx,smoke,transform,stars,ring,west,特效,变身,烟雾,法术
## @desc 变身术烟雾：紫白烟团轰然爆开、金色小星星四散飞旋、紫色光环旋转上升，妖气与仙气交织。
## @usage var fx := preload("res://assets/fx_transform_puff.gd").new(); fx.position = pos; add_child(fx)

var _stars: Array[Node3D] = []        ## 小星星容器 / star containers
var _star_vels: Array[Vector3] = []   ## 星星速度 / star velocities
var _star_mat: StandardMaterial3D
var _halo_big: MeshInstance3D         ## 旋转大光环 / spinning halo ring (renamed: _ring clashes with fx_base._ring())
var _halo_small: MeshInstance3D       ## 反向小环 / counter-spinning small ring
var _halo_big_mat: StandardMaterial3D
var _halo_small_mat: StandardMaterial3D

func _ready() -> void:
	## 中文：构建变身烟雾——紫白双烟爆开 + 8 颗十字小星 + 双旋转光环。
	## English: build the transform puff — purple and white smoke bursts,
	##          eight cross-shaped stars and two spinning halo rings.
	life = 1.6
	# 紫白烟团爆开 / purple + white smoke bursts
	_smoke(self, Vector3(0, 0.8, 0), 20, Color(0.6, 0.42, 0.85, 0.55), 2.6, 1.8, 0.72)
	_smoke(self, Vector3(0, 1.1, 0), 14, Color(0.95, 0.93, 0.98, 0.5), 1.9, 1.4, 0.5)
	_smoke(self, Vector3(0, 0.5, 0), 8, Color(0.4, 0.3, 0.6, 0.45), 1.2, 1.0, 0.35)
	# 中心闪光 / core flash
	_flash(self, Vector3(0, 1.0, 0), 0.5, Color(0.85, 0.7, 1.0), 0.3)
	# 金色十字小星 / golden cross-shaped stars
	_star_mat = _glow(Color(1.0, 0.9, 0.55), 2.4)
	_star_mat.albedo_color = Color(1.0, 0.93, 0.62, 0.95)
	for i: int in range(8):
		var star := Node3D.new()
		var sa := (i / 8.0) * TAU + 0.2
		var base := Vector3(0, 1.0, 0)
		star.position = base + Vector3(cos(sa), 0.2 + 0.18 * sin(i * 2.6), sin(sa)) * 0.35
		# 十字两笔 / the cross strokes
		_box(star, Vector3(0.18, 0.05, 0.05), Vector3.ZERO, Color(1.0, 0.93, 0.62)).material_override = _star_mat
		_box(star, Vector3(0.05, 0.18, 0.05), Vector3.ZERO, Color(1.0, 0.93, 0.62)).material_override = _star_mat
		_box(star, Vector3(0.05, 0.05, 0.18), Vector3.ZERO, Color(1.0, 0.93, 0.62)).material_override = _star_mat
		add_child(star)
		_stars.append(star)
		var speed := 2.0 + 0.5 * cos(i * 1.8)
		_star_vels.append(Vector3(cos(sa), 0.9 + 0.3 * sin(i * 2.1), sin(sa)) * speed)
	# 旋转光环：一立一横 / spinning rings: one vertical, one horizontal
	_halo_big_mat = _glow(Color(0.75, 0.5, 1.0), 2.2)
	_halo_big_mat.albedo_color = Color(0.78, 0.55, 1.0, 0.8)
	_halo_big = _torus(self, 0.72, 0.05, Vector3(0, 1.0, 0), Color(0.78, 0.55, 1.0))
	_halo_big.material_override = _halo_big_mat
	_halo_big.rotation_degrees.x = 90.0   # 立起 / stand upright
	_halo_small_mat = _glow(Color(1.0, 0.88, 0.5), 1.8)
	_halo_small_mat.albedo_color = Color(1.0, 0.9, 0.6, 0.7)
	_halo_small = _torus(self, 0.5, 0.04, Vector3(0, 0.25, 0), Color(1.0, 0.9, 0.6))
	_halo_small.material_override = _halo_small_mat
	_halo_small.rotation_degrees.x = 90.0
	_halo_small.rotation_degrees.y = 60.0

func _process(d: float) -> void:
	## 中文：星星四散飞旋飘落、双环反向旋转上升、末期整体淡出。
	## English: stars scatter spinning and falling, the two rings spin
	##          oppositely while rising, and everything fades at the end.
	super._process(d)
	# 星星飞散 / stars scatter
	for i: int in range(_stars.size()):
		var star := _stars[i]
		star.position += _star_vels[i] * d
		_star_vels[i].y -= 1.4 * d   # 轻飘落 / gentle fall
		star.rotation_degrees.y += 170.0 * d
		star.rotation_degrees.x += 95.0 * d
		star.rotation_degrees.z += 60.0 * d
	# 光环旋转上升 / rings spin and rise
	_halo_big.rotation_degrees.y += 280.0 * d
	_halo_big.position.y += 1.1 * d
	_halo_small.rotation_degrees.y -= 210.0 * d
	_halo_small.position.y += 0.7 * d
	_halo_small.rotation_degrees.x = 90.0 + 25.0 * sin(_t * 2.2)
	# 末期淡出 / fade near the end
	var fade := clampf((life - _t) / 0.4, 0.0, 1.0)
	_star_mat.albedo_color.a = 0.95 * fade
	_star_mat.emission_energy_multiplier = 2.4 * fade
	_halo_big_mat.albedo_color.a = 0.8 * fade
	_halo_big_mat.emission_energy_multiplier = 2.2 * fade
	_halo_small_mat.albedo_color.a = 0.7 * fade
	_halo_small_mat.emission_energy_multiplier = 1.8 * fade
