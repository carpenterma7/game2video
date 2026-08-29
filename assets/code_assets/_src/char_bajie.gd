extends "res://assets/char_base.gd"
## @id   char_bajie
## @name 猪八戒 / Zhu Bajie
## @category character
## @tags 西游,天蓬元帅,猪八戒,大耳,长吻,大腹,九齿钉耙
## @desc 天蓬元帅错投猪胎：粉白猪头大耳扇风、前伸长吻带双鼻孔、獠牙微露、大腹便便，手持九齿钉耙。Marshal Tianpeng reborn as a pig: pink-white head with flapping big ears, protruding snout with nostrils and tusks, huge belly, wielding the Nine-Tooth Rake.
## @usage preload("res://assets/char_bajie.gd").new()

@export var armed := true  ## 自动佩戴九齿钉耙 / auto-wield the Nine-Tooth Rake

func _define() -> Dictionary:
	## 中文：体型容貌——大猪头、粉白皮肤、壮硕大腹、灰蓝僧衣
	## English: body & face — big pig head, pink-white skin, heavy
	##          belly, grey-blue monk garb
	return {
		"height": 1.80, "bulk": 1.30, "shoulder_w": 1.1, "head_scale": 1.2,
		"skin": Color(0.88, 0.72, 0.66),
		"robe": Color(0.38, 0.42, 0.52), "robe2": Color(0.24, 0.27, 0.36),
		"armor_on": false,
		"hair": Color(0.06, 0.04, 0.03),
		"belt_metal": Color(0.60, 0.45, 0.25),
		"beard": "none", "brow": "thick", "eye": "narrow",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——大耳扇×2、前伸长吻、鼻孔×2、獠牙×2、
	##      大腹球+腹中线、僧裙补丁×2、护腕×2。
	## English: signature parts — big flapping ears ×2, protruding
	##          snout, nostrils ×2, tusks ×2, belly sphere with mid
	##          line, skirt patches ×2, wrist wraps ×2.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var skin: Color = C["skin"]
	# —— 大耳扇 ×2 / big flapping ears ×2 ——
	_sph(r["head"], hr * 0.55, Vector3(-hr * 1.12, hr * 0.75, -hr * 0.05), skin, Vector3(0.28, 1.0, 0.75))
	_sph(r["head"], hr * 0.55, Vector3(hr * 1.12, hr * 0.75, -hr * 0.05), skin, Vector3(0.28, 1.0, 0.75))
	# —— 前伸长吻 / protruding snout ——
	_cyl(r["head"], hr * 0.34, hr * 0.38, hr * 0.8, Vector3(0, hr * 0.55, hr * 0.85), skin, Vector3(90, 0, 0), 0.0, 0.7, 12)
	# —— 鼻孔 ×2 / nostrils ×2 ——
	_sph(r["head"], hr * 0.055, Vector3(-hr * 0.11, hr * 0.55, hr * 1.22), Color(0.50, 0.32, 0.30), Vector3(0.8, 0.9, 0.5))
	_sph(r["head"], hr * 0.055, Vector3(hr * 0.11, hr * 0.55, hr * 1.22), Color(0.50, 0.32, 0.30), Vector3(0.8, 0.9, 0.5))
	# —— 獠牙 ×2 / tusks ×2 ——
	_cyl(r["head"], hr * 0.032, hr * 0.004, hr * 0.22, Vector3(-hr * 0.3, hr * 0.33, hr * 0.8), Color(0.95, 0.92, 0.85), Vector3(15, 0, -18))
	_cyl(r["head"], hr * 0.032, hr * 0.004, hr * 0.22, Vector3(hr * 0.3, hr * 0.33, hr * 0.8), Color(0.95, 0.92, 0.85), Vector3(15, 0, 18))
	# —— 大腹球 + 腹中线 / belly sphere with mid line ——
	_sph(r["spine"], H * 0.105, Vector3(0, -H * 0.01, H * 0.095), skin, Vector3(1.25, 0.95, 0.85))
	_box(r["spine"], Vector3(0.008, H * 0.12, 0.005), Vector3(0, -H * 0.03, H * 0.185), Color(0.74, 0.55, 0.5))
	# —— 僧裙补丁 ×2 / skirt patches ×2 ——
	_box(r["hips"], Vector3(H * 0.06, H * 0.07, 0.008), Vector3(-H * 0.045, -H * 0.14, H * 0.085), Color(0.30, 0.34, 0.44), Vector3(0, 0, 10))
	_box(r["hips"], Vector3(H * 0.05, H * 0.05, 0.008), Vector3(H * 0.05, -H * 0.18, H * 0.08), Color(0.45, 0.48, 0.56), Vector3(0, 0, -14))
	# —— 护腕 ×2 / wrist wraps ×2 ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.03, Vector3(0, -H * 0.135, 0), C["robe2"])
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.03, Vector3(0, -H * 0.135, 0), C["robe2"])
	# —— 武器：九齿钉耙 / auto-wield the Nine-Tooth Rake ——
	if armed:
		var w := load("res://assets/wp_nine_rake.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
