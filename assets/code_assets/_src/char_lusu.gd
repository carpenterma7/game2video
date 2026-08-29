extends "res://assets/char_base.gd"
## @id   char_lusu
## @name 鲁肃 / Lu Su
## @category character
## @tags 三国,东吴,都督,忠厚长者,指囷相赠,美髯,拱手,广袖
## @desc 东吴忠厚长者：宽袍广袖、美髯垂胸，拱手而立，腰间粮囊常满。The kindly elder statesman of Wu: generous robe and sleeves, drooping beard, hands folded within his sleeves, grain pouch never empty.
## @usage preload("res://assets/char_lusu.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——宽厚体态、美髯、棕黄宽袍
	## English: body & face — broad and warm, droopy beard, brown robe
	return {
		"height": 1.80, "bulk": 1.10, "shoulder_w": 1.05, "head_scale": 1.0,
		"skin": Color(0.90, 0.77, 0.62),
		"robe": Color(0.58, 0.44, 0.26), "robe2": Color(0.34, 0.25, 0.14),
		"armor_on": false,
		"hair": Color(0.10, 0.08, 0.06),
		"belt_metal": Color(0.56, 0.50, 0.30),
		"beard": "droopy", "brow": "round", "eye": "normal",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——特大广袖×2（袖手拱手）、腰间粮囊与囊绳、
	##      胸前锦缘、玉绶大流苏、巾后垂带×2、领口缘边；
	##      剪影为宽袍大袖、拱手含笑的忠厚长者。
	## English: signature parts — oversized drooping sleeves x2 (hands
	##          folded within), grain pouch with binding cord, chest
	##          brocade trim, jade ribbon with grand tassel, hood
	##          ribbons x2, collar trim; silhouette: the warm elder
	##          with folded sleeves and a smile.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var robe_col: Color = C["robe"]
	var dark: Color = C["robe2"]
	var gold := Color(0.62, 0.52, 0.28)
	# —— 特大广袖 ×2：锥形垂袖如拱手 / oversized drooping sleeves ——
	_cyl(r["elbow_l"], H * 0.030, H * 0.062, H * 0.15, Vector3(0, -H * 0.125, 0), robe_col, Vector3.ZERO, 0.0, 0.92, 12)
	_cyl(r["elbow_r"], H * 0.030, H * 0.062, H * 0.15, Vector3(0, -H * 0.125, 0), robe_col, Vector3.ZERO, 0.0, 0.92, 12)
	# —— 腰间粮囊（囊体+囊口束绳）/ grain pouch with binding cord ——
	_sph(r["hips"], H * 0.045, Vector3(-H * 0.065, -H * 0.075, H * 0.055), Color(0.72, 0.62, 0.42), Vector3(1.0, 1.25, 0.8))
	_torus(r["hips"], H * 0.020, H * 0.006, Vector3(-H * 0.065, -H * 0.020, H * 0.055), dark, Vector3(88, 0, 0))
	# —— 胸前锦缘 / chest brocade trim ——
	_box(r["chest"], Vector3(H * 0.12, H * 0.014, H * 0.010), Vector3(0, H * 0.082, H * 0.050), gold, Vector3.ZERO, 0.5, 0.55)
	# —— 玉绶大流苏 / jade ribbon with grand tassel ——
	_box(r["hips"], Vector3(H * 0.016, H * 0.15, H * 0.008), Vector3(0, -H * 0.015, H * 0.078), gold, Vector3(0, 0, 0), 0.5, 0.5)
	_cap(r["hips"], H * 0.008, H * 0.07, Vector3(0, -H * 0.095, H * 0.078), gold, Vector3(8, 0, 0), 0.0, 0.75, 5)
	# —— 巾后垂带 ×2 / hood ribbons behind ——
	_box(r["head"], Vector3(hr * 0.18, hr * 1.0, hr * 0.03), Vector3(-hr * 0.27, hr * 0.42, -hr * 0.82), robe_col, Vector3(8, 0, 6))
	_box(r["head"], Vector3(hr * 0.18, hr * 1.0, hr * 0.03), Vector3(hr * 0.27, hr * 0.42, -hr * 0.82), robe_col, Vector3(8, 0, -6))
	# —— 领口缘边 / collar trim ——
	_cyl(r["chest"], H * 0.050, H * 0.055, H * 0.03, Vector3(0, H * 0.105, 0), dark)
