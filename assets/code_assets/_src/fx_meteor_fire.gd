extends "res://assets/fx_base.gd"
## @id   fx_meteor_fire
## @name 流星火雨 / Meteor Fire Rain
## @category fx
## @tags fx,meteor,fireball,rain,explosion,特效,流星,火雨,火球
## @desc 多枚火球拖尾斜向坠落，落地爆燃火环腾烟。/ Several tailed fireballs plunge diagonally and burst into flame rings and smoke on impact.
## @usage var fx := preload("res://assets/fx_meteor_fire.gd").new(); fx.position = target; add_child(fx)

var _balls: Array[MeshInstance3D] = []
var _v: Array[Vector3] = []   ## 坠落速度 / falling velocities
var _hit: Array[bool] = []    ## 已爆标记 / exploded flags

func _ready() -> void:
	life = 2.9
	var fire := Color(1.0, 0.55, 0.15)
	var core_c := Color(1.0, 0.9, 0.55)
	var trail_c := Color(1.0, 0.4, 0.1)
	for i in range(4):
		var sx := -2.4 + i * 1.5
		var sy := 7.2 + (i % 2) * 1.2
		# 火球本体 / fireball body
		var ball := _sph(self, 0.16, Vector3(sx, sy, sin(i * 2.1) * 0.7), fire)
		ball.material_override = _glow(fire, 3.2)
		# 火心 / hot core
		var core := _sph(ball, 0.09, Vector3.ZERO, core_c)
		core.material_override = _glow(core_c, 3.5)
		# 拖尾三粒（随速度反向）/ three trail beads behind the velocity
		for k in range(3):
			var tk := (k + 1) / 3.0
			var tb := _sph(ball, 0.1 * (1.0 - tk * 0.5), Vector3(0.34 * tk, 0.44 * tk, 0), trail_c)
			tb.material_override = _glow(trail_c, 2.2)
		_balls.append(ball)
		_v.append(Vector3(1.35, -4.6, 0.0))
		_hit.append(false)

func _process(d: float) -> void:
	## 中文：火球斜坠、落地爆燃 / fireballs plunge diagonally and burst on landing
	## English: fireballs plunge diagonally and burst on landing
	for i in range(_balls.size()):
		if _hit[i]:
			continue
		var b: MeshInstance3D = _balls[i]
		b.position += _v[i] * d
		b.rotation_degrees.y += d * 60.0
		if b.position.y <= 0.16:
			_hit[i] = true
			b.visible = false
			_explode(b.position)
	super._process(d)

func _explode(at: Vector3) -> void:
	## 中文：落地爆燃——白闪+火环+烟尘+火星 / landing burst — flash, fire ring, smoke & sparks
	## English: landing burst — flash, fire ring, smoke & sparks
	var fire := Color(1.0, 0.55, 0.15)
	_flash(self, at, 0.8, Color(1.0, 0.85, 0.5), 0.3)
	_ring(self, at, 2.6, fire, 0.55, Vector3(0, 1, 0), 0.12)
	_smoke(self, at + Vector3(0, 0.3, 0), 14, Color(0.2, 0.17, 0.15), 1.6, 1.4, 0.6)
	_sparks(self, at, 16, Color(1.0, 0.7, 0.25), 5.0, Vector3(0, -8, 0), 0.7, 0.04)
