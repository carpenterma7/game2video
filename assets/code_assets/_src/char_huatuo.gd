extends "res://assets/char_base.gd"
## @id   char_huatuo
## @name 华佗 / Hua Tuo
## @category character
## @tags 三国,神医,青衫,药箱,葫芦,白须短髯
## @desc 一代神医：青衫布巾白须短髯，背负药箱腰悬葫芦，济世行医。The legendary physician: green-cloth robe and cloth hood with a short white beard, medicine box on the back and gourd at the waist.
## @usage preload("res://assets/char_huatuo.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——清癯长者、白须短髯、青衫布巾
	## English: body & face — lean elder, short white beard, green robe and cloth hood
	return {
		"height": 1.70, "bulk": 0.92, "shoulder_w": 0.96, "head_scale": 0.98,
		"skin": Color(0.92, 0.80, 0.68),
		"robe": Color(0.18, 0.40, 0.36), "robe2": Color(0.11, 0.26, 0.24),
		"armor_on": false,
		"hair": Color(0.85, 0.85, 0.82),
		"belt_metal": Color(0.55, 0.44, 0.26),
		"beard": "short", "brow": "thin", "eye": "normal",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——背后药箱（木箱+箱盖+铜扣×2+药草束）、
	##      箱背带×2、前腰葫芦（葫芦+木塞+系绳）、袖口布缘×2、
	##      腰间布带结与胸前药签串×3；剪影为背箱悬壶的老医者。
	## English: signature parts — medicine box on the back (wood box +
	##          lid + brass clasps x2 + herb bundle), carrying straps
	##          x2, front-waist gourd (+ stopper + cord), cloth cuff
	##          trims x2, waist cloth knot and chest medicine tags x3;
	##          silhouette: an old healer with box and gourd.
	var H := float(C["height"])
	var wood := Color(0.42, 0.29, 0.16)
	var wood2 := Color(0.32, 0.22, 0.12)
	var brass: Color = C["belt_metal"]
	var gourd_col := Color(0.62, 0.38, 0.16)
	# —— 背后药箱 / medicine box on the back ——
	_box(r["chest"], Vector3(H * 0.13, H * 0.15, H * 0.060), Vector3(0, H * 0.05, -H * 0.075), wood)
	_box(r["chest"], Vector3(H * 0.135, H * 0.015, H * 0.065), Vector3(0, H * 0.115, -H * 0.075), wood2)
	_sph(r["chest"], H * 0.008, Vector3(-H * 0.045, H * 0.02, -H * 0.108), brass, Vector3.ONE, 0.85, 0.3)
	_sph(r["chest"], H * 0.008, Vector3(H * 0.045, H * 0.02, -H * 0.108), brass, Vector3.ONE, 0.85, 0.3)
	# 药草束 / herb bundle standing in the box
	_cap(r["chest"], H * 0.010, H * 0.07, Vector3(0, H * 0.19, -H * 0.075), Color(0.25, 0.42, 0.20), Vector3(4, 0, 0), 0.0, 0.8, 5)
	# —— 箱背带 ×2 / carrying straps ——
	_box(r["chest"], Vector3(H * 0.020, H * 0.16, H * 0.008), Vector3(-H * 0.055, H * 0.05, H * 0.055), Color(0.30, 0.20, 0.11), Vector3(0, 0, 18))
	_box(r["chest"], Vector3(H * 0.020, H * 0.16, H * 0.008), Vector3(H * 0.055, H * 0.05, H * 0.055), Color(0.30, 0.20, 0.11), Vector3(0, 0, -18))
	# —— 前腰葫芦 / gourd at the front waist ——
	_sph(r["hips"], H * 0.032, Vector3(H * 0.075, -H * 0.02, H * 0.075), gourd_col)
	_sph(r["hips"], H * 0.017, Vector3(H * 0.075, H * 0.012, H * 0.075), gourd_col)
	_cyl(r["hips"], H * 0.007, H * 0.007, H * 0.020, Vector3(H * 0.075, H * 0.026, H * 0.075), Color(0.40, 0.26, 0.14))
	_torus(r["hips"], H * 0.019, H * 0.004, Vector3(H * 0.075, -H * 0.002, H * 0.075), Color(0.35, 0.22, 0.12), Vector3(90, 0, 0))
	# —— 袖口布缘 ×2 / cloth cuff trims ——
	_cyl(r["elbow_l"], H * 0.028, H * 0.026, H * 0.028, Vector3(0, -H * 0.145, 0), wood2)
	_cyl(r["elbow_r"], H * 0.028, H * 0.026, H * 0.028, Vector3(0, -H * 0.145, 0), wood2)
	# —— 腰间布带结 / waist cloth knot ——
	_box(r["hips"], Vector3(H * 0.020, H * 0.030, H * 0.010), Vector3(-H * 0.055, 0, H * 0.068), wood2)
	# —— 胸前药签串 ×3 / chest medicine tags x3 ——
	for i: int in range(3):
		var tx := (i - 1) * H * 0.022
		_box(r["chest"], Vector3(H * 0.014, H * 0.040, H * 0.004),
			Vector3(tx, -H * 0.005, H * 0.072), wood, Vector3(0, 0, tx * 30.0))
