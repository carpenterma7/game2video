extends "res://assets/char_base.gd"
## @id   char_diaochan
## @name 貂蝉 / Diao Chan
## @category character
## @tags 三国,四大美人,闭月,歌姬,长裙,步摇
## @desc 闭月之貌的绝代歌姬：云鬓花颜、步摇耳坠、绣花披帛、绯红长裙曳地，无武器。The legendary beauty: flowing hair with dangling gold buyao ornaments, embroidered shawl ribbons, floor-length crimson skirt; unarmed.
## @usage preload("res://assets/char_diaochan.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、长裙曳地、发髻花颜
	## English: body & face — female figure, floor-length skirt, hair bun
	return {
		"height": 1.66, "bulk": 0.78, "shoulder_w": 0.88, "head_scale": 0.96,
		"skin": Color(0.95, 0.84, 0.74),
		"robe": Color(0.62, 0.22, 0.28), "robe2": Color(0.38, 0.10, 0.15),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.04),
		"belt_metal": Color(0.85, 0.68, 0.28),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——曳地长裙（裙摆放大）与金缘、步摇耳坠 ×2、
	##      绣花披帛 ×2、发髻金钗、眉间花钿与腰间丝绦；
	##      剪影为纤腰长裙步摇摇曳的美人。
	## English: signature parts — floor-length skirt (hem enlarged) with
	##          gold trim, buyao dangle ornaments x2, embroidered shawl
	##          ribbons x2, gold hairpin, forehead flower dot and silk
	##          waist bow; silhouette: slender waist, long skirt,
	##          swaying ornaments.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.85, 0.68, 0.28)
	var red: Color = C["robe"]
	# —— 曳地长裙：裙摆加长 / floor-length skirt ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.055, Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.82
	# —— 步摇耳坠 ×2（金簪+珠链+坠珠）/ buyao dangling ornaments ——
	for side in [-1.0, 1.0]:
		var buyao := _pivot(r["head"], Vector3(side * hr * 0.55, hr * 1.12, -hr * 0.10))
		buyao.rotation_degrees = Vector3(0, 0, side * 8.0)
		if side < 0.0:
			r["buyao_l"] = buyao
		else:
			r["buyao_r"] = buyao
		_cyl(buyao, hr * 0.016, hr * 0.016, hr * 1.1, Vector3.ZERO, gold, Vector3(0, 0, side * 90), 0.9, 0.3, 6)
		_sph(buyao, hr * 0.07, Vector3(side * hr * 0.55, hr * 0.03, 0), gold, Vector3.ONE, 0.9, 0.3)
		_cyl(buyao, hr * 0.010, hr * 0.010, hr * 0.62, Vector3(side * hr * 0.55, -hr * 0.26, hr * 0.04), gold, Vector3(0, 0, side * 6.0), 0.9, 0.3, 6)
		_sph(buyao, hr * 0.055, Vector3(side * hr * 0.55, -hr * 0.60, hr * 0.05), Color(0.55, 0.20, 0.30), Vector3.ONE, 0.2, 0.3)
	# —— 发髻金钗 / gold hairpin through the bun ——
	_cyl(r["head"], hr * 0.014, hr * 0.014, hr * 1.2, Vector3(0, hr * 1.34, -hr * 0.20), gold, Vector3(0, 0, 80), 0.9, 0.3, 6)
	_sph(r["head"], hr * 0.05, Vector3(-hr * 0.58, hr * 1.30, -hr * 0.20), gold, Vector3.ONE, 0.9, 0.3)
	# —— 眉间花钿 / forehead flower dot ——
	_sph(r["head"], hr * 0.055, Vector3(0, hr * 1.02, hr * 0.90), Color(0.70, 0.20, 0.26), Vector3(1.0, 0.7, 0.4))
	# —— 腰间丝绦 + 蝴蝶结 + 垂穗 / silk waist bow with tassels ——
	_box(r["hips"], Vector3(H * 0.010, H * 0.035, H * 0.010), Vector3(0, 0, H * 0.062), gold, Vector3(0, 0, 0), 0.5, 0.5)
	_sph(r["hips"], H * 0.011, Vector3(-H * 0.020, -H * 0.005, H * 0.064), red, Vector3(1.2, 0.7, 0.5))
	_sph(r["hips"], H * 0.011, Vector3(H * 0.020, -H * 0.005, H * 0.064), red, Vector3(1.2, 0.7, 0.5))
	_cap(r["hips"], H * 0.006, H * 0.09, Vector3(-H * 0.012, -H * 0.05, H * 0.060), gold, Vector3(6, 0, 0), 0.0, 0.7, 5)
	_cap(r["hips"], H * 0.006, H * 0.08, Vector3(H * 0.012, -H * 0.05, H * 0.060), gold, Vector3(6, 0, -6), 0.0, 0.7, 5)
	# —— 绣花披帛 ×2（含金缘）/ embroidered shawl ribbons ——
	for side in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.095, H * 0.050, -H * 0.005))
		pibo.rotation_degrees = Vector3(0, 0, side * 5.0)
		if side < 0.0:
			r["pibo_l"] = pibo
		else:
			r["pibo_r"] = pibo
		_box(pibo, Vector3(H * 0.044, H * 0.40, H * 0.007), Vector3(side * H * 0.008, -H * 0.20, 0), red)
		_box(pibo, Vector3(H * 0.050, H * 0.010, H * 0.008), Vector3(side * H * 0.008, -H * 0.395, 0), gold, Vector3.ZERO, 0.6, 0.5)
		_box(pibo, Vector3(H * 0.050, H * 0.010, H * 0.008), Vector3(side * H * 0.008, -H * 0.005, 0), gold, Vector3.ZERO, 0.6, 0.5)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加步摇与披帛微动 / base pose plus buyao & ribbon sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("buyao_l"):
		rig["buyao_l"].rotation_degrees.z = -7.0 + sin(t * 2.1) * 6.0
		rig["buyao_r"].rotation_degrees.z = 7.0 - sin(t * 2.1 + 1.2) * 6.0
	if rig.has("pibo_l"):
		rig["pibo_l"].rotation_degrees.z = -5.0 - sin(t * 1.4) * 2.5
		rig["pibo_r"].rotation_degrees.z = 5.0 + sin(t * 1.4 + 0.8) * 2.5
