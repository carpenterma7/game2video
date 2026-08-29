extends "res://assets/char_base.gd"
## @id   soldier_wu
## @name 吴兵 / Wu Soldier
## @category character
## @tags character,soldier,wu,army,light,角色,兵卒,吴国,军阵
## @desc 吴国轻装步卒：红袍皮甲、宽檐斗笠、绑腿利落、背挂短弓与箭囊；armed=true（默认）时持铁胎弓。
## @usage var s := preload("res://assets/soldier_wu.gd").new(); add_child(s)

@export var armed := true   ## 持械开关（铁胎弓）/ arm with iron bow

func _define() -> Dictionary:
	## 中文：吴兵体貌——红袍皮甲、轻捷水乡风
	## English: Wu footman look — red robe & leather, agile river-land style
	return {
		"height": 1.72, "bulk": 0.9, "head_scale": 1.0,
		"robe": Color(0.55, 0.14, 0.12), "robe2": Color(0.4, 0.1, 0.085),
		"armor": Color(0.38, 0.24, 0.13), "metal": 0.08,
		"hair": Color(0.09, 0.07, 0.05), "beard": "none",
		"brow": "thin", "eye": "phoenix", "headwear": "none",
		"armor_on": true, "belt_metal": Color(0.45, 0.32, 0.16),
	}

func _extra_costume(r: Dictionary) -> void:
	var head: Node3D = r["head"]
	var chest: Node3D = r["chest"]
	var hips: Node3D = r["hips"]
	var H := float(C["height"])
	var hr := H * 0.062
	var straw := Color(0.72, 0.6, 0.36)
	# 1 宽檐斗笠（薄锥体）/ wide straw hat, thin cone
	_cyl(head, hr * 0.06, hr * 1.75, hr * 0.42, Vector3(0, hr * 1.28, 0), straw, Vector3.ZERO, 0.0, 0.85, 14)
	# 2 笠顶尖结 / hat tip knot
	_sph(head, hr * 0.1, Vector3(0, hr * 1.5, 0), straw * 0.75)
	# 3 额前红巾带 / red forehead band
	_torus(head, hr * 1.02, hr * 0.08, Vector3(0, hr * 0.95, 0), Color(0.6, 0.12, 0.1), Vector3(90, 0, 0))
	# 4 巾后飘带 / band tail fluttering behind
	_box(head, Vector3(0.05, 0.3, 0.012), Vector3(0, hr * 0.85, -hr * 1.0),
		Color(0.6, 0.12, 0.1), Vector3(15, 0, 0))
	# 5-6 皮胸斜扣带×2（十字）/ crossed leather straps
	_box(chest, Vector3(0.035, H * 0.17, 0.012), Vector3(-0.04 * H, H * 0.045, H * 0.062),
		Color(0.35, 0.22, 0.12), Vector3(0, 0, 20))
	_box(chest, Vector3(0.035, H * 0.17, 0.012), Vector3(0.04 * H, H * 0.045, H * 0.062),
		Color(0.35, 0.22, 0.12), Vector3(0, 0, -20))
	# 7-8 护臂绑绳×2（皮质环）/ arm binding rings
	_cyl(r["arm_l"], H * 0.032, H * 0.032, H * 0.08, Vector3(0, -H * 0.1, 0), Color(0.42, 0.28, 0.15), Vector3.ZERO, 0.0, 0.8, 8)
	_cyl(r["arm_r"], H * 0.032, H * 0.032, H * 0.08, Vector3(0, -H * 0.1, 0), Color(0.42, 0.28, 0.15), Vector3.ZERO, 0.0, 0.8, 8)
	# 9-10 小腿绑带×2 / leg wrappings
	_cyl(r["knee_l"], H * 0.042, H * 0.038, H * 0.12, Vector3(0, -H * 0.13, 0), Color(0.62, 0.55, 0.4), Vector3.ZERO, 0.0, 0.8, 8)
	_cyl(r["knee_r"], H * 0.042, H * 0.038, H * 0.12, Vector3(0, -H * 0.13, 0), Color(0.62, 0.55, 0.4), Vector3.ZERO, 0.0, 0.8, 8)
	# 11 腰侧布穗 / waist sash tail
	_box(hips, Vector3(0.04, H * 0.15, 0.012), Vector3(-0.06 * H, -H * 0.08, H * 0.055),
		Color(0.42, 0.1, 0.09), Vector3(6, 0, 4))
	# 12 背挂短弓 / short bow on back
	_torus(chest, 0.16, 0.012, Vector3(0.06 * H, H * 0.02, -H * 0.065),
		Color(0.4, 0.26, 0.12), Vector3(0, 80, 90), 0.0, 0.6)
	# 13 弦线 / bowstring
	_box(chest, Vector3(0.006, 0.3, 0.006), Vector3(0.115 * H, H * 0.02, -H * 0.068),
		Color(0.85, 0.82, 0.7))
	# 14 箭囊与两支箭杆 / quiver with two arrow shafts
	_cyl(chest, 0.03, 0.03, 0.24, Vector3(-0.08 * H, H * 0.0, -H * 0.06),
		Color(0.45, 0.3, 0.15), Vector3(0, 0, 14))
	_cyl(chest, 0.006, 0.006, 0.3, Vector3(-0.088 * H, H * 0.14, -H * 0.055),
		Color(0.55, 0.4, 0.2), Vector3(0, 0, 14))
	_cyl(chest, 0.006, 0.006, 0.3, Vector3(-0.072 * H, H * 0.145, -H * 0.068),
		Color(0.55, 0.4, 0.2), Vector3(0, 0, 14))
	# 中文：持械——铁胎弓 / armed with iron bow
	if armed:
		var w := load("res://assets/wp_bow_arrow.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
