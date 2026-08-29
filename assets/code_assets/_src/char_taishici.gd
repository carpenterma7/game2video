extends "res://assets/char_base.gd"
## @id   char_taishici
## @name 太史慈 / Taishi Ci
## @category character
## @tags 三国,东吴,猿臂善射,信义笃烈,双铁戟,轻甲
## @desc 猿臂善射的东吴骁将：臂展过人、轻甲抹额，双手各持铁戟。The long-armed archer of Wu: arms past ordinary reach, light armor and gold band, an iron halberd in each hand.
## @usage preload("res://assets/char_taishici.gd").new()

@export var armed := true  ## 自动佩戴双铁戟 / auto-wield the double halberds

func _define() -> Dictionary:
	## 中文：体型容貌——高大长臂、轻甲、束发抹额
	## English: body & face — tall with long arms, light armor, hair band
	return {
		"height": 1.90, "bulk": 1.06, "shoulder_w": 1.05, "head_scale": 1.0,
		"skin": Color(0.88, 0.70, 0.54),
		"robe": Color(0.40, 0.34, 0.22), "robe2": Color(0.24, 0.20, 0.13),
		"armor": Color(0.58, 0.56, 0.50), "metal": 0.55,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.80, 0.64, 0.26),
		"beard": "short", "brow": "thick", "eye": "normal",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——猿臂（肘腕枢轴下移+上臂衔接段）、抹额金环、
	##      束臂缚×2、护腕×2、胸甲缘带与腰带绦；
	##      剪影为长臂双戟、轻装迅捷的骁将。
	## English: signature parts — ape arms (lower elbow/hand pivots with
	##          upper-arm link), gold forehead band, arm bindings x2,
	##          bracers x2, chest armor trim and waist ribbon;
	##          silhouette: the long-armed warrior with twin halberds.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.80, 0.64, 0.26)
	var iron: Color = C["armor"]
	var robe_col: Color = C["robe"]
	# —— 猿臂：肘/腕下移 + 上臂衔接段 / ape arms: longer reach ——
	for sfx: String in ["l", "r"]:
		r["elbow_" + sfx].position.y -= H * 0.038
		r["hand_" + sfx].position.y -= H * 0.034
		_cap(r["arm_" + sfx], H * 0.026, H * 0.085, Vector3(0, -H * 0.170, 0), robe_col)
	# —— 抹额金环 / gold forehead band ——
	_cyl(r["head"], hr * 1.05, hr * 1.07, hr * 0.10, Vector3(0, hr * 1.10, 0), gold, Vector3.ZERO, 0.85, 0.3, 14)
	# —— 束臂缚 ×2 / arm bindings ——
	_torus(r["arm_l"], H * 0.029, H * 0.008, Vector3(0, -H * 0.055, 0), Color(0.55, 0.14, 0.10))
	_torus(r["arm_r"], H * 0.029, H * 0.008, Vector3(0, -H * 0.055, 0), Color(0.55, 0.14, 0.10))
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.025, H * 0.023, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.6, 0.4)
	_cyl(r["elbow_r"], H * 0.025, H * 0.023, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.6, 0.4)
	# —— 胸甲缘带 / chest armor trim ——
	_box(r["chest"], Vector3(H * 0.140, H * 0.012, H * 0.012), Vector3(0, H * 0.098, H * 0.045), gold, Vector3.ZERO, 0.7, 0.4)
	# —— 腰带绦与流苏 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.11, H * 0.008), Vector3(H * 0.048, -H * 0.015, H * 0.074), gold, Vector3(0, 0, 14))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(H * 0.058, -H * 0.075, H * 0.072), gold, Vector3(8, 0, 8), 0.0, 0.7, 5)
	# —— 武器：双铁戟左右手各一 / twin halberds, one per hand ——
	if armed:
		var w := load("res://assets/wp_double_halberd.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
			var wp2: Node3D = w.new()
			weapon_anchor_l.add_child(wp2)
