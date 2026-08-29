extends "res://assets/char_base.gd"
## @id   soldier_shu
## @name 蜀兵 / Shu Soldier
## @category character
## @tags character,soldier,shu,army,infantry,角色,兵卒,蜀国,军阵
## @desc 蜀国步卒：绿甲布衣、皮盔轻装、圆盾挂背；默认轻量无武器，armed=true 时持丈八蛇矛。
## @usage var s := preload("res://assets/soldier_shu.gd").new(); s.armed = true; add_child(s)

@export var armed := false   ## 持械开关（丈八蛇矛）/ arm with serpent spear

func _define() -> Dictionary:
	## 中文：蜀兵体貌——绿甲布衣、轻装灵便
	## English: Shu footman look — green cloth armor, light & agile
	return {
		"height": 1.74, "bulk": 0.94, "head_scale": 1.0,
		"robe": Color(0.17, 0.38, 0.21), "robe2": Color(0.11, 0.26, 0.14),
		"armor": Color(0.28, 0.42, 0.28), "metal": 0.35,
		"hair": Color(0.08, 0.06, 0.05), "beard": "none",
		"brow": "thick", "eye": "normal", "headwear": "none",
		"armor_on": true, "belt_metal": Color(0.5, 0.38, 0.18),
	}

func _extra_costume(r: Dictionary) -> void:
	var head: Node3D = r["head"]
	var chest: Node3D = r["chest"]
	var hips: Node3D = r["hips"]
	var H := float(C["height"])
	var hr := H * 0.062
	var leather := Color(0.34, 0.21, 0.11)
	# 1 皮盔半球 / leather cap dome
	_sph(head, hr * 1.05, Vector3(0, hr * 1.04, 0), leather, Vector3(1.0, 0.82, 1.0), 0.0, 0.7)
	# 2 盔顶小纽 / cap top knob
	_sph(head, hr * 0.13, Vector3(0, hr * 1.4, 0), leather * 0.9)
	# 3 皮革盔沿 / leather brim
	_torus(head, hr * 1.0, hr * 0.09, Vector3(0, hr * 0.94, 0), leather * 0.9, Vector3(90, 0, 0), 0.0, 0.75)
	# 4-5 颔带（两侧细条，斜向下颌）/ chin straps
	_box(head, Vector3(0.02, 0.02, hr * 0.9), Vector3(-hr * 0.55, hr * 0.35, 0), leather * 0.8, Vector3(0, 0, 18))
	_box(head, Vector3(0.02, 0.02, hr * 0.9), Vector3(hr * 0.55, hr * 0.35, 0), leather * 0.8, Vector3(0, 0, -18))
	# 6 背负圆盾——木盘 / round shield on back — wooden disc
	_cyl(chest, hr * 2.0, hr * 2.0, 0.035, Vector3(0, -hr * 0.1, -hr * 1.15),
		Color(0.44, 0.31, 0.17), Vector3(90, 0, 0))
	# 7 盾心凸包 / shield boss
	_sph(chest, hr * 0.5, Vector3(0, -hr * 0.1, -hr * 1.32), Color(0.52, 0.4, 0.22),
		Vector3(1, 1, 0.6), 0.1, 0.5)
	# 8-11 盾缘铜钉×4 / bronze rivets on shield rim
	for i in range(4):
		var a := i * TAU / 4.0 + 0.4
		_sph(chest, hr * 0.09,
			Vector3(cos(a) * hr * 1.62, -hr * 0.1 + sin(a) * hr * 1.62, -hr * 1.3),
			Color(0.65, 0.5, 0.22), Vector3.ONE, 0.7, 0.35)
	# 12-13 布护腕×2 / cloth bracers
	_cyl(r["arm_l"], H * 0.033, H * 0.033, H * 0.09, Vector3(0, -H * 0.1, 0), Color(0.13, 0.3, 0.16), Vector3.ZERO, 0.0, 0.8, 8)
	_cyl(r["arm_r"], H * 0.033, H * 0.033, H * 0.09, Vector3(0, -H * 0.1, 0), Color(0.13, 0.3, 0.16), Vector3.ZERO, 0.0, 0.8, 8)
	# 14 腰前布结与垂穗 / waist knot & sash tail
	_box(hips, Vector3(0.05, 0.04, 0.02), Vector3(0, 0, H * 0.075), Color(0.1, 0.24, 0.13))
	_box(hips, Vector3(0.035, H * 0.14, 0.012), Vector3(0.05, -H * 0.08, H * 0.07),
		Color(0.1, 0.24, 0.13), Vector3(4, 0, 0))
	# 中文：持械——丈八蛇矛 / armed with serpent spear
	if armed:
		var w := load("res://assets/wp_serpent_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
