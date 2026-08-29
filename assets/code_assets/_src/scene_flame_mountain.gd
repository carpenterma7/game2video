extends "res://assets/scene_base.gd"
## @id scene_flame_mountain
## @name 火焰山 / Flaming Mountain
## @category scene
## @tags scene,fire,lava,volcano,west,场景,火焰山,岩浆,焦土,西游记
## @desc 八百里火焰山：赤红无雪的嶙峋山体、辐射状地面裂纹与岩浆暗光、烧焦枯树、火星升腾烟柱翻滚。
## @usage var s := preload("res://assets/scene_flame_mountain.gd").new(); add_child(s)

var _embers: Array[MeshInstance3D] = []      ## 升腾火星 / rising embers
var _ember_ph: Array[float] = []
var _smokes: Array[MeshInstance3D] = []      ## 翻滚烟团 / rolling smoke puffs
var _smoke_ph: Array[float] = []
var _smoke_scales: Array[float] = []
var _lava_mats: Array[StandardMaterial3D] = []  ## 岩浆发光条 / lava strips
var _fire_t := 0.0

const SCORCH := Color(0.30, 0.10, 0.06)     ## 焦土 / scorched earth

func _ready() -> void:
	## 中文：组合构建火焰山——赤红三峰、辐射裂纹、岩浆缝、枯树、火星与烟柱。
	## English: compose the Flaming Mountain — three red peaks, radial
	##          cracks, lava seams, charred trees, embers and smoke.
	# 暖红环境光 / warm red lighting
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62.0, -20.0, 0.0)
	sun.light_color = Color(1.0, 0.55, 0.3)
	sun.light_energy = 1.1
	add_child(sun)
	var glow_light := OmniLight3D.new()
	glow_light.position = Vector3(0.0, 4.0, 4.0)
	glow_light.light_color = Color(1.0, 0.4, 0.12)
	glow_light.light_energy = 1.6
	glow_light.omni_range = 34.0
	add_child(glow_light)
	# 焦土地面 / scorched ground
	_ground(self, 95.0, 85.0, SCORCH, 0.92)
	# 赤红山体：主峰 + 两辅（无雪、高嶙峋度）/ red peaks (no snow, jagged)
	var main_peak := _mountain(self, 27.0, 54.0, Color(0.52, 0.14, 0.08), false, 0.34, 20, 10)
	main_peak.position = Vector3(0.0, 0.0, -28.0)
	var left_peak := _mountain(self, 15.0, 30.0, Color(0.42, 0.10, 0.06), false, 0.26)
	left_peak.position = Vector3(-33.0, 0.0, -50.0)
	var right_peak := _mountain(self, 12.0, 22.0, Color(0.46, 0.12, 0.07), false, 0.24)
	right_peak.position = Vector3(27.0, 0.0, -56.0)
	# 山脚碎石坡 / talus at the peak feet
	for i: int in range(7):
		_sph(self, 0.6 + 0.4 * sin(i * 2.2), Vector3(-9.0 + i * 3.1, 0.3, -8.0 + 1.5 * sin(i * 1.8)),
			Color(0.24, 0.08, 0.05), Vector3(1.0, 0.7, 0.9), 0.0, 0.98)
	# 中心焦黑盘 + 岩浆池 / charred disc and lava pool at the center
	_cyl(self, 3.2, 3.2, 0.1, Vector3(0.0, 0.05, 3.0), Color(0.07, 0.03, 0.02))
	var lava_pool := _cyl(self, 1.25, 1.25, 0.14, Vector3(0.0, 0.07, 3.0), Color(1.0, 0.42, 0.1))
	var lp_mat := _glow(Color(1.0, 0.4, 0.08), 2.6)
	lp_mat.albedo_color = Color(1.0, 0.45, 0.1, 0.92)
	lava_pool.material_override = lp_mat
	_lava_mats.append(lp_mat)
	# 辐射裂纹：深色窄盒 + 部分岩浆亮条 / radial cracks with lava-lit seams
	for i: int in range(12):
		var a := (i / 12.0) * TAU + 0.2
		var in_r := 3.3
		var out_r := 10.0 + 6.0 * absf(sin(i * 2.6))
		var mid := Vector3(cos(a) * (in_r + out_r) * 0.5, 0.04, 3.0 + sin(a) * (in_r + out_r) * 0.5)
		var rot := Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0)
		var cl := out_r - in_r
		_box(self, Vector3(cl, 0.06, 0.14 + 0.08 * sin(i * 3.3)), mid, Color(0.06, 0.02, 0.015), rot)
		if i % 3 == 0:
			var lava := _box(self, Vector3(cl * 0.42, 0.05, 0.09),
				Vector3(cos(a) * (in_r + cl * 0.45), 0.06, 3.0 + sin(a) * (in_r + cl * 0.45)),
				Color(1.0, 0.45, 0.1), rot)
			var lm := _glow(Color(1.0, 0.42, 0.08), 1.8)
			lm.albedo_color = Color(1.0, 0.45, 0.1, 0.85)
			lava.material_override = lm
			_lava_mats.append(lm)
	# 烧焦枯树 / charred dead trees
	_dead_tree(Vector3(-14.0, 0.0, 12.0), 3.2)
	_dead_tree(Vector3(11.0, 0.0, 15.0), 2.6)
	_dead_tree(Vector3(-22.0, 0.0, -6.0), 2.8)
	# 升腾火星 / rising embers
	var ember_mat := _glow(Color(1.0, 0.6, 0.2), 3.0)
	ember_mat.albedo_color = Color(1.0, 0.62, 0.2, 0.9)
	for i: int in range(26):
		var ph := (i / 26.0) * TAU
		var e := _sph(self, 0.045 + 0.02 * sin(i * 2.9),
			Vector3(-12.0 + fposmod(ph * 7.9, 26.0), 0.2 + fposmod(ph * 5.7, 6.0), -6.0 + fposmod(ph * 6.3, 18.0)),
			Color(1.0, 0.6, 0.2))
		e.material_override = ember_mat
		_embers.append(e)
		_ember_ph.append(ph)
	# 翻滚烟团 / rolling smoke columns
	var smoke_mat := _mat(Color(0.16, 0.14, 0.13, 0.45))
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.rim_enabled = true
	smoke_mat.rim = 0.05
	for i: int in range(6):
		var ph := (i / 6.0) * TAU
		var s := _sph(self, 0.8 + 0.3 * sin(i * 2.1),
			Vector3(-10.0 + fposmod(ph * 6.1, 22.0), 1.2 + fposmod(ph * 3.9, 4.0), -8.0 + fposmod(ph * 5.3, 12.0)),
			Color(0.16, 0.14, 0.13, 0.45))
		s.material_override = smoke_mat
		_smokes.append(s)
		_smoke_ph.append(ph)
		_smoke_scales.append(1.0)

