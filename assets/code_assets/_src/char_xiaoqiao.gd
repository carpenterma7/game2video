extends "res://assets/char_base.gd"
## @id   char_xiaoqiao
## @name 小乔 / Xiao Qiao
## @category character
## @tags 三国,东吴,江东二乔,活泼,双髻,珠花,长裙
## @desc 江东二乔之妹：活泼灵秀，桃粉长裙翩然，双环髻上金钗珠花层层。The younger Qiao: lively and bright, a peach-pink gown aflutter, double hair buns dressed with gold pins and pearl flowers.
## @usage preload("res://assets/char_xiaoqiao.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、娇小活泼、桃粉长裙
	## English: body & face — petite female figure, lively, pink gown
	return {
		"height": 1.62, "bulk": 0.76, "shoulder_w": 0.84, "head_scale": 0.98,
		"skin": Color(0.96, 0.87, 0.79),
		"robe": Color(0.82, 0.48, 0.52), "robe2": Color(0.56, 0.24, 0.34),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.04),
		"belt_metal": Color(0.85, 0.70, 0.30),
		"beard": "none", "brow": "thin", "eye": "round",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——双环髻×2、金钗×2、珠花×4、垂缨络×2、
	##      曳地长裙粉缘、披帛×2、花钿与笑靥；发饰层层繁丽。
	## English: signature parts — double hair buns x2, gold pins x2,
	##          pearl flowers x4, dangling tassels x2, floor-length
	##          pink skirt, shawl ribbons x2, forehead dot and dimples;
	##          the most richly ornamented hair in Jiangdong.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.72, 0.30)
	var pearl := Color(0.94, 0.90, 0.86)
	var rose: Color = C["robe2"]
	# —— 曳地长裙：裙摆加长 + 粉缘 / floor-length skirt with rose hem ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.058, H * 0.064, H * 0.05, Vector3(0, -H * 0.375, 0), rose, Vector3.ZERO, 0.0, 0.85, 14)
	hem.scale.z = 0.82
	# —— 双环髻 ×2 / double hair buns ——
	for side: float in [-1.0, 1.0]:
		_torus(r["head"], hr * 0.16, hr * 0.09, Vector3(side * hr * 0.55, hr * 1.22, -hr * 0.10), C["hair"], Vector3(70, 0, side * 10.0))
		_sph(r["head"], hr * 0.14, Vector3(side * hr * 0.55, hr * 1.30, -hr * 0.10), C["hair"])
	# —— 金钗 ×2 / gold pins ——
	_cyl(r["head"], hr * 0.012, hr * 0.012, hr * 0.9, Vector3(-hr * 0.55, hr * 1.32, -hr * 0.05), gold, Vector3(0, 0, 78), 0.9, 0.3, 5)
	_cyl(r["head"], hr * 0.012, hr * 0.012, hr * 0.9, Vector3(hr * 0.55, hr * 1.32, -hr * 0.05), gold, Vector3(0, 0, -78), 0.9, 0.3, 5)
	# —— 珠花 ×4（珠+花心）/ pearl flowers ——
	for i in range(4):
		var a := -0.5 + i * 0.33
		var az: float = abs(a) * hr * 0.3
		_sph(r["head"], hr * 0.055, Vector3(a * hr * 0.9, hr * 1.28, -hr * 0.18 + az), pearl, Vector3.ONE, 0.15, 0.35)
		_sph(r["head"], hr * 0.03, Vector3(a * hr * 0.9, hr * 1.36, -hr * 0.20 + az), Color(0.85, 0.40, 0.50), Vector3.ONE, 0.15, 0.35)
	# —— 垂缨络 ×2（珠链+坠珠）/ dangling pearl tassels ——
	for side: float in [-1.0, 1.0]:
		var tassel := _pivot(r["head"], Vector3(side * hr * 0.55, hr * 1.10, hr * 0.10))
		if side < 0.0:
			r["tassel_l"] = tassel
		else:
			r["tassel_r"] = tassel
		_cyl(tassel, hr * 0.006, hr * 0.006, hr * 0.5, Vector3.ZERO, gold, Vector3(0, 0, side * 8.0), 0.9, 0.3, 4)
		_sph(tassel, hr * 0.045, Vector3(0, -hr * 0.28, 0), pearl, Vector3.ONE, 0.15, 0.35)
		_sph(tassel, hr * 0.030, Vector3(0, -hr * 0.40, 0), Color(0.85, 0.40, 0.50), Vector3.ONE, 0.15, 0.35)
	# —— 披帛 ×2 / shawl ribbons ——
	for side: float in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.088, H * 0.050, -H * 0.005))
		pibo.rotation_degrees = Vector3(0, 0, side * 5.0)
		if side < 0.0:
			r["pibo_l"] = pibo
		else:
			r["pibo_r"] = pibo
		_box(pibo, Vector3(H * 0.038, H * 0.38, H * 0.006), Vector3(side * H * 0.008, -H * 0.19, 0), C["robe"])
	# —— 花钿与笑靥 / forehead dot and dimple dots ——
	_sph(r["head"], hr * 0.045, Vector3(0, hr * 1.04, hr * 0.88), Color(0.80, 0.28, 0.36), Vector3(1.0, 0.7, 0.4))
	_sph(r["head"], hr * 0.04, Vector3(-hr * 0.55, hr * 0.55, hr * 0.66), Color(0.88, 0.55, 0.58), Vector3(1.0, 0.6, 0.3))
	_sph(r["head"], hr * 0.04, Vector3(hr * 0.55, hr * 0.55, hr * 0.66), Color(0.88, 0.55, 0.58), Vector3(1.0, 0.6, 0.3))

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加缨络轻跳与披帛飘动 / base pose plus bouncy tassels
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("tassel_l"):
		rig["tassel_l"].rotation_degrees.z = -8.0 + sin(t * 3.2) * 7.0
		rig["tassel_r"].rotation_degrees.z = 8.0 - sin(t * 3.2 + 0.9) * 7.0
	if rig.has("pibo_l"):
		rig["pibo_l"].rotation_degrees.z = -5.0 - sin(t * 2.2) * 3.5
		rig["pibo_r"].rotation_degrees.z = 5.0 + sin(t * 2.2 + 0.7) * 3.5
