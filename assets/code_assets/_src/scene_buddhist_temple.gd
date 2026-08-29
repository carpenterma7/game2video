extends "res://assets/scene_base.gd"
## @id scene_buddhist_temple
## @name 大雷音寺 / Great Thunder-Monastery
## @category scene
## @tags scene,temple,pagoda,lotus,incense,west,场景,寺院,宝塔,莲花,香炉,西游记
## @desc 西天圣地大雷音寺：白玉台基、金瓦大殿飞檐翘角、七级宝塔、莲台、青铜香炉青烟袅袅、经幡微摆。
## @usage var s := preload("res://assets/scene_buddhist_temple.gd").new(); add_child(s)

var _incense: Array[MeshInstance3D] = []    ## 青烟烟团 / incense smoke puffs
var _incense_ph: Array[float] = []
var _incense_scales: Array[float] = []
var _banners: Array[MeshInstance3D] = []    ## 经幡 / prayer banners
var _banner_ph: Array[float] = []
var _buddha_mat: StandardMaterial3D         ## 佛光光柱材质 / buddha halo material
var _tem_t := 0.0

const JADE := Color(0.90, 0.92, 0.95)        ## 白玉 / white jade
const REDWALL := Color(0.55, 0.15, 0.11)     ## 红墙 / red walls
const GOLDTILE := Color(0.93, 0.74, 0.30)    ## 金瓦 / golden tiles

