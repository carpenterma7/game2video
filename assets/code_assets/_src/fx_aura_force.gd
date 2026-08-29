extends "res://assets/fx_base.gd"
## @id   fx_aura_force
## @name 万夫不当气场 / Unstoppable Aura
## @category fx
## @tags fx,aura,golden,shockwave,particles,特效,气场,金色,气浪
## @desc 万夫不当之勇气场：金色气浪环三层错峰扩散、金粒盘升、地面裂纹放光。/ Aura of an unmatched hero: three golden shock rings expanding in waves, golden motes spiraling up, glowing ground cracks.
## @usage var fx := preload("res://assets/fx_aura_force.gd").new(); fx.position = hero_feet; add_child(fx)

func _ready() -> void:
	life = 2.5
	var gold := Color(1.0, 0.78, 0.28)
	var pale := Color(1.0, 0.92, 0.6)
	# ===== 气浪环三层错峰扩散 / three golden shock rings in waves
	for i in range(3):
		var rg := _torus(self, 0.2, 0.13, Vector3(0, 0.06, 0), gold)
		rg.material_override = _glow(gold, 2.6)
		rg.scale = Vector3.ONE * 0.25
		var twr := create_tween()
		twr.tween_interval(i * 0.22)
		twr.tween_property(rg, "scale", Vector3.ONE * (6.0 + i * 2.6), 0.85 - i * 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# ===== 金粒盘升 ×2 圈 / rising golden motes in two rounds
	_sparks(self, Vector3(0, 0.2, 0), 26, gold, 2.6, Vector3(0, 2.8, 0), 1.8, 0.05)
	_sparks(self, Vector3(0, 0.5, 0), 18, pale, 2.0, Vector3(0, 3.4, 0), 2.1, 0.04)
	# ===== 中心光柱 / central light column
	var col := _cyl(self, 0.16, 0.24, 3.2, Vector3(0, 1.6, 0), gold)
	col.material_override = _glow(gold, 1.6)
	_fade_out(col, 1.4, 0.5)
	# ===== 地面裂纹光（六向辐射）/ glowing ground cracks radiating in six ways
	for i in range(6):
		var a := i / 6.0 * TAU
		var ck := _box(self, Vector3(1.6, 0.012, 0.05), Vector3(cos(a) * 1.1, 0.015, sin(a) * 1.1), pale, Vector3(0, rad_to_deg(-a), 0))
		ck.material_override = _glow(pale, 2.2)
		_fade_out(ck, 1.1, 0.25 + i * 0.05)
	# ===== 迸发金屑 / burst flecks
	_sparks(self, Vector3(0, 0.8, 0), 14, pale, 6.0, Vector3(0, -5, 0), 0.8, 0.035)
