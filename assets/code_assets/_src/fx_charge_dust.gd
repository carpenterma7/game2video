extends "res://assets/fx_base.gd"
## @id   fx_charge_dust
## @name 冲锋烟尘 / Charging Dust
## @category fx
## @tags fx,battle,dust,charge,army,特效,打斗,冲锋,烟尘
## @desc 横向低矮大面积土黄扬尘带（骑兵/步兵冲锋用）：五团低矮烟尘 + 三条向后漂移的宽扁尘带 + 前缘碎石浮土；@export width 控制横向范围，new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_charge_dust.gd").new(); fx.width = 8.0; add_child(fx)

@export var width := 6.0   ## 横向扬尘范围（米）/ lateral dust width (m)

func _ready() -> void:
	life = 2.7
	var dust := Color(0.62, 0.51, 0.35)
	# 中文：横向五团低矮扬尘 / five low dust puffs across the width
	var n := 5
	for i in range(n):
		var x := -width * 0.5 + width * (i / float(n - 1))
		_smoke(self, Vector3(x, 0.25, randf_range(-0.3, 0.3)), 10, dust, 0.55, 2.3, 0.95)
	# 中文：底部尘带——宽扁半透明盒向后漂移淡出 / base dust bands drifting back & fading
	for j in range(3):
		var band := _box(self, Vector3(width * randf_range(0.6, 0.95), 0.5, randf_range(1.2, 2.0)),
			Vector3(randf_range(-width * 0.1, width * 0.1), 0.3, -0.4 - j * 0.55), dust * 0.9)
		var mat := _glow(dust * 0.85, 0.3)
		mat.albedo_color.a = 0.55
		band.material_override = mat
		var tw := create_tween()
		tw.set_parallel(true)
		var _d1 := tw.tween_property(band, "position:z", band.position.z - 2.6, 2.2).set_delay(0.15 * j)
		var _d2 := tw.tween_property(mat, "albedo_color:a", 0.0, 2.0).set_delay(0.15 * j)
	# 中文：前缘碎石浮土 / front-edge grit specks
	_sparks(self, Vector3(0, 0.15, 0.6), 14, Color(0.7, 0.6, 0.44), 2.2,
		Vector3(0, -1.6, 1.2), 1.1, 0.05)