func _dead_tree(pos: Vector3, h: float) -> void:
	## 中文：烧焦枯树——两段歪干 + 短黑枯枝 / charred tree — crooked trunk and stubs
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var p0 := Vector3(0.0, 0.0, 0.0)
	var p1 := Vector3(0.35, h * 0.55, 0.1)
	var p2 := Vector3(0.1, h, -0.25)
	_limb(root, p0, p1, 0.14, Color(0.09, 0.06, 0.05))
	_limb(root, p1, p2, 0.09, Color(0.09, 0.06, 0.05))
	_limb(root, p1, Vector3(0.95, h * 0.78, 0.45), 0.05, Color(0.08, 0.05, 0.04))
	_limb(root, p2, Vector3(-0.6, h * 1.1, -0.5), 0.04, Color(0.08, 0.05, 0.04))
	_limb(root, p2, Vector3(0.4, h * 1.22, 0.2), 0.035, Color(0.08, 0.05, 0.04))

func _limb(p: Node, a: Vector3, b: Vector3, r: float, col: Color) -> MeshInstance3D:
	## 中文：连接两点的圆柱（四元数对齐）/ cylinder between two points (quaternion-aligned)
	var mid := (a + b) * 0.5
	var len := a.distance_to(b) + r * 0.2
	var mi := _cyl(p, r * 0.7, r, len, mid, col)
	mi.position = mid
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() < 0.001:
		if dir.y < 0.0:
			mi.quaternion = Quaternion(Vector3(1.0, 0.0, 0.0), PI)
	else:
		mi.quaternion = Quaternion(axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	return mi

func _process(d: float) -> void:
	## 中文：火星上浮漂移、烟团上升膨胀、岩浆暗光呼吸。
	## English: embers drift upward, smoke rises and swells, lava glows breathe.
	_fire_t += d
	for i: int in range(_embers.size()):
		var e := _embers[i]
		var ph := _ember_ph[i]
		e.position.y += (0.7 + 0.35 * sin(ph)) * d
		e.position.x += sin(_fire_t * 1.3 + ph * 2.0) * 0.4 * d
		e.position.z += cos(_fire_t * 1.1 + ph) * 0.25 * d
		if e.position.y > 6.5:
			e.position.y = 0.15
			e.position.x = -12.0 + fposmod(ph * 7.9, 26.0)
			e.position.z = -6.0 + fposmod(ph * 6.3, 18.0)
	for i: int in range(_smokes.size()):
		var s := _smokes[i]
		s.position.y += 0.55 * d
		_smoke_scales[i] += 0.22 * d
		s.scale = Vector3.ONE * _smoke_scales[i]
		if s.position.y > 8.5:
			s.position.y = 1.1
			_smoke_scales[i] = 1.0
	var breathe := 1.8 + 0.5 * sin(_fire_t * 2.3)
	for lm: StandardMaterial3D in _lava_mats:
		lm.emission_energy_multiplier = breathe
