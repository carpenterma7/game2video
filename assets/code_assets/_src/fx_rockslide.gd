extends "res://assets/fx_base.gd"
## @id   fx_rockslide
## @name 落石滚木 / Rockslide & Rolling Logs
## @category fx
## @tags fx,rockslide,rocks,logs,dust,特效,落石,滚木,山崩
## @desc 岩块自高处弹跳滚落、落地扬尘，断木翻滚坠下。/ Boulders bounce down from above kicking up dust, while broken logs tumble after them.
## @usage var fx := preload("res://assets/fx_rockslide.gd").new(); fx.position = cliff_base; add_child(fx)

var _rocks: Array[MeshInstance3D] = []
var _rock_v: Array[Vector3] = []   ## 岩块速度 / rock velocities
var _rock_r: Array[float] = []     ## 反弹半径 / bounce radius
var _logs: Array[MeshInstance3D] = []
var _log_v: Array[Vector3] = []
var _log_spin: Array[float] = []

func _ready() -> void:
	life = 3.4
	var rock_col := Color(0.46, 0.43, 0.39)
	# 岩块 ×6 / six boulders
	for i in range(6):
		var rs := 0.22 + absf(sin(i * 2.7)) * 0.3
		var rk := _box(self, Vector3(rs * 1.3, rs, rs * 1.1),
			Vector3(-1.2 + i * 0.5, 5.2 + (i % 3) * 0.8, sin(i * 1.9) * 0.8), rock_col,
			Vector3(sin(i * 13.0) * 30.0, i * 47.0, cos(i * 7.0) * 30.0))
		rk.scale = Vector3(1.0, 0.85, 1.05)
		_rocks.append(rk)
		_rock_r.append(rs * 0.5)
		_rock_v.append(Vector3(0.9 + (i % 3) * 0.5, -1.0 - i * 0.2, 0.4 * (1.0 if i % 2 == 0 else -1.0)))
	# 断木 ×2 / two broken logs
	for i in range(2):
		var lg := _cyl(self, 0.13, 0.16, 1.5, Vector3(0.4 + i * 0.8, 5.6 + i * 0.6, -0.4 + i * 0.8),
			Color(0.4, 0.28, 0.16), Vector3(0, 0, 90 + i * 25))
		_logs.append(lg)
		_log_v.append(Vector3(1.1 + i * 0.4, -0.6, 0.5 - i * 0.9))
		_log_spin.append(220.0 + i * 80.0)
	# 源头尘雾 / source dust
	_smoke(self, Vector3(0, 5.0, 0), 14, Color(0.55, 0.5, 0.42), 1.0, 1.4, 0.6)

func _process(d: float) -> void:
	## 中文：岩块抛物线+反弹扬尘、断木翻滚 / rocks follow parabolas & bounce with dust; logs tumble
	## English: rocks follow parabolas & bounce with dust; logs tumble
	for i in range(_rocks.size()):
		var rk: MeshInstance3D = _rocks[i]
		var v: Vector3 = _rock_v[i]
		var rad: float = _rock_r[i]
		v.y -= 9.8 * d
		rk.position += v * d
		rk.rotation_degrees.x += d * 140.0
		rk.rotation_degrees.z += d * 95.0
		if rk.position.y <= rad and v.y < 0.0:
			rk.position.y = rad
			v.y = -v.y * 0.42
			v.x *= 0.75
			v.z *= 0.75
			_smoke(self, rk.position, 5, Color(0.58, 0.52, 0.44), 0.7, 0.6, 0.3)
		_rock_v[i] = v
	for i in range(_logs.size()):
		var lg: MeshInstance3D = _logs[i]
		var lv: Vector3 = _log_v[i]
		lv.y -= 9.8 * d
		lg.position += lv * d
		lg.rotation_degrees.x += d * _log_spin[i]
		if lg.position.y <= 0.16 and lv.y < 0.0:
			lg.position.y = 0.16
			lv.y = -lv.y * 0.3
			lv.x *= 0.7
		_log_v[i] = lv
	super._process(d)
