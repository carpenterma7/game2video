extends "res://assets/char_base.gd"
## @id   char_sixearmacaque
## @name 六耳猕猴 / Six-Eared Macaque
## @category character
## @tags 西游,六耳猕猴,假悟空,紧箍,虎皮裙,金箍棒
## @desc 假美猴王六耳猕猴：酷似悟空而毛色更深、怒眉凶眼、双耳加大、头戴金箍、腰束虎皮裙、手擎金箍棒，以假乱真。The fake Monkey King: near-identical to Wukong but with darker fur, angrier brows, enlarged ears, golden headband, tiger-skin skirt, wielding a golden cudgel.
## @usage preload("res://assets/char_sixearmacaque.gd").new()

@export var armed := true  ## 手擎金箍棒 / auto-wield the Golden Cudgel

func _define() -> Dictionary:
	## 中文：体型容貌——精瘦猴形、深金棕皮、怒眉圆眼、暗红袍金甲
	## English: body & face — lean monkey build, darker golden-brown
	##          skin, angry angled brows, dark-red robe gold armor
	return {
		"height": 1.63, "bulk": 0.90, "shoulder_w": 0.96, "head_scale": 1.06,
		"skin": Color(0.62, 0.42, 0.26),
		"robe": Color(0.48, 0.10, 0.08), "robe2": Color(0.28, 0.06, 0.05),
		"armor": Color(0.80, 0.60, 0.22), "metal": 0.85,
		"armor_on": true,
		"hair": Color(0.24, 0.15, 0.09),
		"belt_metal": Color(0.84, 0.64, 0.22),
		"beard": "none", "brow": "angled", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——宽腮球×2、桃心脸盘、凶目金瞳圈×2、
	##      加大双耳（六耳之相）、金色紧箍+前后箍结、
	##      虎皮裙（黄底黑纹×8+腰绳）；手擎金箍棒。
	## English: signature parts — wide cheek spheres ×2, heart
	##          chin, fierce golden iris rings ×2, enlarged ears
	##          (the hidden six ears), golden headband with front
	##          & back knots, tiger-skin skirt (yellow + 8 black
	##          stripes + rope); auto-wields the Golden Cudgel.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var skin: Color = C["skin"]
	var gold := Color(0.84, 0.64, 0.22)
	# —— 宽腮部球 ×2（猴腮）/ wide cheek spheres ×2 ——
	_sph(r["head"], hr * 0.42, Vector3(-hr * 0.55, hr * 0.5, hr * 0.32), skin, Vector3(0.9, 0.82, 0.78))
	_sph(r["head"], hr * 0.42, Vector3(hr * 0.55, hr * 0.5, hr * 0.32), skin, Vector3(0.9, 0.82, 0.78))
	# —— 桃心脸盘（倒桃下巴）/ heart-shaped chin ——
	_sph(r["head"], hr * 0.3, Vector3(0, hr * 0.32, hr * 0.68), Color(0.72, 0.47, 0.30), Vector3(1.0, 0.8, 0.5))
	# —— 凶目金瞳圈 ×2（橙金更凶）/ fierce orange-gold iris rings ×2 ——
	_torus(r["eye_l"], hr * 0.085, hr * 0.022, Vector3(0, 0, hr * 0.09), Color(0.92, 0.55, 0.15), Vector3(90, 0, 0), 0.9, 0.28)
	_torus(r["eye_r"], hr * 0.085, hr * 0.022, Vector3(0, 0, hr * 0.09), Color(0.92, 0.55, 0.15), Vector3(90, 0, 0), 0.9, 0.28)
	# —— 加大双耳（六耳之相）/ enlarged ears (hidden six ears) ——
	for side: float in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.24, Vector3(side * hr * 1.02, hr * 0.95, 0), skin, Vector3(0.55, 1.05, 0.75))
	# —— 金色紧箍 + 前后箍结 / golden headband with knots ——
	_torus(r["head"], hr * 0.98, hr * 0.05, Vector3(0, hr * 1.06, 0), gold, Vector3.ZERO, 0.95, 0.24)
	_sph(r["head"], hr * 0.09, Vector3(0, hr * 1.06, hr * 0.95), gold, Vector3.ONE, 0.95, 0.25)
	_sph(r["head"], hr * 0.07, Vector3(0, hr * 1.06, -hr * 0.95), gold, Vector3.ONE, 0.95, 0.25)
	# —— 虎皮裙：黄底裙 + 黑纹 ×8 + 腰绳 / tiger-skin skirt ——
	var skirt_r := H * 0.088 * B
	_cyl(r["hips"], skirt_r, skirt_r * 1.04, H * 0.17, Vector3(0, -H * 0.10, 0),
		Color(0.74, 0.55, 0.18), Vector3.ZERO, 0.0, 0.9, 14)
	for i in range(8):
		var ang := i * 45.0
		var rad := deg_to_rad(ang)
		_box(r["hips"], Vector3(0.02, H * 0.16, 0.05),
			Vector3(cos(rad) * skirt_r, -H * 0.10, sin(rad) * skirt_r),
			Color(0.12, 0.09, 0.07), Vector3(0, -ang, 0))
	_torus(r["hips"], H * 0.09 * B, H * 0.012, Vector3(0, -H * 0.025, 0),
		Color(0.32, 0.18, 0.09), Vector3.ZERO, 0.0, 0.95)
	# —— 武器：金箍棒 / auto-wield the Golden Cudgel ——
	if armed:
		var w := load("res://assets/wp_jingu_bang.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