func _ready() -> void:
	## 中文：组合构建大雷音寺——台基玉阶、金顶大殿、宝塔、莲台、香炉、经幡与佛光。
	## English: compose the monastery — jade stairs, golden-roofed hall,
	##          pagoda, lotus seat, incense burner, banners and halo light.
	# 佛光暖照 / warm divine lighting
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 15.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.65)
	sun.light_energy = 1.4
	add_child(sun)
	# 三层台基 / three-tier platform
	_box(self, Vector3(36.0, 1.1, 22.0), Vector3(0.0, 0.55, -3.0), JADE)
	_box(self, Vector3(32.0, 0.9, 19.0), Vector3(0.0, 1.55, -4.0), Color(0.93, 0.94, 0.97))
	_box(self, Vector3(27.0, 0.8, 16.0), Vector3(0.0, 2.4, -5.0), JADE)
	# 正面大台阶 / grand frontal stairs
	for i: int in range(11):
		_box(self, Vector3(9.0, 0.2, 0.55), Vector3(0.0, 0.12 + i * 0.36, 8.4 - i * 0.62), JADE)
	# ===== 金顶大殿 / golden-roofed great hall =====
	var hall := Node3D.new()
	hall.position = Vector3(0.0, 2.8, -8.0)
	add_child(hall)
	_box(hall, Vector3(22.0, 0.6, 12.5), Vector3(0.0, 0.3, 0.0), JADE)          ## 须弥座 / plinth
	_box(hall, Vector3(20.0, 5.2, 11.0), Vector3(0.0, 3.2, 0.0), REDWALL)       ## 殿身 / hall body
	# 前廊柱 6 根 / six front columns
	for i: int in range(6):
		_cyl(hall, 0.26, 0.3, 5.0, Vector3(-8.2 + i * 3.28, 2.9, 5.6), REDWALL)
		_cyl(hall, 0.4, 0.4, 0.2, Vector3(-8.2 + i * 3.28, 0.5, 5.6), JADE)     ## 柱础 / plinth
	# 白墙裙与窗棂 / white skirt and lattice windows
	_box(hall, Vector3(20.4, 0.5, 11.4), Vector3(0.0, 1.05, 0.0), JADE)
	for i: int in range(4):
		_box(hall, Vector3(0.9, 1.8, 0.1), Vector3(-7.0 + i * 4.7, 3.3, 5.56), Color(0.9, 0.85, 0.7))
		_box(hall, Vector3(1.1, 0.08, 0.12), Vector3(-7.0 + i * 4.7, 4.0, 5.56), GOLDTILE)
		_box(hall, Vector3(0.08, 1.9, 0.12), Vector3(-7.0 + i * 4.7, 3.3, 5.56), GOLDTILE)
	# 下檐：琉璃金瓦 + 瓦垄 + 檐口 / lower roof with tile ridges
	_box(hall, Vector3(23.0, 0.55, 13.8), Vector3(0.0, 6.2, 0.0), GOLDTILE, Vector3(-6.0, 0.0, 0.0))
	for j: int in range(9):
		_box(hall, Vector3(0.2, 0.15, 12.8), Vector3(-10.0 + j * 2.5, 6.55, 0.0), Color(0.85, 0.62, 0.22), Vector3(-6.0, 0.0, 0.0))
	_box(hall, Vector3(22.6, 0.2, 0.4), Vector3(0.0, 5.85, 6.6), Color(0.85, 0.62, 0.22))
	# 殿身束腰 / waist band
	_box(hall, Vector3(20.4, 0.35, 11.4), Vector3(0.0, 5.75, 0.0), Color(0.75, 0.2, 0.14))
	# 上檐 / upper roof
	_box(hall, Vector3(16.5, 0.5, 10.0), Vector3(0.0, 8.6, 0.0), GOLDTILE, Vector3(-7.0, 0.0, 0.0))
	for j: int in range(7):
		_box(hall, Vector3(0.2, 0.14, 9.2), Vector3(-7.2 + j * 2.4, 8.92, 0.0), Color(0.85, 0.62, 0.22), Vector3(-7.0, 0.0, 0.0))
	# 飞檐翘角四角 / upturned corner eaves
	for c in [[-11.3, 6.4], [11.3, 6.4], [-8.0, 8.8], [8.0, 8.8]]:
		var cx: float = c[0]
		var cy: float = c[1]
		_box(hall, Vector3(2.0, 0.16, 1.0), Vector3(cx * 1.04, cy + 0.5, 3.6), GOLDTILE,
			Vector3(0.0, 0.0, 26.0 if cx < 0.0 else -26.0))
		_sph(hall, 0.18, Vector3(cx * 1.1, cy + 0.85, 3.9), REDWALL)
	# 正脊 + 鸱吻 + 宝珠 / ridge, owl-finials and the orb
	_box(hall, Vector3(17.0, 0.45, 0.5), Vector3(0.0, 9.4, 0.0), GOLDTILE)
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		_cyl(hall, 0.12, 0.22, 1.1, Vector3(side * 8.6, 9.9, 0.0), Color(0.85, 0.62, 0.22))
	var orb := _sph(hall, 0.4, Vector3(0.0, 10.1, 0.0), GOLDTILE)
	var om: StandardMaterial3D = orb.material_override
	om.emission_enabled = true
	om.emission = GOLDTILE
	om.emission_energy_multiplier = 1.8
	# ===== 七级宝塔 / seven-story pagoda =====
	var pagoda := Node3D.new()
	pagoda.position = Vector3(15.0, 2.8, -6.0)
	add_child(pagoda)
	_box(pagoda, Vector3(3.6, 0.7, 3.6), Vector3(0.0, 0.35, 0.0), JADE)
	for i: int in range(7):
		var wdt := 2.9 - i * 0.3
		var yy := 0.7 + 1.0 * i + 0.5
		_box(pagoda, Vector3(wdt, 0.95, wdt), Vector3(0.0, yy, 0.0), REDWALL)
		_box(pagoda, Vector3(wdt + 0.95, 0.22, wdt + 0.95), Vector3(0.0, yy + 0.58, 0.0), GOLDTILE)
		# 檐角小翘 / small corner flips
		for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			_box(pagoda, Vector3(0.5, 0.1, 0.3),
				Vector3(c[0] * (wdt + 0.8) * 0.55, yy + 0.68, c[1] * (wdt + 0.8) * 0.55), GOLDTILE)
		_box(pagoda, Vector3(0.5, 0.5, 0.5), Vector3(0.0, yy + 0.85, -wdt * 0.5 - 0.25), Color(0.92, 0.9, 0.8))  ## 塔门龛 / niche
	# 塔刹：金柱 + 三珠 + 尖锥 / golden spire with orbs and cone
	var spire_h := 1.9
	_cyl(pagoda, 0.06, 0.09, spire_h, Vector3(0.0, 8.2 + spire_h * 0.5, 0.0), GOLDTILE)
	for i: int in range(3):
		var b := _sph(pagoda, 0.22 - i * 0.04, Vector3(0.0, 8.5 + i * 0.45, 0.0), GOLDTILE)
		var bm: StandardMaterial3D = b.material_override
		bm.emission_enabled = true
		bm.emission = GOLDTILE
		bm.emission_energy_multiplier = 1.2
	_cyl(pagoda, 0.01, 0.13, 0.5, Vector3(0.0, 9.9, 0.0), GOLDTILE)
	# ===== 莲花座 / lotus seat =====
	var lotus := Node3D.new()
	lotus.position = Vector3(-13.0, 2.8, 2.0)
	add_child(lotus)
	_cyl(lotus, 1.7, 1.9, 0.3, Vector3(0.0, 0.15, 0.0), JADE)   ## 底盘 / base disc
	# 外圈 10 瓣 / outer 10 petals
	for i: int in range(10):
		var a := (i / 10.0) * TAU
		_box(lotus, Vector3(0.6, 0.5, 0.22),
			Vector3(cos(a) * 1.35, 0.45, sin(a) * 1.35), Color(0.95, 0.58, 0.68),
			Vector3(28.0, rad_to_deg(-a) + 90.0, 0.0))
	# 内圈 8 瓣 / inner 8 petals
	for i: int in range(8):
		var a := (i / 8.0) * TAU + 0.39
		_box(lotus, Vector3(0.5, 0.45, 0.18),
			Vector3(cos(a) * 0.85, 0.62, sin(a) * 0.85), Color(0.97, 0.68, 0.75),
			Vector3(18.0, rad_to_deg(-a) + 90.0, 0.0))
	# 中央莲台 / central golden pad
	var pad := _cyl(lotus, 0.75, 0.85, 0.28, Vector3(0.0, 0.78, 0.0), GOLDTILE)
	var padm: StandardMaterial3D = pad.material_override
	padm.emission_enabled = true
	padm.emission = GOLDTILE
	padm.emission_energy_multiplier = 0.6
	# ===== 青铜香炉 / bronze incense burner =====
	var burner := Node3D.new()
	burner.position = Vector3(0.0, 2.8, 6.5)
	add_child(burner)
	var bronze := Color(0.62, 0.48, 0.22)
	_cyl(burner, 0.78, 0.85, 1.0, Vector3(0.0, 0.85, 0.0), bronze)        ## 炉身 / body
	_cyl(burner, 0.5, 0.55, 0.25, Vector3(0.0, 0.25, 0.0), bronze)        ## 束腰 / waist
	_cyl(burner, 0.9, 0.9, 0.12, Vector3(0.0, 1.4, 0.0), bronze)          ## 口沿 / rim
	for i: int in range(3):                                                ## 三足 / three legs
		var a := i * 2.094 + 0.5
		_cyl(burner, 0.09, 0.13, 0.55, Vector3(cos(a) * 0.75, 0.28, sin(a) * 0.75), bronze,
			Vector3(18.0 * cos(a), 0.0, -18.0 * sin(a)))
	for s: int in range(2):                                                ## 双耳 / ears
		var side := 1.0 if s == 0 else -1.0
		_torus(burner, 0.16, 0.05, Vector3(side * 0.88, 1.5, 0.0), bronze, Vector3(0.0, 90.0, 0.0))
	# 青烟 / incense smoke
	var smoke_mat := _mat(Color(0.72, 0.8, 0.78, 0.4))
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i: int in range(6):
		var ph := (i / 6.0) * TAU
		var puff := _sph(burner, 0.16 + 0.06 * sin(i * 2.3),
			Vector3(0.15 * sin(i * 2.6), 1.7 + i * 0.5, 0.1 * cos(i * 2.1)), Color(0.72, 0.8, 0.78, 0.4))
		puff.material_override = smoke_mat
		_incense.append(puff)
		_incense_ph.append(ph)
		_incense_scales.append(1.0)
	# ===== 经幡杆 / prayer banner poles =====
	for i: int in range(2):
		var bx := -7.0 if i == 0 else 7.0
		_cyl(self, 0.07, 0.1, 5.2, Vector3(bx, 5.4, 9.0), bronze)
		_sph(self, 0.15, Vector3(bx, 8.1, 9.0), GOLDTILE)
		var banner := _box(self, Vector3(0.55, 1.7, 0.05), Vector3(bx + 0.38, 7.0, 9.0), Color(0.9, 0.82, 0.6))
		var bmat: StandardMaterial3D = banner.material_override
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.albedo_color = Color(0.92, 0.85, 0.65, 0.95)
		# 幡面彩条 / colored strips on the banner
		_box(self, Vector3(0.4, 0.12, 0.06), Vector3(bx + 0.38, 7.6, 9.02), REDWALL)
		_box(self, Vector3(0.4, 0.12, 0.06), Vector3(bx + 0.38, 7.1, 9.02), Color(0.25, 0.45, 0.6))
		_banners.append(banner)
		_banner_ph.append(i * 1.7)
	# 殿后佛光 / buddha halo behind the hall
	var halo := _cyl(self, 2.6, 2.6, 9.0, Vector3(0.0, 7.5, -14.5), Color(1.0, 0.9, 0.6))
	_buddha_mat = _glow(Color(1.0, 0.92, 0.6), 1.4)
	_buddha_mat.albedo_color = Color(1.0, 0.93, 0.65, 0.16)
	halo.material_override = _buddha_mat

func _process(d: float) -> void:
	## 中文：青烟袅袅上升膨胀、经幡随风微摆、佛光呼吸。
	## English: incense smoke rises and swells, banners sway, halo breathes.
	_tem_t += d
	for i: int in range(_incense.size()):
		var puff := _incense[i]
		var ph := _incense_ph[i]
		puff.position.y += 0.4 * d
		puff.position.x = 0.15 * sin(_tem_t * 0.9 + ph) + fposmod(ph * 3.1, 0.3)
		_incense_scales[i] += 0.3 * d
		puff.scale = Vector3.ONE * _incense_scales[i]
		if puff.position.y > 4.6:
			puff.position.y = 1.6
			_incense_scales[i] = 1.0
	for i: int in range(_banners.size()):
		var b := _banners[i]
		b.rotation_degrees.z = 6.0 * sin(_tem_t * 1.2 + _banner_ph[i])
		b.rotation_degrees.y = 4.0 * sin(_tem_t * 0.8 + _banner_ph[i])
	_buddha_mat.emission_energy_multiplier = 1.4 + 0.35 * sin(_tem_t * 1.1)
