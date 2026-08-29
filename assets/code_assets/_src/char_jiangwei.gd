extends "res://assets/char_base.gd"
## @id   char_jiangwei
## @name 姜维 / Jiang Wei
## @category character
## @tags 三国,蜀汉,大将军,幼麟,束发金冠,马槊,麒麟儿
## @desc 蜀汉大将军：年轻俊朗的麒麟儿，束发金冠靛蓝战袍银甲，手持马槊。The young commander of Shu: handsome prodigy with a gold-bound topknot crown, indigo robe and silver armor, wielding the horse lance.
## @usage preload("res://assets/char_jiangwei.gd").new()

@export var armed := true  ## 自动佩戴马槊 / auto-wield the horse lance

func _define() -> Dictionary:
	## 中文：体型容貌——年轻俊朗、束发金冠、靛蓝袍银甲、无须朗目
	## English: body & face — young and handsome, gold topknot crown, indigo robe, silver armor, clean-shaven
	return {
		"height": 1.84, "bulk": 0.98, "shoulder_w": 1.02, "head_scale": 0.98,
		"skin": Color(0.91, 0.77, 0.62),
		"robe": Color(0.16, 0.24, 0.38), "robe2": Color(0.10, 0.15, 0.26),
		"armor": Color(0.70, 0.73, 0.78), "metal": 0.80,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.82, 0.66, 0.26),
		"beard": "none", "brow": "angled", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——束发金环冠（金环+冠顶+朱缨+正面宝珠）、
	##      胸甲银纹线×3、腰间绦带垂穗、银护腕×2 与裙摆甲片×3；
	##      剪影为金冠蓝袍的少年将军。
	## English: signature parts — gold topknot crown (ring + cap +
	##          crimson plume + front gem), chest silver lines x3,
	##          waist ribbon with tassel, silver bracers x2 and skirt
	##          plates x3; silhouette: gold-crowned young general
	##          in indigo.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var silver: Color = C["armor"]
	var gold: Color = C["belt_metal"]
	var crimson := Color(0.70, 0.14, 0.12)
	# —— 束发金环冠 / gold topknot ring crown ——
	_torus(r["head"], hr * 0.26, hr * 0.05, Vector3(0, hr * 1.18, -hr * 0.18), gold, Vector3(90, 0, 0), 0.9, 0.3)
	_sph(r["head"], hr * 0.16, Vector3(0, hr * 1.42, -hr * 0.20), gold, Vector3.ONE, 0.9, 0.3)
	# 正面宝珠 / front gem on the crown
	_sph(r["head"], hr * 0.06, Vector3(0, hr * 1.28, hr * 0.36), Color(0.70, 0.20, 0.30), Vector3.ONE, 0.2, 0.3)
	# —— 朱缨 / crimson plume over the crown ——
	_cap(r["head"], hr * 0.05, hr * 0.30, Vector3(0, hr * 1.60, -hr * 0.20), crimson, Vector3(8, 0, 0), 0.0, 0.95, 5)
	# —— 胸甲银纹线 ×3 / chest silver trim lines ——
	for i: int in range(3):
		var yy := H * (0.088 - i * 0.036)
		_box(r["chest"], Vector3(H * 0.09, H * 0.008, H * 0.006),
			Vector3(0, yy, H * 0.080), silver, Vector3(0, 0, 2 - i * 3), 0.9, 0.3)
	# —— 腰间绦带 + 垂穗 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.12, H * 0.008),
		Vector3(-H * 0.046, -H * 0.02, H * 0.076), gold, Vector3(0, 0, -14))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(-H * 0.056, -H * 0.08, H * 0.072), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 银护腕 ×2 / silver bracers ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.25)
	_cyl(r["elbow_r"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.25)
	# —— 裙摆甲片 ×3 / skirt plates ——
	for i: int in range(3):
		var px := (i - 1) * H * 0.055
		var pz: float = H * 0.092 - abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012),
			Vector3(px, -H * 0.16, pz), silver, Vector3.ZERO, 0.7, 0.4)
	# —— 武器：马槊 / auto-wield the horse lance ——
	if armed:
		var w := load("res://assets/wp_horse_lance.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
