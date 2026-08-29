extends "res://assets/char_base.gd"
## @id   char_zhangfei
## @name 张飞 / Zhang Fei
## @category character
## @tags 三国,蜀汉,五虎将,猛将,丈八蛇矛
## @desc 蜀汉猛将：豹头环眼、燕颔虎须、黑袍黑铁甲、魁梧壮硕，手持丈八蛇矛。The fierce general: leopard head with round glaring eyes, bristly tiger beard, black iron armor, hulking build, wielding the Serpent Spear.
## @usage preload("res://assets/char_zhangfei.gd").new()

@export var armed := true  ## 自动佩戴丈八蛇矛 / auto-wield the Serpent Spear

func _define() -> Dictionary:
	## 中文：体型容貌——豹头环眼、虎须、黑袍铁甲、魁梧
	## English: body & face — leopard head, round eyes, bristly beard, black iron armor, hulking
	return {
		"height": 1.92, "bulk": 1.25, "shoulder_w": 1.15, "head_scale": 1.04,
		"skin": Color(0.80, 0.58, 0.44),
		"robe": Color(0.07, 0.06, 0.08), "robe2": Color(0.04, 0.03, 0.05),
		"armor": Color(0.18, 0.17, 0.20), "metal": 0.80,
		"hair": Color(0.04, 0.03, 0.03),
		"belt_metal": Color(0.55, 0.42, 0.22),
		"beard": "bristly", "brow": "angled", "eye": "round",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——兽面吞头肩、胸前十字铁索、泡钉腰带、
	##      护腕腿甲与颈甲环；剪影特征为黑塔般魁梧持蛇矛。
	## English: signature parts — beast-head pauldrons, crossed chest straps,
	##          studded belt, bracers, greaves and neck ring;
	##          silhouette: a black tower with a long spear.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var iron: Color = C["armor"]
	var brass := Color(0.55, 0.42, 0.22)
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 兽面吞头肩 ×2 / beast-head pauldrons ——
	for side in [-1.0, 1.0]:
		_sph(r["chest"], H * 0.045 * B, Vector3(side * sh_x, H * 0.075, 0), iron, Vector3(1.15, 0.85, 1.15), 0.8, 0.45)
		# 兽眼 / beast eye
		_sph(r["chest"], H * 0.010, Vector3(side * sh_x, H * 0.086, H * 0.040), brass, Vector3.ONE, 0.9, 0.3)
		# 獠牙 ×2 / fangs
		_cap(r["chest"], H * 0.006, H * 0.030, Vector3(side * (sh_x - H * 0.018), H * 0.050, H * 0.040), brass, Vector3(-30, 0, 0))
		_cap(r["chest"], H * 0.006, H * 0.030, Vector3(side * (sh_x + H * 0.018), H * 0.050, H * 0.040), brass, Vector3(-30, 0, 0))
	# —— 胸前十字铁索 / crossed chest straps ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.30, H * 0.012), Vector3(0, H * 0.02, H * 0.058), iron, Vector3(0, 0, 24), 0.8, 0.5)
	_box(r["chest"], Vector3(H * 0.030, H * 0.30, H * 0.012), Vector3(0, H * 0.02, H * 0.058), iron, Vector3(0, 0, -24), 0.8, 0.5)
	# —— 泡钉腰带 ×5 / studded belt ——
	for i in range(5):
		var a := (i - 2) * 0.34
		_sph(r["hips"], H * 0.012, Vector3(sin(a) * H * 0.088 * B, 0, cos(a) * H * 0.088 * B), brass, Vector3.ONE, 0.9, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for sfx in ["l", "r"]:
		_box(r["knee_" + sfx], Vector3(H * 0.055, H * 0.16, H * 0.030), Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 颈甲环 / neck guard ring ——
	_torus(r["chest"], H * 0.034 * B, H * 0.012, Vector3(0, H * 0.105, 0), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 武器：丈八蛇矛 / auto-wield the serpent spear ——
	if armed:
		var w := load("res://assets/wp_serpent_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
