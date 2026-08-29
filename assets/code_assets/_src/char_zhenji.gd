extends "res://assets/char_base.gd"
## @id   char_zhenji
## @name 甄姬 / Lady Zhen
## @category character
## @tags 三国,曹魏,洛神,翩若惊鸿,云鬓,披帛,长裙
## @desc 洛神再世的绝代佳人：云鬓花颜、月白长裙曳地、披帛飘带凌波微步。A beauty likened to the Goddess of the Luo River: cloud-dark hair, moon-white gown sweeping the floor, ribbons drifting like ripples.
## @usage preload("res://assets/char_zhenji.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、云鬓花颜、月白青裙
	## English: body & face — female figure, cloud hair, moon-white gown
	return {
		"height": 1.66, "bulk": 0.78, "shoulder_w": 0.86, "head_scale": 0.96,
		"skin": Color(0.95, 0.85, 0.76),
		"robe": Color(0.74, 0.83, 0.86), "robe2": Color(0.40, 0.56, 0.64),
		"armor_on": false,
		"hair": Color(0.06, 0.05, 0.05),
		"belt_metal": Color(0.80, 0.72, 0.40),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——曳地长裙与青缘、云鬓×2、金步摇×2、
	##      披帛飘带×2、眉间花钿、腰间丝绦垂穗；
	##      剪影为凌波微步、罗袜生尘的洛水仙子。
	## English: signature parts — floor-length skirt with teal trim,
	##          cloud side-hair x2, gold buyao ornaments x2, drifting
	##          shawl ribbons x2, forehead flower dot, silk waist
	##          tassels; silhouette: the river goddess walking on mist.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.74, 0.40)
	var teal: Color = C["robe2"]
	# —— 曳地长裙：裙摆加长 + 青缘 / floor-length skirt with teal hem ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.060, H * 0.066, H * 0.05, Vector3(0, -H * 0.375, 0), teal, Vector3.ZERO, 0.0, 0.85, 14)
	hem.scale.z = 0.82
	# —— 云鬓 ×2 / cloud side-hair ——
	_sph(r["head"], hr * 0.34, Vector3(-hr * 0.82, hr * 0.78, -hr * 0.10), C["hair"], Vector3(0.7, 1.1, 0.8))
	_sph(r["head"], hr * 0.34, Vector3(hr * 0.82, hr * 0.78, -hr * 0.10), C["hair"], Vector3(0.7, 1.1, 0.8))
	# —— 金步摇 ×2（簪杆+坠珠）/ gold buyao ornaments ——
	for side: float in [-1.0, 1.0]:
		var buyao := _pivot(r["head"], Vector3(side * hr * 0.62, hr * 1.10, -hr * 0.05))
		if side < 0.0:
			r["buyao_l"] = buyao
		else:
			r["buyao_r"] = buyao
		_cyl(buyao, hr * 0.014, hr * 0.014, hr * 0.9, Vector3.ZERO, gold, Vector3(0, 0, side * 90), 0.9, 0.3, 6)
		_sph(buyao, hr * 0.05, Vector3(side * hr * 0.45, hr * 0.02, 0), gold, Vector3.ONE, 0.9, 0.3)
		_cyl(buyao, hr * 0.008, hr * 0.008, hr * 0.5, Vector3(side * hr * 0.45, -hr * 0.22, hr * 0.03), gold, Vector3(0, 0, side * 6.0), 0.9, 0.3, 5)
		_sph(buyao, hr * 0.045, Vector3(side * hr * 0.45, -hr * 0.48, hr * 0.04), Color(0.36, 0.58, 0.62), Vector3.ONE, 0.2, 0.3)
	# —— 披帛飘带 ×2（金缘）/ drifting shawl ribbons ——
	for side: float in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.092, H * 0.052, -H * 0.005))
		pibo.rotation_degrees = Vector3(0, 0, side * 5.0)
		if side < 0.0:
			r["pibo_l"] = pibo
		else:
			r["pibo_r"] = pibo
		_box(pibo, Vector3(H * 0.042, H * 0.42, H * 0.006), Vector3(side * H * 0.008, -H * 0.21, 0), C["robe"])
		_box(pibo, Vector3(H * 0.046, H * 0.008, H * 0.007), Vector3(side * H * 0.008, -H * 0.415, 0), gold, Vector3.ZERO, 0.5, 0.5)
	# —— 眉间花钿 / forehead flower dot ——
	_sph(r["head"], hr * 0.05, Vector3(0, hr * 1.04, hr * 0.88), Color(0.42, 0.62, 0.66), Vector3(1.0, 0.7, 0.4))
	# —— 腰间丝绦垂穗 / silk waist cord with tassels ——
	_cap(r["hips"], H * 0.006, H * 0.10, Vector3(-H * 0.012, -H * 0.06, H * 0.062), teal, Vector3(6, 0, 0), 0.0, 0.8, 5)
	_cap(r["hips"], H * 0.006, H * 0.09, Vector3(H * 0.012, -H * 0.055, H * 0.062), teal, Vector3(6, 0, -6), 0.0, 0.8, 5)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加步摇与披帛微动 / base pose plus buyao & ribbon sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("buyao_l"):
		rig["buyao_l"].rotation_degrees.z = -6.0 + sin(t * 1.9) * 5.0
		rig["buyao_r"].rotation_degrees.z = 6.0 - sin(t * 1.9 + 1.1) * 5.0
	if rig.has("pibo_l"):
		rig["pibo_l"].rotation_degrees.z = -5.0 - sin(t * 1.3) * 3.0
		rig["pibo_l"].rotation_degrees.x = sin(t * 1.1) * 4.0
		rig["pibo_r"].rotation_degrees.z = 5.0 + sin(t * 1.3 + 0.9) * 3.0
		rig["pibo_r"].rotation_degrees.x = sin(t * 1.1 + 0.6) * 4.0
