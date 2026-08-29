extends "res://assets/fx_base.gd"
## @id   fx_horse_dust
## @name 铁骑冲锋 / Cavalry Charge Dust
## @category fx
## @tags fx,cavalry,dust,charge,horde,特效,铁骑,冲锋,尘土
## @desc 铁骑冲锋：低矮宽幅尘墙滚滚推进、蹄尘飞点、碎石跳动如地面震颤。/ Cavalry charge: a low wide dust wall rolling forward, hoof-dust flecks bouncing, gravel leaping as if the ground shakes.
## @usage var fx := preload("res://assets/fx_horse_dust.gd").new(); fx.position = charge_line; add_child(fx)

var _wall: Array[MeshInstance3D] = []    ## 尘墙尘团 / dust wall billows
var _hoofs: Array[MeshInstance3D] = []   ## 蹄尘点 / hoof flecks
var _gravel: Array[MeshInstance3D] = []  ## 跳石 / leaping gravel
var _ft := 0.0                           ## 动画计时（避让基类 _t）/ anim timer (base owns _t)

func _ready() -> void:
	life = 2.7
	var dust := Color(0.62, 0.52, 0.38)
	var dust2 := Color(0.72, 0.62, 0.46)
	# ===== 尘墙（7 团大尘球低伏排开）/ dust wall — seven low billows in a row
	for i in range(7):
		var z := -3.6 + i * 1.2
		var sz := 0.55 + absf(sin(i * 2.3)) * 0.4
		var c := dust if i % 2 == 0 else dust2
		var puff := _sph(self, sz, Vector3(-0.4 * i, 0.35 + sz * 0.5, z), c, Vector3(1.5, 0.75, 1.0))
		var m := _glow(c, 0.28)
		puff.material_override = m
		_wall.append(puff)
	# 蹄尘点 / hoof-dust flecks near the ground
	for i in range(8):
		var hp := _sph(self, 0.08 + absf(sin(i * 3.1)) * 0.05, Vector3(-0.2 * (i % 4), 0.1, -3.0 + (i / 2.0) * 0.9), dust2)
		hp.material_override = _glow(dust2, 0.4)
		_hoofs.append(hp)
	# 跳动碎石 / leaping gravel
	for i in range(5):
		var gv := _box(self, Vector3(0.07, 0.05, 0.06), Vector3(0.3 + i * 0.35, 0.03, -2.2 + i * 1.1), Color(0.42, 0.38, 0.33))
		_gravel.append(gv)
	# 起手大面扬尘 / initial wide dust kick
	_smoke(self, Vector3(0, 0.3, 0), 22, dust, 1.1, 1.8, 0.8)

func _process(d: float) -> void:
	## 中文：尘墙推进、蹄尘跳溅、碎石震跳 / wall advances, flecks bounce, gravel leaps
	## English: wall advances, flecks bounce, gravel leaps
	_ft += d
	for i in range(_wall.size()):
		var p: MeshInstance3D = _wall[i]
		p.position.x += d * 3.4
		p.position.y = 0.4 + 0.2 * absf(sin(_ft * 5.0 + i * 1.7))
	for i in range(_hoofs.size()):
		var h: MeshInstance3D = _hoofs[i]
		h.position.x += d * 3.4
		h.position.y = 0.06 + absf(sin(_ft * 11.0 + i * 2.4)) * 0.3
	for i in range(_gravel.size()):
		var g: MeshInstance3D = _gravel[i]
		g.position.x += d * 3.4
		g.position.y = 0.03 + absf(sin(_ft * 16.0 + i * 2.0)) * 0.14
		g.rotation_degrees.z += d * 90.0
	super._process(d)
