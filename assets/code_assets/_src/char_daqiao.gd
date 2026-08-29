extends "res://assets/char_base.gd"
## @id   char_daqiao
## @name 大乔 / Da Qiao
## @category character
## @tags 三国,东吴,江东二乔,温婉,长裙,步摇,披帛
## @desc 江东二乔之姊：温婉娴静，藕荷长裙曳地，云鬓步摇，顾盼生姿。The elder of the two Qiao sisters: serene and gentle, a lilac gown sweeping the floor, cloud hair with gold buyao ornaments.
## @usage preload("res://assets/char_daqiao.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、温婉娴静、藕荷长裙
	## English: body & face — female figure, gentle air, lilac gown
	return {
		"height": 1.65, "bulk": 0.78, "shoulder_w": 0.86, "head_scale": 0.96,
		"skin": Color(0.96, 0.87, 0.78),
		"robe": Color(0.66, 0.56, 0.68), "robe2": Color(0.42, 0.32, 0.46),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.04),
		"belt_metal": Color(0.82, 0.70, 0.38),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——曳地长裙紫缘、垂云鬓×2、金步摇×2、
	##      披帛×2、眉间花钿、腰间玉佩丝绦；
	##      剪影为温婉娴静、裙曳生姿的江东佳人。
	## English: signature parts — floor-length skirt with plum trim,
	##          drooping cloud side-hair x2, gold buyao x2, shawl
	##          ribbons x2, forehead flower dot, jade pendant on silk
	##          cord; silhouette: the serene elder Qiao beauty.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.72, 0.38)
	var plum: Color = C["robe2"]
	# —— 曳地长裙：裙摆加长 + 紫缘 / floor-length skirt with plum hem ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.060, H * 0.066, H * 0.05, Vector3(0, -H * 0.375, 0), plum, Vector3.ZERO, 0.0, 0.85, 14)
	hem.scale.z = 0.82
	# —— 垂云鬓 ×2 / drooping cloud side-hair ——
	_cap(r["head"], hr * 0.10, hr * 0.62, Vector3(-hr * 0.86, hr * 0.72, -hr * 0.05), C["hair"], Vector3(20, 0, 14), 0.0, 0.95, 6)
	_cap(r["head"], hr * 0.10, hr * 0.62, Vector3(hr * 0.86, hr * 0.72, -hr * 0.05), C["hair"], Vector3(20, 0, -14), 0.0, 0.95, 6)
	# —— 金步摇 ×2（簪杆+坠珠）/ gold buyao ornaments ——
	for side: float in [-1.0, 1.0]:
		var buyao := _pivot(r["head"], Vector3(side * hr * 0.60, hr * 1.12, -hr * 0.05))
		if side < 0.0:
			r["buyao_l"] = buyao
		else:
			r["buyao_r"] = buyao
		_cyl(buyao, hr * 0.013, hr * 0.013, hr * 0.85, Vector3.ZERO, gold, Vector3(0, 0, side * 90), 0.9, 0.3, 6)
		_sph(buyao, hr * 0.045, Vector3(side * hr * 0.42, hr * 0.02, 0), gold, Vector3.ONE, 0.9, 0.3)
		_cyl(buyao, hr * 0.007, hr * 0.007, hr * 0.45, Vector3(side * hr * 0.42, -hr * 0.20, hr * 0.02), gold, Vector3(0, 0, side * 6.0), 0.9, 0.3, 5)
		_sph(buyao, hr * 0.04, Vector3(side * hr * 0.42, -hr * 0.43, hr * 0.03), Color(0.58, 0.36, 0.56), Vector3.ONE, 0.2, 0.3)
	# —— 披帛 ×2（金缘）/ shawl ribbons ——
	for side: float in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.090, H * 0.052, -H * 0.005))
		pibo.rotation_degrees = Vector3(0, 0, side * 5.0)
		if side < 0.0:
			r["pibo_l"] = pibo
		else:
			r["pibo_r"] = pibo
		_box(pibo, Vector3(H * 0.040, H * 0.40, H * 0.006), Vector3(side * H * 0.008, -H * 0.20, 0), C["robe"])
		_box(pibo, Vector3(H * 0.044, H * 0.008, H * 0.007), Vector3(side * H * 0.008, -H * 0.395, 0), gold, Vector3.ZERO, 0.5, 0.5)
	# —— 眉间花钿 / forehead flower dot ——
	_sph(r["head"], hr * 0.048, Vector3(0, hr * 1.04, hr * 0.88), Color(0.62, 0.34, 0.58), Vector3(1.0, 0.7, 0.4))
	# —— 腰间玉佩丝绦 / jade pendant on silk cord ——
	_cyl(r["hips"], H * 0.004, H * 0.004, H * 0.06, Vector3(H * 0.05, -H * 0.02, H * 0.07), Color(0.55, 0.68, 0.60), Vector3(0, 0, 18), 0.0, 0.5, 5)
	_sph(r["hips"], H * 0.014, Vector3(H * 0.062, -H * 0.055, H * 0.078), Color(0.55, 0.72, 0.62), Vector3.ONE, 0.1, 0.35)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加步摇与披帛微动 / base pose plus gentle sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("buyao_l"):
		rig["buyao_l"].rotation_degrees.z = -6.0 + sin(t * 1.6) * 4.0
		rig["buyao_r"].rotation_degrees.z = 6.0 - sin(t * 1.6 + 1.0) * 4.0
	if rig.has("pibo_l"):
		rig["pibo_l"].rotation_degrees.z = -5.0 - sin(t * 1.2) * 2.0
		rig["pibo_r"].rotation_degrees.z = 5.0 + sin(t * 1.2 + 0.8) * 2.0
