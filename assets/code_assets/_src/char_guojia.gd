extends "res://assets/char_base.gd"
## @id   char_guojia
## @name 郭嘉 / Guo Jia
## @category character
## @tags 三国,曹魏,谋士,鬼才,病弱,书卷,文士巾
## @desc 曹魏鬼才谋士：清瘦病弱、面色苍白、散发文士巾，手不释卷怀拥简册。The frail genius strategist: pale sickly face, loose scholar hood, a bamboo-slip bundle never leaving his hand.
## @usage preload("res://assets/char_guojia.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——清瘦苍白、散发文士巾、素白袍
	## English: body & face — slim pale build, scholar hood, plain robe
	return {
		"height": 1.80, "bulk": 0.85, "shoulder_w": 0.92, "head_scale": 0.98,
		"skin": Color(0.94, 0.86, 0.79),
		"robe": Color(0.80, 0.77, 0.68), "robe2": Color(0.52, 0.50, 0.43),
		"armor_on": false,
		"hair": Color(0.09, 0.07, 0.06),
		"belt_metal": Color(0.55, 0.52, 0.40),
		"beard": "none", "brow": "thin", "eye": "normal",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——额前散发×3、眼下病容淡影×2、手持简册束
	##      （竹简×4+木牍+绑绳）、腰间书囊、巾后垂带×2、宽袖×2；
	##      剪影为苍白清瘦、抱卷而立的年轻谋士。
	## English: signature parts — loose forehead strands x3, faint
	##          under-eye shadows x2, hand-held bamboo slip bundle
	##          (4 slips + wood board + cord), waist book pouch, hood
	##          ribbons x2, wide sleeves x2; silhouette: the pale young
	##          strategist hugging his scrolls.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var pale: Color = C["robe"]
	var gray: Color = C["robe2"]
	var wood := Color(0.55, 0.42, 0.24)
	var bamboo := Color(0.76, 0.66, 0.44)
	# —— 额前散发 ×3 / loose forehead strands ——
	for i in range(3):
		var fx: float = -0.24 + i * 0.24
		_box(r["head"], Vector3(hr * 0.07, hr * 0.42, hr * 0.04), Vector3(fx * hr, hr * 1.02, hr * 0.72), C["hair"], Vector3(0, 0, fx * 20.0))
	# —— 眼下病容淡影 ×2 / faint under-eye shadows ——
	_box(r["head"], Vector3(hr * 0.24, hr * 0.06, hr * 0.02), Vector3(-hr * 0.38, hr * 0.68, hr * 0.84), Color(0.66, 0.64, 0.66), Vector3(0, 0, 6))
	_box(r["head"], Vector3(hr * 0.24, hr * 0.06, hr * 0.02), Vector3(hr * 0.38, hr * 0.68, hr * 0.84), Color(0.66, 0.64, 0.66), Vector3(0, 0, -6))
	# —— 手持简册束：竹简 ×4 + 木牍 + 绑绳 / bamboo slip bundle in hand ——
	var scroll := _pivot(r["hand_r"], Vector3(0, -H * 0.006, H * 0.020))
	for i in range(4):
		var zz: float = (i - 1.5) * H * 0.011
		_cap(scroll, H * 0.0045, H * 0.075, Vector3(0, 0, zz), bamboo, Vector3(6, 0, 0), 0.0, 0.8, 5)
	_box(scroll, Vector3(H * 0.014, H * 0.082, H * 0.004), Vector3(0, 0, -H * 0.021), wood)
	_torus(scroll, H * 0.010, H * 0.003, Vector3(0, 0, 0), gray, Vector3.ZERO, 0.0, 0.9)
	# —— 腰间书囊（囊体+囊盖）/ waist book pouch ——
	_sph(r["hips"], H * 0.036, Vector3(H * 0.062, -H * 0.055, H * 0.060), gray, Vector3(1.0, 1.2, 0.7))
	_cap(r["hips"], H * 0.010, H * 0.075, Vector3(H * 0.062, -H * 0.115, H * 0.058), gray, Vector3(4, 0, 0), 0.0, 0.9, 6)
	# —— 巾后垂带 ×2 / hood ribbons behind ——
	_box(r["head"], Vector3(hr * 0.17, hr * 0.95, hr * 0.03), Vector3(-hr * 0.26, hr * 0.42, -hr * 0.82), pale, Vector3(8, 0, 7))
	_box(r["head"], Vector3(hr * 0.17, hr * 0.95, hr * 0.03), Vector3(hr * 0.26, hr * 0.42, -hr * 0.82), pale, Vector3(8, 0, -7))
	# —— 宽袖 ×2 / wide sleeves ——
	_cyl(r["elbow_l"], H * 0.032, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), pale)
	_cyl(r["elbow_r"], H * 0.032, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), pale)
