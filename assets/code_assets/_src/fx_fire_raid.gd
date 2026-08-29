extends "res://assets/fx_base.gd"
## @id   fx_fire_raid
## @name 火攻连营 / Fire Raid on the Camp
## @category fx
## @tags fx,fire,raid,burn,camp,特效,火攻,连营,火海
## @desc 火攻连营：多点火柱错落爆发、黑烟滚腾、火星四溅、橙红热浪光环层层扩散。/ Fire raid on a camped army: fire pillars bursting in stagger, rolling black smoke, flying sparks and waves of orange heat rings.
## @usage var fx := preload("res://assets/fx_fire_raid.gd").new(); fx.position = camp_center; add_child(fx)

func _ready() -> void:
	life = 2.6
	var orange := Color(1.0, 0.45, 0.12)
	var yellow := Color(1.0, 0.8, 0.3)
	# ===== 多点火柱（错落爆发）/ fire pillars bursting in stagger
	var spots: Array[Vector3] = [
		Vector3(0, 0, 0), Vector3(1.6, 0, -1.2), Vector3(-1.8, 0, 0.9),
		Vector3(0.8, 0, 1.6), Vector3(-1.1, 0, -1.7),
	]
	for i in range(spots.size()):
		var sp: Vector3 = spots[i]
		var delay := i * 0.14
		# 外焰锥 / outer flame cone
		var cone := _cyl(self, 0.0, 0.34, 2.6, sp + Vector3(0, 1.3, 0), orange)
		cone.material_override = _glow(orange, 2.4)
		cone.scale = Vector3(1.0, 0.05, 1.0)
		# 内焰锥 / inner flame cone
		var inner := _cyl(self, 0.0, 0.2, 1.9, sp + Vector3(0, 0.95, 0), yellow)
		inner.material_override = _glow(yellow, 3.0)
		inner.scale = Vector3(1.0, 0.05, 1.0)
		var twc := create_tween()
		twc.tween_interval(delay)
		twc.tween_property(cone, "scale:y", 1.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var twi := create_tween()
		twi.tween_interval(delay)
		twi.tween_property(inner, "scale:y", 1.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# 每点火点小闪 / small flash per spot
		_flash(self, sp + Vector3(0, 0.3, 0), 0.4, yellow, 0.2)
	# ===== 黑烟滚腾 / rolling black smoke
	_smoke(self, Vector3(0, 1.2, 0), 26, Color(0.12, 0.11, 0.1), 2.2, 2.2, 0.9)
	_smoke(self, Vector3(1.6, 1.0, -1.2), 16, Color(0.16, 0.14, 0.12), 1.8, 1.9, 0.7)
	_smoke(self, Vector3(-1.8, 1.0, 0.9), 16, Color(0.15, 0.13, 0.11), 1.8, 1.9, 0.7)
	# ===== 火星四溅 / flying sparks
	_sparks(self, Vector3(0, 0.6, 0), 34, Color(1.0, 0.6, 0.2), 7.0, Vector3(0, -7, 0), 1.1, 0.05)
	_sparks(self, Vector3(1.6, 0.5, -1.2), 18, Color(1.0, 0.5, 0.15), 6.0, Vector3(0, -7, 0), 0.9, 0.04)
	_sparks(self, Vector3(-1.8, 0.5, 0.9), 18, Color(1.0, 0.55, 0.18), 6.0, Vector3(0, -7, 0), 0.9, 0.04)
	# ===== 热浪光环（半透明橙环错峰扩散）/ heat-wave rings expanding in waves
	for i in range(3):
		var rg := _torus(self, 0.2, 0.16, Vector3(0, 0.05, 0), orange)
		var hm := _glow(Color(1.0, 0.5, 0.2), 1.2)
		hm.albedo_color.a = 0.4
		rg.material_override = hm
		rg.scale = Vector3.ONE * 0.3
		var twh := create_tween()
		twh.tween_interval(0.2 + i * 0.3)
		twh.tween_property(rg, "scale", Vector3.ONE * 14.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		twh.parallel().tween_property(hm, "albedo_color:a", 0.0, 0.9)
