extends "res://assets/char_base.gd"
## @id   char_luxun
## @name 陆逊 / Lu Xun
## @category character
## @tags 三国,东吴,大都督,儒生,火烧连营,纶巾,长剑
## @desc 东吴儒生都督：白面书生、青纶巾束发，一剑定夷陵。The scholar supreme commander of Wu: fair young face, teal silk hood, the sword that decided Yiling.
## @usage preload("res://assets/char_luxun.gd").new()

@export var armed := true  ## 自动佩戴长剑 / auto-wield the straight sword

func _define() -> Dictionary:
	## 中文：体型容貌——白面书生、清瘦、白袍青缘
	## English: body & face — fair scholar, slim, white robe with teal trim
	return {
		"height": 1.83, "bulk": 0.86, "shoulder_w": 0.94, "head_scale": 0.98,
		"skin": Color(0.94, 0.83, 0.70),
		"robe": Color(0.87, 0.89, 0.86), "robe2": Color(0.38, 0.50, 0.52),
		"armor_on": false,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.50, 0.60, 0.58),
		"beard": "none", "brow": "thin", "eye": "normal",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——青纶巾与巾后垂带、青玉簪、青缘大襟×2、
	##      宽袖×2 与袖口青缘、腰间玉绦流苏；
	##      剪影为青巾白袍的儒雅青年都督。
	## English: signature parts — teal silk hood with back ribbons,
	##          jade pin, teal lapel trims x2, wide sleeves x2 with teal
	##          cuffs, jade waist ribbon with tassel; silhouette: the
	##          young commander in teal hood and white robe.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var teal: Color = C["robe2"]
	var white: Color = C["robe"]
	var jade := Color(0.45, 0.64, 0.58)
	# —— 青纶巾 / teal silk hood ——
	_cyl(r["head"], hr * 0.98, hr * 1.03, hr * 0.34, Vector3(0, hr * 1.06, 0), teal, Vector3.ZERO, 0.0, 0.9, 14)
	# —— 巾后垂带 ×2 / hood ribbons behind ——
	_box(r["head"], Vector3(hr * 0.17, hr * 0.98, hr * 0.03), Vector3(-hr * 0.26, hr * 0.42, -hr * 0.82), teal, Vector3(8, 0, 7))
	_box(r["head"], Vector3(hr * 0.17, hr * 0.98, hr * 0.03), Vector3(hr * 0.26, hr * 0.42, -hr * 0.82), teal, Vector3(8, 0, -7))
	# —— 青玉簪 / jade pin ——
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.3, Vector3(0, hr * 1.30, -hr * 0.08), jade, Vector3(0, 0, 90), 0.1, 0.4, 6)
	# —— 青缘大襟 ×2 / white lapels with teal trims ——
	_box(r["chest"], Vector3(H * 0.026, H * 0.25, H * 0.011), Vector3(-H * 0.040, H * 0.005, H * 0.052), white, Vector3(0, 0, 24))
	_box(r["chest"], Vector3(H * 0.026, H * 0.25, H * 0.011), Vector3(H * 0.040, H * 0.005, H * 0.052), white, Vector3(0, 0, -24))
	_box(r["chest"], Vector3(H * 0.008, H * 0.25, H * 0.013), Vector3(-H * 0.054, H * 0.005, H * 0.056), teal)
	_box(r["chest"], Vector3(H * 0.008, H * 0.25, H * 0.013), Vector3(H * 0.054, H * 0.005, H * 0.056), teal)
	# —— 宽袖 ×2 + 袖口青缘 / wide sleeves with teal cuffs ——
	_cyl(r["elbow_l"], H * 0.032, H * 0.040, H * 0.11, Vector3(0, -H * 0.105, 0), white)
	_cyl(r["elbow_r"], H * 0.032, H * 0.040, H * 0.11, Vector3(0, -H * 0.105, 0), white)
	_cyl(r["elbow_l"], H * 0.041, H * 0.041, H * 0.012, Vector3(0, -H * 0.155, 0), teal)
	_cyl(r["elbow_r"], H * 0.041, H * 0.041, H * 0.012, Vector3(0, -H * 0.155, 0), teal)
	# —— 腰间玉绦流苏 / jade waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.13, H * 0.008), Vector3(0, -H * 0.015, H * 0.076), jade)
	_cap(r["hips"], H * 0.006, H * 0.06, Vector3(0, -H * 0.085, H * 0.076), jade, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 武器：长剑 / auto-wield the straight sword ——
	if armed:
		var w := load("res://assets/wp_straight_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
