extends "res://assets/char_base.gd"
## @id   char_menghuo
## @name 孟获 / Meng Huo
## @category character
## @tags 三国,南蛮,蛮王,羽冠,兽皮裙,狼牙骨朵
## @desc 南蛮王：黝黑虬髯的蛮族之王，彩羽为冠兽皮为裙，铜环骨串饰身，手持狼牙骨朵。King of the Nanman tribes: dark-skinned with bristly beard, colorful feather crown and hide skirt, copper rings and fang necklaces, wielding the wolf-tooth mace.
## @usage preload("res://assets/char_menghuo.gd").new()

@export var armed := true  ## 自动佩戴狼牙骨朵 / auto-wield the wolf-tooth mace

func _define() -> Dictionary:
	## 中文：体型容貌——南蛮魁伟黝黑、虬髯环眼、兽皮褐袍无铁甲
	## English: body & face — hulking dark-skinned tribal king, bristly beard, round eyes, hide-brown robe, no metal armor
	return {
		"height": 1.90, "bulk": 1.25, "shoulder_w": 1.15, "head_scale": 1.05,
		"skin": Color(0.50, 0.35, 0.25),
		"robe": Color(0.36, 0.25, 0.15), "robe2": Color(0.22, 0.15, 0.09),
		"armor_on": false,
		"hair": Color(0.03, 0.02, 0.02),
		"belt_metal": Color(0.62, 0.40, 0.20),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——彩羽冠（三色羽×7 扇形阵列+皮额带）、
	##      兽皮裙毛边（毛锥×8）、胸前铜环×2+兽牙挂串、
	##      臂钏×2 与肩披兽皮；剪影为羽冠皮裙的蛮王。
	## English: signature parts — feather crown (tri-color fan of 7
	##          feathers + leather band), fur hem on the hide skirt (8
	##          tufts), copper chest rings x2 with a fang string, arm
	##          rings x2 and a shoulder pelt; silhouette: a feather-
	##          crowned tribal king in hide skirt.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var copper := Color(0.62, 0.40, 0.20)
	var fur := Color(0.45, 0.33, 0.20)
	# —— 彩羽冠（三色羽 ×7 扇形）/ tri-color feather crown fan ——
	var feather_cols := [Color(0.78, 0.22, 0.12), Color(0.88, 0.68, 0.18), Color(0.20, 0.38, 0.62)]
	for i: int in range(7):
		var fa := (i - 3) * 0.22
		var fc: Color = feather_cols[i % 3]
		var f := _cap(r["head"], hr * 0.055, hr * 1.05,
			Vector3(sin(fa) * hr * 0.55, hr * 1.30, -hr * 0.15), fc,
			Vector3(-14, 0, fa * 40.0), 0.0, 0.85, 5)
		f.scale.z = 0.4
	# 皮额带 / leather forehead band
	_cyl(r["head"], hr * 1.02, hr * 1.04, hr * 0.16, Vector3(0, hr * 1.02, 0), Color(0.55, 0.36, 0.20), Vector3.ZERO, 0.0, 0.9, 12)
	# —— 兽皮裙毛边（毛锥 ×8）/ fur hem on the hide skirt ——
	for i: int in range(8):
		var a := (i - 4) * 0.39
		_cap(r["hips"], H * 0.016, H * 0.085,
			Vector3(sin(a) * H * 0.085 * B, -H * 0.21, cos(a) * H * 0.085 * B * 0.9 - H * 0.01),
			fur, Vector3(170, 0, 0), 0.0, 0.95, 5)
	# —— 胸前铜环 ×2 + 兽牙挂串 / copper chest rings with fang string ——
	_torus(r["chest"], H * 0.030, H * 0.008, Vector3(-H * 0.055, H * 0.045, H * 0.070), copper, Vector3(85, 0, 0), 0.9, 0.35)
	_torus(r["chest"], H * 0.030, H * 0.008, Vector3(H * 0.055, H * 0.045, H * 0.070), copper, Vector3(85, 0, 0), 0.9, 0.35)
	for i: int in range(4):
		var fx := (i - 1.5) * H * 0.018
		_cap(r["chest"], H * 0.007, H * 0.035, Vector3(fx, -H * 0.012, H * 0.074),
			Color(0.82, 0.79, 0.70), Vector3(170, 0, fx * 40.0), 0.0, 0.5, 4)
	# —— 臂钏 ×2 / copper arm rings ——
	_torus(r["arm_l"], H * 0.028, H * 0.008, Vector3(0, -H * 0.085, 0), copper, Vector3(90, 0, 0), 0.9, 0.35)
	_torus(r["arm_r"], H * 0.028, H * 0.008, Vector3(0, -H * 0.085, 0), copper, Vector3(90, 0, 0), 0.9, 0.35)
	# —— 肩披兽皮 / shoulder pelt ——
	_box(r["chest"], Vector3(H * 0.17, H * 0.022, H * 0.05),
		Vector3(-H * 0.02, H * 0.10, -H * 0.01), fur, Vector3(0, 0, -10))
	_box(r["chest"], Vector3(H * 0.07, H * 0.13, H * 0.02),
		Vector3(-H * 0.095, H * 0.025, -H * 0.012), fur, Vector3(0, 0, -8))
	# —— 武器：狼牙骨朵 / auto-wield the wolf-tooth mace ——
	if armed:
		var w := load("res://assets/wp_mace.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
