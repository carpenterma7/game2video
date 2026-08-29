extends "res://assets/fx_base.gd"
## @id   fx_duel_shockwave
## @name 单挑冲击波 / Duel Shockwave
## @category fx
## @tags fx,battle,duel,shockwave,特效,打斗,单挑,冲击波
## @desc 两将单挑对撞特效：两道相向膨胀的地面冲击环 + 中央强闪 + 沿线翻腾尘雾 + 碎石飞溅（旋转小盒粒子）；new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_duel_shockwave.gd").new(); add_child(fx)

func _ready() -> void:
	life = 1.7
	# 中文：中央强闪 / intense core flash
	_flash(self, Vector3(0, 0.5, 0), 1.0, Color(1.0, 0.98, 0.9), 0.3)
	# 中文：两道相向冲击环——各自膨胀并向中央推进 / two rings expanding & closing in
	var r1 := _ring(self, Vector3(-1.5, 0.04, 0), 3.1, Color(1.0, 0.92, 0.72), 0.6)
	var r2 := _ring(self, Vector3(1.5, 0.04, 0), 3.1, Color(1.0, 0.92, 0.72), 0.6)
	var tw1 := create_tween()
	var _d1 := tw1.tween_property(r1, "position:x", -0.25, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	var _d2 := tw2.tween_property(r2, "position:x", 0.25, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 中文：沿线地面尘雾 / ground dust mist along the clash line
	for i in range(6):
		var x := -1.6 + i * 0.64
		_smoke(self, Vector3(x, 0.12, randf_range(-0.2, 0.2)), 7,
			Color(0.55, 0.46, 0.34), 0.9, 1.5, 0.55)
	# 中文：碎石飞溅两撮（大小/速度不同）/ two debris bursts (size & speed vary)
	_debris(self, Vector3.ZERO, 16, Color(0.45, 0.39, 0.32), 5.5)
	_debris(self, Vector3.ZERO, 8, Color(0.33, 0.29, 0.25), 7.0)
	# 中文：气浪白尘 / pale blast dust
	_smoke(self, Vector3(0, 0.4, 0), 9, Color(0.72, 0.68, 0.6), 1.4, 1.2, 0.7)

func _debris(p: Node, pos: Vector3, cnt: int, col: Color, spd := 5.0) -> void:
	# 中文：碎石粒子——小盒网格、自旋、强重力抛物线
	# English: debris particles — tiny spinning boxes on strong-gravity arcs
	var cp := CPUParticles3D.new()
	cp.amount = cnt
	cp.one_shot = true
	cp.lifetime = 1.2
	cp.explosiveness = 0.96
	cp.direction = Vector3.UP
	cp.spread = 62.0
	cp.initial_velocity_min = spd * 0.45
	cp.initial_velocity_max = spd
	cp.gravity = Vector3(0, -15, 0)
	cp.angular_velocity_min = -9.0
	cp.angular_velocity_max = 9.0
	cp.scale_amount_min = 0.6
	cp.scale_amount_max = 1.1
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.075, 0.05, 0.1)
	mesh.material = _mat(col, 0.0, 0.92)
	cp.mesh = mesh
	cp.color = col
	cp.position = pos
	p.add_child(cp)
	cp.emitting = true
