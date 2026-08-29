extends "res://assets/char_base.gd"
## @id   char_huangyueying
## @name 黄月英 / Huang Yueying
## @category character
## @tags 三国,蜀汉,才女,诸葛亮之妻,布衣长裙,发簪,工具囊
## @desc 诸葛亮之妻：朴素布衣长裙的巧手才女，木簪绾发，腰挂工具囊。Zhuge Liang's wife: a gifted craftswoman in a plain cloth robe and long skirt, hair bound with a wooden hairpin and a tool pouch at her waist.
## @usage preload("res://assets/char_huangyueying.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女子身形、布衣长裙、发髻木簪、朴素无华
	## English: body & face — female figure, plain cloth robe and long skirt, hair bun with a wooden hairpin
	return {
		"height": 1.63, "bulk": 0.78, "shoulder_w": 0.86, "head_scale": 0.96,
		"skin": Color(0.93, 0.82, 0.72),
		"robe": Color(0.45, 0.40, 0.32), "robe2": Color(0.30, 0.26, 0.20),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.62, 0.50, 0.30),
		"beard": "none", "brow": "thin", "eye": "normal",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——木簪垂穗、腰挂工具囊（木盒+扣带+铜扣+
	##      垂穗×2）、袖口布缘×2、交领缘边与裙摆深缘；
	##      剪影为布裙木簪、腰悬工具的巧手女子。
	## English: signature parts — wooden hairpin with a tassel, waist
	##          tool pouch (wood box + strap + brass clasp + hanging
	##          tassels x2), cloth cuff trims x2, crossed lapel trim
	##          and dark skirt hem; silhouette: a plain-skirted
	##          craftswoman with a hairpin and tool pouch.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var dark: Color = C["robe2"]
	var wood := Color(0.42, 0.29, 0.16)
	var brass: Color = C["belt_metal"]
	# —— 木簪垂穗 / wooden hairpin with tassel ——
	_cyl(r["head"], hr * 0.014, hr * 0.014, hr * 1.2,
		Vector3(0, hr * 1.34, -hr * 0.20), wood, Vector3(0, 0, 80), 0.0, 0.6, 6)
	_cap(r["head"], hr * 0.006, hr * 0.16, Vector3(-hr * 0.62, hr * 1.20, -hr * 0.20), wood, Vector3(8, 0, 10), 0.0, 0.7, 5)
	# —— 腰挂工具囊 / waist tool pouch ——
	var pouch := _pivot(r["hips"], Vector3(H * 0.075, -H * 0.04, H * 0.045))
	pouch.rotation_degrees = Vector3(0, 0, -6)
	r["pouch"] = pouch
	_box(pouch, Vector3(H * 0.045, H * 0.055, H * 0.030), Vector3.ZERO, wood)
	_box(pouch, Vector3(H * 0.050, H * 0.010, H * 0.034), Vector3(0, H * 0.022, 0), dark)
	_sph(pouch, H * 0.007, Vector3(0, H * 0.010, H * 0.018), brass, Vector3.ONE, 0.8, 0.3)
	_cap(pouch, H * 0.005, H * 0.05, Vector3(-H * 0.012, -H * 0.05, 0.0), Color(0.55, 0.40, 0.22), Vector3(6, 0, 4), 0.0, 0.8, 5)
	_cap(pouch, H * 0.005, H * 0.04, Vector3(H * 0.012, -H * 0.045, 0.0), Color(0.55, 0.40, 0.22), Vector3(6, 0, -4), 0.0, 0.8, 5)
	# —— 袖口布缘 ×2 / cloth cuff trims x2 ——
	_cyl(r["elbow_l"], H * 0.028, H * 0.026, H * 0.028, Vector3(0, -H * 0.145, 0), dark)
	_cyl(r["elbow_r"], H * 0.028, H * 0.026, H * 0.028, Vector3(0, -H * 0.145, 0), dark)
	# —— 交领缘边 ×2 / crossed lapel trims x2 ——
	_box(r["chest"], Vector3(H * 0.024, H * 0.22, H * 0.008),
		Vector3(-H * 0.036, H * 0.01, H * 0.050), dark, Vector3(0, 0, 22))
	_box(r["chest"], Vector3(H * 0.024, H * 0.22, H * 0.008),
		Vector3(H * 0.036, H * 0.01, H * 0.050), dark, Vector3(0, 0, -22))
	# —— 曳地长裙深缘 / dark hem of the floor-length skirt ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.064, H * 0.070, H * 0.05,
		Vector3(0, -H * 0.375, 0), dark, Vector3.ZERO, 0.0, 0.85, 14)
	hem.scale.z = 0.82
