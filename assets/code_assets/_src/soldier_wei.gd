extends "res://assets/char_base.gd"
## @id   soldier_wei
## @name 魏兵 / Wei Soldier
## @category character
## @tags character,soldier,wei,army,heavy,角色,兵卒,魏国,军阵
## @desc 魏国重甲步卒：黑铁甲、重盔护颈、腰甲垂片；armed=true（默认）时持方天画戟。
## @usage var s := preload("res://assets/soldier_wei.gd").new(); add_child(s)

@export var armed := true   ## 持械开关（方天画戟）/ arm with Fangtian halberd

func _define() -> Dictionary:
	## 中文：魏兵体貌——黑铁重甲、威武凝重
	## English: Wei footman look — black iron heavy armor, imposing
	return {
		"height": 1.8, "bulk": 1.06, "head_scale": 1.0, "shoulder_w": 1.06,
		"robe": Color(0.15, 0.15, 0.17), "robe2": Color(0.1, 0.1, 0.12),
		"armor": Color(0.18, 0.19, 0.23), "metal": 0.8,
		"hair": Color(0.07, 0.06, 0.05), "beard": "none",
		"brow": "thick", "eye": "narrow", "headwear": "helmet",
		"armor_on": true, "belt_metal": Color(0.4, 0.42, 0.47),
	}

func _extra_costume(r: Dictionary) -> void:
	var head: Node3D = r["head"]
	var neck: Node3D = r["neck"]
	var chest: Node3D = r["chest"]
	var hips: Node3D = r["hips"]
	var H := float(C["height"])
	var hr := H * 0.062
	var iron: Color = C["armor"]
	# 1-2 护颈甲裙两层（颈部环片）/ neck guard skirts, two rings
	_torus(neck, hr * 0.62, hr * 0.14, Vector3(0, -hr * 0.1, 0), iron * 0.9, Vector3(90, 0, 0), 0.7, 0.4)
	_torus(neck, hr * 0.78, hr * 0.12, Vector3(0, -hr * 0.32, 0), iron * 0.85, Vector3(90, 0, 0), 0.7, 0.4)
	# 3-4 面颊护片×2 / cheek guards
	_sph(head, hr * 0.34, Vector3(-hr * 0.78, hr * 0.5, hr * 0.15), iron, Vector3(0.6, 1.0, 0.9), 0.8, 0.4)
	_sph(head, hr * 0.34, Vector3(hr * 0.78, hr * 0.5, hr * 0.15), iron, Vector3(0.6, 1.0, 0.9), 0.8, 0.4)
	# 5-6 肩甲外延片×2 / extended pauldron plates
	_box(chest, Vector3(0.09, 0.05, 0.16), Vector3(-H * 0.135, H * 0.075, 0), iron, Vector3(0, 0, 10), 0.8, 0.4)
	_box(chest, Vector3(0.09, 0.05, 0.16), Vector3(H * 0.135, H * 0.075, 0), iron, Vector3(0, 0, -10), 0.8, 0.4)
	# 7 胸甲中脊浮雕条 / chest ridge relief
	_box(chest, Vector3(0.02, 0.1, 0.015), Vector3(0, H * 0.05, H * 0.062),
		Color(0.25, 0.26, 0.3), Vector3.ZERO, 0.85, 0.3)
	# 8-9 胸甲圆钉×2 / chest studs
	_sph(chest, H * 0.012, Vector3(-H * 0.04, H * 0.08, H * 0.062), Color(0.25, 0.26, 0.3), Vector3.ONE, 0.85, 0.3)
	_sph(chest, H * 0.012, Vector3(H * 0.04, H * 0.08, H * 0.062), Color(0.25, 0.26, 0.3), Vector3.ONE, 0.85, 0.3)
	# 10-13 腰甲垂片×4（前腰弧排）/ waist tassets, four plates
	for i in range(4):
		var x := -0.1 + i * 0.066
		_box(hips, Vector3(0.062, H * 0.13, 0.02), Vector3(x * H, -H * 0.03, H * 0.068),
			iron * 0.95, Vector3(-x * 30.0, 0, 0), 0.75, 0.45)
	# 14-15 铁护腕环×2 / iron bracers
	_cyl(r["arm_l"], H * 0.036, H * 0.034, H * 0.1, Vector3(0, -H * 0.1, 0), iron, Vector3.ZERO, 0.75, 0.4, 8)
	_cyl(r["arm_r"], H * 0.036, H * 0.034, H * 0.1, Vector3(0, -H * 0.1, 0), iron, Vector3.ZERO, 0.75, 0.4, 8)
	# 中文：持械——方天画戟 / armed with Fangtian halberd
	if armed:
		var w := load("res://assets/wp_fangtian_halberd.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
