extends "res://assets/char_base.gd"
## @id   char_wenchou
## @name 文丑 / Wen Chou
## @category character
## @tags 三国,河北,袁绍麾下,名将,络腮美髯,丈八蛇矛
## @desc 河北名将：仪表轩昂的络腮胡猛将，皂袍钢甲护颈铁环，手持丈八蛇矛。The famed general of Hebei: a imposing warrior with droopy sideburns, black robe and steel armor with a neck ring, wielding the Serpent Spear.
## @usage preload("res://assets/char_wenchou.gd").new()

@export var armed := true  ## 自动佩戴丈八蛇矛 / auto-wield the Serpent Spear

func _define() -> Dictionary:
	## 中文：体型容貌——魁伟络腮胡、凤目浓眉、皂黑袍亮钢甲
	## English: body & face — burly with droopy sideburns, phoenix eyes, thick brows, black robe and bright steel armor
	return {
		"height": 1.94, "bulk": 1.16, "shoulder_w": 1.12, "head_scale": 1.03,
		"skin": Color(0.84, 0.64, 0.50),
		"robe": Color(0.10, 0.10, 0.12), "robe2": Color(0.06, 0.06, 0.07),
		"armor": Color(0.30, 0.29, 0.32), "metal": 0.80,
		"hair": Color(0.04, 0.03, 0.02),
		"belt_metal": Color(0.62, 0.48, 0.24),
		"beard": "droopy", "brow": "thick", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——盔顶白缨、护颈甲环、胸前斜皮带+圆扣、
	##      护腕×2、腿甲×2 与腰间绦带垂穗；
	##      剪影为黑袍白缨持蛇矛的河北猛将。
	## English: signature parts — white plume, iron neck ring,
	##          diagonal chest strap with round buckle, bracers x2,
	##          greaves x2 and waist sash with tassel; silhouette: a
	##          black-robed Hebei warrior with white plume and spear.
	var H := float(C["height"])
	var iron: Color = C["armor"]
	var brass: Color = C["belt_metal"]
	# —— 盔顶白缨 / white plume on the helm ——
	_cap(r["head"], H * 0.062 * 1.03 * 0.08, H * 0.062 * 1.03 * 0.5,
		Vector3(0, H * 0.062 * 1.03 * 1.7, 0), Color(0.88, 0.88, 0.86), Vector3(6, 0, 0), 0.0, 0.95, 6)
	# —— 护颈甲环 / iron neck guard ring ——
	_torus(r["chest"], H * 0.036, H * 0.012, Vector3(0, H * 0.105, 0), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 胸前斜皮带 + 圆扣 / diagonal chest strap with buckle ——
	_box(r["chest"], Vector3(H * 0.028, H * 0.30, H * 0.012),
		Vector3(-H * 0.02, H * 0.02, H * 0.056), iron, Vector3(0, 0, 26), 0.7, 0.5)
	_sph(r["chest"], H * 0.012, Vector3(H * 0.048, H * 0.115, H * 0.046), brass, Vector3.ONE, 0.85, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for s: String in ["l", "r"]:
		_box(r["knee_" + s], Vector3(H * 0.055, H * 0.16, H * 0.030),
			Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 腰间绦带 + 垂穗 / waist sash with tassel ——
	_box(r["hips"], Vector3(H * 0.016, H * 0.10, H * 0.010),
		Vector3(H * 0.048, -H * 0.02, H * 0.076), brass, Vector3(0, 0, 14))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(H * 0.056, -H * 0.08, H * 0.072), brass, Vector3(8, 0, -6), 0.0, 0.7, 5)
	# —— 武器：丈八蛇矛 / auto-wield the serpent spear ——
	if armed:
		var w := load("res://assets/wp_serpent_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
