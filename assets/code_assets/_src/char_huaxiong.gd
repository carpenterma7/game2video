extends "res://assets/char_base.gd"
## @id   char_huaxiong
## @name 华雄 / Hua Xiong
## @category character
## @tags 三国,董卓,西凉,猛将,虬髯,铁甲,大环刀
## @desc 西凉猛将：虬髯如戟的关前悍将，毛领铁甲深褐战袍，手持大环刀连斩联军数将。The fierce Xiliang general: bristly beard, fur-collared iron armor and dark-brown battle robe, wielding the great ring dao before the pass.
## @usage preload("res://assets/char_huaxiong.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the great ring dao

func _define() -> Dictionary:
	## 中文：体型容貌——魁伟虬髯、环眼浓眉、深褐袍黑铁甲
	## English: body & face — hulking with bristly beard, round glaring eyes, thick brows, dark-brown robe and black iron armor
	return {
		"height": 1.94, "bulk": 1.22, "shoulder_w": 1.12, "head_scale": 1.04,
		"skin": Color(0.78, 0.58, 0.44),
		"robe": Color(0.20, 0.14, 0.10), "robe2": Color(0.12, 0.08, 0.06),
		"armor": Color(0.20, 0.19, 0.22), "metal": 0.80,
		"hair": Color(0.03, 0.02, 0.02),
		"belt_metal": Color(0.55, 0.42, 0.22),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——毛领护颈（毛环+绒簇×8）、胸甲泡钉×5、
	##      斜肩扣带、护腕×2、腿甲×2 与腰间粗绦结；
	##      剪影为毛领铁甲的虬髯巨汉。
	## English: signature parts — fur neck collar (ring + 8 tufts),
	##          chest rivets x5, diagonal shoulder strap, bracers x2,
	##          greaves x2 and a thick waist knot; silhouette: a
	##          fur-collared bristly-bearded giant.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var iron: Color = C["armor"]
	var brass: Color = C["belt_metal"]
	var fur := Color(0.30, 0.20, 0.12)
	# —— 毛领护颈（毛环 + 绒簇 ×8）/ fur neck collar ——
	_torus(r["chest"], H * 0.045 * B, H * 0.020, Vector3(0, H * 0.10, 0), fur, Vector3(80, 0, 0), 0.0, 0.95)
	for i: int in range(8):
		var a := i * 0.785
		_sph(r["chest"], H * 0.018,
			Vector3(sin(a) * H * 0.052, H * 0.10, cos(a) * H * 0.050 - H * 0.012), fur, Vector3(0.8, 1.1, 0.8))
	# —— 胸甲泡钉 ×5 / chest rivets x5 ——
	for i: int in range(5):
		var px := (i - 2) * H * 0.036
		_sph(r["chest"], H * 0.009, Vector3(px, H * 0.08, H * 0.062), brass, Vector3.ONE, 0.9, 0.3)
	# —— 斜肩扣带 / diagonal shoulder strap ——
	_box(r["chest"], Vector3(H * 0.028, H * 0.30, H * 0.012),
		Vector3(H * 0.02, H * 0.02, H * 0.056), iron, Vector3(0, 0, -28), 0.7, 0.5)
	_sph(r["chest"], H * 0.012, Vector3(-H * 0.045, H * 0.115, H * 0.045), brass, Vector3.ONE, 0.85, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for s: String in ["l", "r"]:
		_box(r["knee_" + s], Vector3(H * 0.055, H * 0.16, H * 0.030),
			Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 腰间粗绦结 / thick waist knot ——
	_box(r["hips"], Vector3(H * 0.020, H * 0.040, H * 0.012), Vector3(0, 0, H * 0.072), brass, Vector3(0, 0, 0), 0.6, 0.5)
	# —— 武器：大环刀 / auto-wield the great ring dao ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
