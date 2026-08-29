extends "res://assets/scene_base.gd"
## @id   scene_snowfield
## @name 雪原 / Snowfield
## @category scene
## @tags scene,snow,winter,dead tree,icicle,场景,雪原,枯树,冰凌
## @desc 白雪原野：雪地雪丘、挂雪枯树、檐下冰凌、远山雪峰，_process 飘雪缓降。/ White snowfield: snowy floor and drifts, snow-capped dead trees, icicles under a ledge, distant peaks, snowflakes drifting down in _process.
## @usage preload("res://assets/scene_snowfield.gd").new()

var _t := 0.0
var _flakes: Array[MeshInstance3D] = []
var _flake_spd: Array[float] = []
var _flake_bx: Array[float] = []

func _ready() -> void:
	## 中文：雪地、雪丘、枯树、冰凌与飘雪 / snow floor, drifts, dead trees, icicles & falling snow
	## English: snow floor, drifts, dead trees, icicles & falling snow
	_ground(self, 110.0, 70.0, Color(0.9, 0.93, 0.97))
	# 远处雪峰 / distant snow peaks
	var m1 := _mountain(self, 26.0, 30.0, Color(0.62, 0.68, 0.78), true, 0.2, 14, 7)
	m1.position = Vector3(-45, 0, -52)
	var m2 := _mountain(self, 20.0, 22.0, Color(0.66, 0.71, 0.8), true, 0.2, 12, 6)
	m2.position = Vector3(38, 0, -55)
	# 雪丘 / snow drifts
	for hi in range(4):
		var hx := -36.0 + hi * 22.0 + _hash_noise(hi * 7, 1) * 8.0
		var hz := -18.0 + _hash_noise(hi * 11, 2) * 32.0
		var hr := 3.5 + absf(_hash_noise(hi * 13, 3)) * 4.0
		_sph(self, hr, Vector3(hx, -hr * 0.84, hz), Color(0.93, 0.95, 0.98), Vector3(1.7, 0.42, 1.2))
	# 枯树（挂雪枝）/ snow-capped dead trees
	_dead_tree(Vector3(-14, 0, 6), 3)
	_dead_tree(Vector3(8, 0, -10), 7)
	_dead_tree(Vector3(26, 0, 8), 11)
	# 冰凌岩檐 / icicle ledge
	_box(self, Vector3(3.2, 0.9, 1.2), Vector3(-28, 1.4, -8), Color(0.42, 0.44, 0.5))
	for k in range(5):
		var ic_r := 0.03 + absf(_hash_noise(k * 7, 4)) * 0.03
		var ic_h := 0.4 + absf(_hash_noise(k * 9, 5)) * 0.5
		var ice := _cyl(self, 0.0, ic_r, ic_h, Vector3(-29.2 + k * 0.6, 0.9 - ic_h * 0.5, -8.1), Color(0.72, 0.84, 0.94), Vector3(180, 0, 0), 0.1, 0.25, 6)
		var im := _mat(Color(0.72, 0.84, 0.94, 0.72), 0.1, 0.25)
		im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ice.material_override = im
	# 飘雪 / snowflakes
	for i in range(40):
		var bx := _hash_noise(i * 13, 6) * 30.0
		var bz := _hash_noise(i * 17, 7) * 22.0
		var by := absf(_hash_noise(i * 19, 8)) * 9.0
		var fk := _sph(self, 0.028 + absf(_hash_noise(i * 23, 9)) * 0.022, Vector3(bx, by, bz), Color(0.97, 0.98, 1.0))
		_flakes.append(fk)
		_flake_spd.append(0.8 + absf(_hash_noise(i * 29, 1)) * 0.8)
		_flake_bx.append(bx)

func _dead_tree(at: Vector3, sd: int) -> void:
	## 中文：挂雪枯树——主干+三横枝+雪帽 / dead tree — trunk, three branches, snow caps
	## English: dead tree — trunk, three branches, snow caps
	var bark := Color(0.24, 0.2, 0.17)
	var snow := Color(0.93, 0.95, 0.98)
	_cyl(self, 0.07, 0.14, 3.2, at + Vector3(0, 1.6, 0), bark, Vector3(0, 0, 4))
	# 干顶积雪 / snow on the trunk top
	_sph(self, 0.13, at + Vector3(0.05, 3.22, 0), snow, Vector3(1.3, 0.5, 1.1))
	var dirs: Array[Vector3] = [Vector3(1, 0.7, 0.2), Vector3(-0.6, 0.9, 0.7), Vector3(0.2, 1.1, -0.9)]
	for dvec: Vector3 in dirs:
		var dn := dvec.normalized()
		var bl := 1.2 + absf(_hash_noise(sd + int(dvec.x * 10.0), 1)) * 0.6
		var base := at + Vector3(0, 2.2, 0)
		var br := _cyl(self, 0.02, 0.045, bl, base + dn * (bl * 0.5), bark)
		br.quaternion = Quaternion(Vector3.UP, dn)
		# 枝上积雪 / snow caps on branches
		_sph(self, 0.09, base + dn * bl * 0.8, snow, Vector3(1.4, 0.5, 0.8))

func _process(d: float) -> void:
	## 中文：飘雪缓降并侧移，落地回卷天际 / snowflakes fall slowly, drifting sideways, recycled at the ground
	## English: snowflakes fall slowly, drifting sideways, recycled at the ground
	_t += d
	for i in range(_flakes.size()):
		var f: MeshInstance3D = _flakes[i]
		f.position.y -= _flake_spd[i] * d
		f.position.x = _flake_bx[i] + sin(_t * 0.8 + i * 1.7) * 0.6
		if f.position.y < 0.02:
			f.position.y = 8.5 + absf(_hash_noise(i * 31, 2)) * 1.5
