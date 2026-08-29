extends "res://assets/char_base.gd"
## @id   char_nverguo
## @name 女儿国国王 / Queen of the Women's Kingdom
## @category character
## @tags 西游,女儿国,西梁女国,国王,凤袍,凤冠珠翠,端庄
## @desc 西梁女国之王：金红凤袍曳地、头戴珠翠凤冠、肩披彩帛随风、眉目端庄华贵，不佩兵器。Queen of the Western Liang: gold-red phoenix robe, pearl-and-kingfisher phoenix crown, silken ribbons swaying on the shoulders, dignified majesty; unarmed.
## @usage preload("res://assets/char_nverguo.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、金红凤袍、凤眼细眉
	## English: body & face — female figure, gold-red phoenix
	##          robe, phoenix eyes and thin brows
	return {
		"height": 1.66, "bulk": 0.80, "shoulder_w": 0.90, "head_scale": 0.98,
		"skin": Color(0.95, 0.84, 0.73),
		"robe": Color(0.68, 0.14, 0.18), "robe2": Color(0.42, 0.08, 0.12),
		"armor_on": false,
		"hair": Color(0.04, 0.03, 0.03),
		"belt_metal": Color(0.88, 0.70, 0.30),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——珠翠凤冠（凤身+展翅×2+点翠蓝片×2+垂珠×2×3）、
	##      胸前小凤徽（凤身+双翅）、金 V 领缘×2、袖口金环×2、
	##      披帛×2（随风轻摆）、曳地长裙金缘、耳坠玉珠×2。
	## English: signature parts — pearl-kingfisher phoenix crown
	##          (body + wings ×2 + blue inlaid panels ×2 + hanging
	##          pearls 2×3), small phoenix chest emblem (body +
	##          wings), gold V-collar trims ×2, gold cuffs ×2,
	##          silk ribbons ×2 (swaying), floor skirt with gold
	##          hem, jade earrings ×2.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.88, 0.70, 0.30)
	var red: Color = C["robe"]
	var kingfisher := Color(0.12, 0.45, 0.50)
	# ===== 珠翠凤冠 / pearl-kingfisher phoenix crown =====
	_sph(r["head"], hr * 0.10, Vector3(0, hr * 1.60, -hr * 0.12), gold, Vector3.ONE, 0.9, 0.28)
	for side: float in [-1.0, 1.0]:
		_box(r["head"], Vector3(hr * 0.36, hr * 0.14, hr * 0.03),
			Vector3(side * hr * 0.36, hr * 1.58, -hr * 0.12), gold, Vector3(0, 0, side * -14.0), 0.9, 0.3)
		_box(r["head"], Vector3(hr * 0.20, hr * 0.24, hr * 0.025),
			Vector3(side * hr * 0.52, hr * 1.48, -hr * 0.12), kingfisher, Vector3(0, 0, side * -6.0), 0.2, 0.5)
		for k in range(3):
			_sph(r["head"], hr * 0.038,
				Vector3(side * hr * (0.40 + k * 0.09), hr * 1.34 - k * hr * 0.20, -hr * 0.05),
				Color(0.94, 0.92, 0.88), Vector3.ONE, 0.1, 0.35)
	# ===== 胸前小凤徽 / small phoenix chest emblem =====
	_sph(r["chest"], H * 0.012, Vector3(0, H * 0.090, H * 0.058), gold, Vector3.ONE, 0.9, 0.3)
	_box(r["chest"], Vector3(H * 0.036, H * 0.008, H * 0.004), Vector3(-H * 0.024, H * 0.078, H * 0.058), gold, Vector3(0, 0, 18), 0.9, 0.35)
	_box(r["chest"], Vector3(H * 0.036, H * 0.008, H * 0.004), Vector3(H * 0.024, H * 0.078, H * 0.058), gold, Vector3(0, 0, -18), 0.9, 0.35)
	# ===== 金 V 领缘 ×2 / gold V-collar trims =====
	for side: float in [-1.0, 1.0]:
		_box(r["chest"], Vector3(H * 0.011, H * 0.12, H * 0.006),
			Vector3(side * H * 0.038, H * 0.045, H * 0.056), gold, Vector3(0, 0, side * -13.0), 0.85, 0.4)
	# ===== 袖口金环 ×2 / gold cuffs ×2 =====
	for side: float in [-1.0, 1.0]:
		var key := "elbow_l" if side < 0.0 else "elbow_r"
		_cyl(r[key], H * 0.025, H * 0.029, H * 0.045, Vector3(0, -H * 0.145, 0), gold, Vector3.ZERO, 0.85, 0.35, 10)
	# ===== 披帛 ×2（随风轻摆）/ silk ribbons ×2 =====
	for side: float in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.095, H * 0.050, -H * 0.005))
		pibo.rotation_degrees = Vector3(0, 0, side * 5.0)
		if side < 0.0:
			r["pibo_l"] = pibo
		else:
			r["pibo_r"] = pibo
		_box(pibo, Vector3(H * 0.044, H * 0.38, H * 0.007), Vector3(side * H * 0.008, -H * 0.19, 0), red)
		_box(pibo, Vector3(H * 0.050, H * 0.010, H * 0.008), Vector3(side * H * 0.008, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5)
	# ===== 曳地长裙 + 金缘 / floor skirt + gold hem =====
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.05, Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.82
	# ===== 耳坠：金环 + 玉珠 / jade earrings =====
	for side: float in [-1.0, 1.0]:
		_torus(r["head"], hr * 0.055, hr * 0.015, Vector3(side * hr * 0.95, hr * 0.76, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		_sph(r["head"], hr * 0.048, Vector3(side * hr * 0.95, hr * 0.62, 0), Color(0.45, 0.62, 0.55), Vector3.ONE, 0.1, 0.4)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加披帛轻摆 / base pose plus ribbon sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("pibo_l"):
		rig["pibo_l"].rotation_degrees.z = -5.0 - sin(t * 1.4) * 2.5
		rig["pibo_r"].rotation_degrees.z = 5.0 + sin(t * 1.4 + 0.8) * 2.5
