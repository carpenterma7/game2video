extends "res://assets/scene_base.gd"
## @id   scene_peach_garden_zh
## @name 桃园 / Peach Garden
## @category scene
## @tags scene,peach,garden,oath,spring,场景,桃园,结义,桃花
## @desc 桃园结义：桃树粉花团簇、石案香烛酒碗、竹篱围园，落英缤纷飘坠。/ Peach Garden oath: pink-blossomed trees, stone altar with incense and wine cups, bamboo fence, petals fluttering down.
## @usage preload("res://assets/scene_peach_garden_zh.gd").new()

var _t := 0.0
var _petals: Array[MeshInstance3D] = []
var _petal_spd: Array[float] = []
var _petal_bx: Array[float] = []
var _smoke: Array[MeshInstance3D] = []  ## 线香烟丝 / incense wisps

func _ready() -> void:
	## 中文：草地、桃树、结义石案、竹篱与落英 / lawn, peach trees, oath altar, fence & petals
	## English: lawn, peach trees, oath altar, fence & petals
	_ground(self, 46.0, 34.0, Color(0.4, 0.52, 0.26))
	# ===== 桃树 ×4 / four peach trees
	_peach(Vector3(-13, 0, -7), 3)
	_peach(Vector3(12, 0, -9), 8)
	_peach(Vector3(-15, 0, 7), 13)
	_peach(Vector3(15, 0, 8), 17)
	# ===== 结义石案 / stone oath altar
	var stone := Color(0.52, 0.52, 0.5)
	_box(self, Vector3(1.8, 0.12, 0.95), Vector3(0, 0.78, 0), Color(0.6, 0.6, 0.58))
	_box(self, Vector3(1.5, 0.66, 0.7), Vector3(0, 0.4, 0), stone)
	# 石凳 ×2 / stone stools
	_box(self, Vector3(0.45, 0.4, 0.45), Vector3(-1.6, 0.2, 0.4), stone)
	_box(self, Vector3(0.45, 0.4, 0.45), Vector3(1.6, 0.2, -0.4), stone)
	# 香炉（三足，缸体+炉沿）/ three-legged incense burner — bowl & rim
	_cyl(self, 0.12, 0.07, 0.26, Vector3(0, 0.99, 0), Color(0.55, 0.42, 0.3), Vector3.ZERO, 0.6, 0.5, 10)
	_torus(self, 0.11, 0.025, Vector3(0, 1.12, 0), Color(0.55, 0.42, 0.3), Vector3.ZERO, 0.6, 0.5)
	for k in range(3):
		var la := k / 3.0 * TAU + 0.5
		_cyl(self, 0.012, 0.012, 0.12, Vector3(cos(la) * 0.11, 0.92, sin(la) * 0.11), Color(0.5, 0.38, 0.27), Vector3(0, 0, 0), 0.6, 0.5, 6)
	# 香三炷+火头 / three incense sticks with glowing tips
	for k in range(3):
		var sx := -0.03 + k * 0.03
		var stick := _cyl(self, 0.004, 0.004, 0.3, Vector3(sx, 1.28, 0.02 - k * 0.02), Color(0.62, 0.5, 0.34), Vector3(4 - k * 4, 0, 3), 0.0, 0.8, 6)
		var tip := _sph(self, 0.008, Vector3(sx + 0.02, 1.44, 0.0), Color(1.0, 0.5, 0.15))
		tip.material_override = _glow(Color(1.0, 0.5, 0.15), 2.0)
	# 烟丝 ×2 / rising wisps
	for i in range(2):
		var w := _sph(self, 0.05, Vector3(0.0 + i * 0.03, 1.6, 0.0), Color(0.75, 0.75, 0.78))
		var wm := _mat(Color(0.75, 0.75, 0.78, 0.35), 0.0, 1.0)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		w.material_override = wm
		_smoke.append(w)
	# 酒碗 ×3 / wine cups
	for k in range(3):
		_cyl(self, 0.05, 0.035, 0.1, Vector3(-0.55 + k * 0.55, 0.91, 0.22), Color(0.3, 0.24, 0.2), Vector3.ZERO, 0.1, 0.6, 8)
	# ===== 竹篱（两侧 L 形）/ bamboo fence in an L
	var bamboo := Color(0.62, 0.62, 0.34)
	for k in range(11):
		_cyl(self, 0.035, 0.04, 0.95, Vector3(-14.0 + k * 2.8, 0.48, -13.5), bamboo, Vector3.ZERO, 0.0, 0.8, 6)
	for k in range(10):
		_cyl(self, 0.035, 0.04, 0.95, Vector3(-15.5, 0.48, -12.0 + k * 2.7), bamboo, Vector3.ZERO, 0.0, 0.8, 6)
	_box(self, Vector3(28.0, 0.05, 0.04), Vector3(0, 0.45, -13.5), bamboo * 0.9)
	_box(self, Vector3(28.0, 0.05, 0.04), Vector3(0, 0.78, -13.5), bamboo * 0.9)
	_box(self, Vector3(0.04, 0.05, 26.0), Vector3(-15.5, 0.45, 1.0), bamboo * 0.9)
	_box(self, Vector3(0.04, 0.05, 26.0), Vector3(-15.5, 0.78, 1.0), bamboo * 0.9)
	# 地上落瓣 / fallen petals on the lawn
	for i in range(8):
		_sph(self, 0.035, Vector3(_hash_noise(i * 7, 1) * 14.0, 0.02, _hash_noise(i * 11, 2) * 10.0),
			Color(0.96, 0.72, 0.78), Vector3(1.0, 0.3, 1.0))
	# 飘落花瓣 / fluttering petals
	for i in range(24):
		var bx := _hash_noise(i * 13, 3) * 18.0
		var bz := _hash_noise(i * 17, 4) * 14.0
		var by := 1.5 + absf(_hash_noise(i * 19, 5)) * 2.5
		var pt := _sph(self, 0.028, Vector3(bx, by, bz), Color(0.97, 0.7, 0.77))
		_petals.append(pt)
		_petal_spd.append(0.5 + absf(_hash_noise(i * 23, 6)) * 0.45)
		_petal_bx.append(bx)

