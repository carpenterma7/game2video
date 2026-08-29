extends "res://assets/scene_base.gd"
## @id   celestial_sun_moon
## @name 日月天体 / Sun & Moon
## @category scene
## @tags scene,sky,sun,moon,celestial,glow,light,场景,天空,太阳,月亮,天体,发光
## @desc 可切换天体：mode="sun" 炽亮金球+三层半透光晕+八道辐射光芒；mode="moon" 灰白玉盘+环形山群+柔清辉光环；均内置 OmniLight3D，_process 缓慢脉动。
## @usage var c := preload("res://assets/celestial_sun_moon.gd").new(); c.mode = "moon"; add_child(c)

@export var mode := "sun":
	set(v):
		mode = "moon" if v == "moon" else "sun"
		if is_node_ready():
			_rebuild()

var _t := 0.0
var _lamp_base := 1.0
var _body := Node3D.new()
# 中文：延迟到 _build_sun/_build_moon 中创建，避免声明处实例无人挂载/释放而泄漏
# English: created lazily in _build_sun/_build_moon, so the initial instance is never orphaned/leaked
var _lamp: OmniLight3D = null
var _halos: Array[MeshInstance3D] = []

func _ready() -> void:
	## 中文：挂载天体容器并按模式构建 / mount the body container and build by mode
	## English: mount the body container and build by mode
	_body.name = "Celestial"
	add_child(_body)
	_rebuild()

func _process(d: float) -> void:
	## 中文：光晕呼吸式脉动，灯能随波动 / halos breathe, lamp energy flickers gently
	## English: halos breathe, lamp energy flickers gently
	_t += d
	var pulse := 1.0 + sin(_t * 0.9) * 0.035
	for hi in range(_halos.size()):
		_halos[hi].scale = Vector3.ONE * pulse * (1.0 + hi * 0.04)
	_lamp.light_energy = _lamp_base + sin(_t * 2.1) * 0.18

func _rebuild() -> void:
	## 中文：清空重建（切模式用）/ clear & rebuild (mode switch)
	## English: clear & rebuild (mode switch)
	for c in _body.get_children():
		_body.remove_child(c)
		c.free()
	_halos.clear()
	if mode == "moon":
		_build_moon()
	else:
		_build_sun()

func _build_sun() -> void:
	## 中文：太阳——炽亮核心+三重光晕+八道光芒+暖光源
	## English: sun — blazing core, triple halo, eight rays, warm light
	var core := _sph(_body, 1.5, Vector3.ZERO, Color(1.0, 0.95, 0.78))
	core.material_override = _glow(Color(1.0, 0.93, 0.70), 5.0)
	var halo_cols: Array[Color] = [
		Color(1.0, 0.85, 0.50, 0.38),
		Color(1.0, 0.75, 0.42, 0.18),
		Color(1.0, 0.68, 0.35, 0.08),
	]
	for hi in range(3):
		var hc: Color = halo_cols[hi]
		var halo := _sph(_body, 2.2 + hi * 1.05, Vector3.ZERO, hc)
		halo.material_override = _glow(hc, 1.6 - hi * 0.35)
		_halos.append(halo)
	# 中文：八道辐射光芒（长短相间）/ eight radiating rays, alternating lengths
	for ri in range(8):
		var a := ri * TAU / 8.0 + 0.39
		var l := 5.6 if ri % 2 == 0 else 3.6
		var dirv := Vector3(cos(a), sin(a), 0.0)
		var ray := _box(_body, Vector3(l, 0.07, 0.07), dirv * (1.55 + l * 0.5), Color(1.0, 0.85, 0.5))
		ray.rotation_degrees.z = rad_to_deg(a)
		ray.material_override = _glow(Color(1.0, 0.85, 0.50, 0.30), 1.8)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.92, 0.72)
	_lamp.light_energy = 3.0
	_lamp.omni_range = 90.0
	_lamp_base = 3.0
	_body.add_child(_lamp)

func _build_moon() -> void:
	## 中文：月亮——灰白玉盘+环形山暗斑+月海+清辉双层晕+冷光源
	## English: moon — pale disc, crater spots, lunar seas, twin glow shells, cool light
	var core := _sph(_body, 1.25, Vector3.ZERO, Color(0.88, 0.89, 0.93))
	var cm := _mat(Color(0.88, 0.89, 0.93), 0.0, 0.9)
	cm.emission_enabled = true
	cm.emission = Color(0.70, 0.74, 0.85)
	cm.emission_energy_multiplier = 0.35
	core.material_override = cm
	# 中文：环形山——沉入表面的暗色圆斑 / craters as dark lenses sunk into the surface
	var craters: Array[Vector3] = [
		Vector3(0.35, 0.42, 1.08), Vector3(-0.50, 0.20, 0.95), Vector3(0.15, -0.45, 1.10),
		Vector3(-0.30, -0.25, 0.98), Vector3(0.62, -0.10, 0.85), Vector3(-0.15, 0.75, 0.80),
		Vector3(0.85, 0.30, 0.50),
	]
	for ci in range(craters.size()):
		var n: Vector3 = craters[ci]
		n = n.normalized()
		var r := 0.09 + absf(_hash_noise(ci * 31, 7)) * 0.10
		_sph(_body, r, n * (1.25 - r * 0.55), Color(0.62, 0.64, 0.72))
	# 中文：两块更大的月海暗斑 / two larger lunar-maria patches
	for si in range(2):
		var sn := Vector3(0.30 - si * 0.75, 0.10 + si * 0.28, 0.95 - si * 0.3).normalized()
		_sph(_body, 0.26, sn * 1.08, Color(0.70, 0.72, 0.79))
	# 中文：柔和清辉双层晕 / soft twin glow shells
	var h1c := Color(0.85, 0.90, 1.0, 0.25)
	var h2c := Color(0.80, 0.87, 1.0, 0.10)
	var h1 := _sph(_body, 1.9, Vector3.ZERO, h1c)
	h1.material_override = _glow(h1c, 0.9)
	var h2 := _sph(_body, 2.6, Vector3.ZERO, h2c)
	h2.material_override = _glow(h2c, 0.5)
	_halos.append(h1)
	_halos.append(h2)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.70, 0.78, 0.95)
	_lamp.light_energy = 1.4
	_lamp.omni_range = 65.0
	_lamp_base = 1.4
	_body.add_child(_lamp)
