extends "res://assets/char_base.gd"
## @id   char_pangtong
## @name 庞统 / Pang Tong
## @category character
## @tags 三国,蜀汉,凤雏,军师,道袍,竹简,丑貌
## @desc 凤雏先生：黑瘦矮小、容貌丑陋浓眉大耳翘鼻，道袍布巾，手持竹简。Master Phoenix Fledgling: short, dark and homely with thick brows, big ears and an upturned nose, in a plain daoist robe holding bamboo slips.
## @usage preload("res://assets/char_pangtong.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——黑瘦矮小、深肤色、浓眉细目、山羊胡、道巾
	## English: body & face — short and thin, dark skin, thick brows, narrow eyes, goatee, cloth hood
	return {
		"height": 1.62, "bulk": 0.85, "shoulder_w": 0.94, "head_scale": 0.98,
		"skin": Color(0.52, 0.36, 0.25),
		"robe": Color(0.28, 0.31, 0.35), "robe2": Color(0.18, 0.20, 0.24),
		"armor_on": false,
		"hair": Color(0.03, 0.02, 0.02),
		"belt_metal": Color(0.40, 0.32, 0.20),
		"beard": "goatee", "brow": "thick", "eye": "narrow",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——浓眉覆片×2、大耳垂×2、翘鼻加拙、
	##      手持竹简（简片×6+编绳×2）、腰间布绦与宽袖缘；
	##      剪影为布巾道袍、捧简的小个子丑学士。
	## English: signature parts — thick brow overlays x2, big earlobes
	##          x2, bulbous upturned nose, handheld bamboo slips
	##          (6 slats + 2 binding cords), waist cloth cord and wide
	##          cuff trims; silhouette: a small homely scholar in a
	##          hood holding bamboo slips.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var skinc: Color = C["skin"]
	var ink := Color(0.02, 0.01, 0.01)
	var bamboo := Color(0.68, 0.58, 0.34)
	# —— 浓眉覆片 ×2 / thick brow overlays x2 ——
	_box(r["head"], Vector3(hr * 0.36, hr * 0.10, hr * 0.06),
		Vector3(-hr * 0.38, hr * 1.18, hr * 0.84), ink, Vector3(0, 0, 12))
	_box(r["head"], Vector3(hr * 0.36, hr * 0.10, hr * 0.06),
		Vector3(hr * 0.38, hr * 1.18, hr * 0.84), ink, Vector3(0, 0, -12))
	# —— 大耳垂 ×2 / big earlobes x2 ——
	_sph(r["head"], hr * 0.22, Vector3(-hr * 0.95, hr * 0.80, 0), skinc, Vector3(0.55, 1.15, 0.75))
	_sph(r["head"], hr * 0.22, Vector3(hr * 0.95, hr * 0.80, 0), skinc, Vector3(0.55, 1.15, 0.75))
	# —— 翘鼻加拙 / bulbous upturned nose ——
	_sph(r["head"], hr * 0.13, Vector3(0, hr * 0.84, hr * 0.96), skinc, Vector3(0.85, 0.7, 0.85))
	_sph(r["head"], hr * 0.07, Vector3(0, hr * 0.90, hr * 1.02), skinc, Vector3(1.0, 0.6, 1.0))
	# —— 手持竹简（左手）/ handheld bamboo slips (left hand) ——
	var jian := _pivot(weapon_anchor_l, Vector3(0, H * 0.05, H * 0.02))
	jian.rotation_degrees = Vector3(-15, 0, 0)
	r["jian"] = jian
	for i: int in range(6):
		var jx := (i - 2.5) * H * 0.012
		var bend: float = abs(jx) * 0.6
		_box(jian, Vector3(H * 0.010, H * 0.16, H * 0.002),
			Vector3(jx, 0, -bend), bamboo, Vector3.ZERO, 0.0, 0.7)
	_box(jian, Vector3(H * 0.074, H * 0.008, H * 0.004),
		Vector3(0, H * 0.045, -H * 0.006), Color(0.35, 0.22, 0.12))
	_box(jian, Vector3(H * 0.074, H * 0.008, H * 0.004),
		Vector3(0, -H * 0.045, -H * 0.006), Color(0.35, 0.22, 0.12))
	# —— 腰间布绦 + 垂结 / waist cloth cord with knot ——
	_box(r["hips"], Vector3(H * 0.016, H * 0.034, H * 0.010), Vector3(0, 0, H * 0.068), Color(0.45, 0.34, 0.18))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(-H * 0.012, -H * 0.045, H * 0.062), Color(0.45, 0.34, 0.18), Vector3(6, 0, 6), 0.0, 0.8, 5)
	# —— 宽袖缘 ×2 / wide cuff trims x2 ——
	_cyl(r["elbow_l"], H * 0.032, H * 0.030, H * 0.030, Vector3(0, -H * 0.145, 0), Color(0.20, 0.22, 0.26))
	_cyl(r["elbow_r"], H * 0.032, H * 0.030, H * 0.030, Vector3(0, -H * 0.145, 0), Color(0.20, 0.22, 0.26))