func _peach(at: Vector3, sd: int) -> void:
	## 中文：一棵桃树——干、枝、粉花团 / one peach tree — trunk, branch, blossom clusters
	## English: one peach tree — trunk, branch, blossom clusters
	var trunk := Color(0.38, 0.24, 0.18)
	var pink := Color(0.96, 0.66, 0.75)
	var pink2 := Color(0.98, 0.8, 0.85)
	_cyl(self, 0.09, 0.16, 2.0, at + Vector3(0, 1.0, 0), trunk, Vector3(0, 0, _hash_noise(sd, 1) * 6.0))
	var bd := Vector3(0.5, 1.0, 0.25) if sd % 2 == 0 else Vector3(-0.45, 1.05, -0.2)
	var bdn := bd.normalized()
	var br := _cyl(self, 0.03, 0.06, 1.3, at + Vector3(0, 1.9, 0) + bdn * 0.6, trunk)
	br.quaternion = Quaternion(Vector3.UP, bdn)
	for ci in range(4):
		var cs := 0.55 + absf(_hash_noise(sd + ci, 2)) * 0.35
		_sph(self, cs, at + Vector3(0, 2.3, 0) + bdn * (0.5 + ci * 0.28)
			+ Vector3(_hash_noise(sd + ci, 3) * 0.3, _hash_noise(sd + ci, 4) * 0.15, _hash_noise(sd + ci, 5) * 0.3),
			pink if ci % 2 == 0 else pink2, Vector3(1.25, 0.9, 1.15))

func _process(d: float) -> void:
	## 中文：落英缤纷飘坠回卷、香烟袅袅 / petals flutter down and recycle, incense wisps rise
	## English: petals flutter down and recycle, incense wisps rise
	_t += d
	for i in range(_petals.size()):
		var p: MeshInstance3D = _petals[i]
		p.position.y -= _petal_spd[i] * d
		p.position.x = _petal_bx[i] + sin(_t * 1.6 + i * 1.3) * 0.8
		p.position.z += cos(_t * 1.1 + i) * d * 0.3
		if p.position.y < 0.03:
			p.position.y = 3.6 + absf(_hash_noise(i * 29, 7)) * 0.9
	for i in range(_smoke.size()):
		var s: MeshInstance3D = _smoke[i]
		s.position.y += d * 0.35
		s.scale = Vector3.ONE * (1.0 + (s.position.y - 1.6) * 0.25)
		if s.position.y > 3.0:
			s.position.y = 1.6
			s.scale = Vector3.ONE
