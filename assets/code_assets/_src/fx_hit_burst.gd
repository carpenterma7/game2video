extends "res://assets/fx_base.gd"
## @id   fx_hit_burst
## @name 受击迸溅（星芒）/ Hit Burst (Star Flare)
## @category fx
## @tags fx,battle,hit,impact,star,特效,打斗,受击,星芒
## @desc 风格化受击特效：12根黄白放射细长星芒（发光盒）+ 竖直小冲击环 + 中心白闪，无血腥；new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_hit_burst.gd").new(); fx.position = hit_point; add_child(fx)

@export var star_col := Color(1.0, 0.93, 0.55)  ## 星芒颜色 / star color

func _ready() -> void:
	life = 0.85
	# 中文：12根放射细长星芒（XY平面，角度微抖）/ 12 radiating slim spikes on XY plane
	for i in range(12):
		var ang := i * 30.0 + randf_range(-6.0, 6.0)
		var len := randf_range(0.45, 0.95)
		var rad := deg_to_rad(ang)
		var dir := Vector3(cos(rad), sin(rad), 0)
		var col := star_col if i % 3 != 0 else Color(1.0, 1.0, 0.9)
		var spike := _box(self, Vector3(len, 0.022, 0.022),
			dir * (0.06 + len * 0.5), col, Vector3(0, 0, ang))
		var mat := _glow(col, 3.0)
		spike.material_override = mat
		var tw := create_tween()
		tw.set_parallel(true)
		var _d1 := tw.tween_property(spike, "scale:x", 0.08, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		var _d2 := tw.tween_property(mat, "albedo_color:a", 0.0, 0.42).set_delay(0.05)
	# 中文：中心白闪 / core white flash
	_flash(self, Vector3.ZERO, 0.3, Color(1.0, 0.98, 0.88), 0.2)
	# 中文：竖直小冲击环 / small vertical shock ring
	_ring(self, Vector3.ZERO, 0.9, Color(1.0, 0.9, 0.6), 0.38, Vector3(0, 0, 1), 0.07)
	# 中文：少量黄白微尘 / a few pale-gold motes
	_sparks(self, Vector3.ZERO, 6, Color(1.0, 0.95, 0.75), 2.2, Vector3(0, -4.0, 0), 0.4, 0.03)
