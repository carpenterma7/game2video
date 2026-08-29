extends "res://assets/char_base.gd"
## @id   char_wukong
## @name 孙悟空 / Sun Wukong
## @category character
## @tags 西游,齐天大圣,美猴王,火眼金睛,金箍棒,虎皮裙
## @desc 齐天大圣：金棕猴脸宽腮桃心脸盘、火眼金睛金瞳圈、头戴金色紧箍、虎皮裙束腰、精瘦身形手持金箍棒。The Monkey King: golden-brown monkey face with wide cheeks and heart-shaped chin, fiery golden-ring eyes, the golden headband, tiger-skin skirt, lean frame wielding the Golden Cudgel.
## @usage preload("res://assets/char_wukong.gd").new()

@export var armed := true  ## 自动佩戴金箍棒 / auto-wield the Golden Cudgel

func _define() -> Dictionary:
	## 中文：体型容貌——精瘦猴形、金棕皮肤、红袍金甲、圆眼浓眉
	## English: body & face — lean monkey build, golden-brown skin,
	##          red robe with gold armor, round eyes and thick brows
	return {
		"height": 1.62, "bulk": 0.88, "shoulder_w": 0.96, "head_scale": 1.06,
		"skin": Color(0.72, 0.52, 0.34),
		"robe": Color(0.60, 0.16, 0.10), "robe2": Color(0.36, 0.08, 0.05),
		"armor": Color(0.84, 0.62, 0.22), "metal": 0.85,
		"armor_on": true,
		"hair": Color(0.30, 0.18, 0.10),
		"belt_metal": Color(0.85, 0.66, 0.24),
		"beard": "none", "brow": "thick", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——宽腮球×2、桃心脸盘、火眼金睛金瞳圈×2、
	##      金色紧箍+前后箍结、虎皮裙（黄底黑纹）与腰绳；
	##      剪影为红袍金甲、头戴紧箍的精瘦猴王。
	## English: signature parts — wide cheek spheres, heart chin,
	##          golden iris rings (fiery eyes), the golden headband
	##          with knots, tiger-skin skirt (yellow with black stripes)
	##          and waist rope.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var skin: Color = C["skin"]
	var gold := Color(0.86, 0.66, 0.24)
	# —— 宽腮部球 ×2（猴腮）/ wide cheek spheres ×2 ——
	_sph(r["head"], hr * 0.42, Vector3(-hr * 0.55, hr * 0.5, hr * 0.32), skin, Vector3(0.9, 0.82, 0.78))
	_sph(r["head"], hr * 0.42, Vector3(hr * 0.55, hr * 0.5, hr * 0.32), skin, Vector3(0.9, 0.82, 0.78))
	# —— 桃心脸盘（倒桃下巴）/ heart-shaped chin patch ——
	_sph(r["head"], hr * 0.3, Vector3(0, hr * 0.32, hr * 0.68), Color(0.83, 0.55, 0.38), Vector3(1.0, 0.8, 0.5))
	# —— 火眼金睛：瞳孔金圈 ×2（随眨眼开合）/ fiery eyes: golden iris rings ×2 ——
	_torus(r["eye_l"], hr * 0.085, hr * 0.022, Vector3(0, 0, hr * 0.09), gold, Vector3(90, 0, 0), 0.9, 0.28)
	_torus(r["eye_r"], hr * 0.085, hr * 0.022, Vector3(0, 0, hr * 0.09), gold, Vector3(90, 0, 0), 0.9, 0.28)
	# —— 金色紧箍 + 前后箍结 / golden headband with front & back knots ——
	_torus(r["head"], hr * 0.98, hr * 0.05, Vector3(0, hr * 1.06, 0), gold, Vector3.ZERO, 0.95, 0.24)
	_sph(r["head"], hr * 0.09, Vector3(0, hr * 1.06, hr * 0.95), gold, Vector3.ONE, 0.95, 0.25)
	_sph(r["head"], hr * 0.07, Vector3(0, hr * 1.06, -hr * 0.95), gold, Vector3.ONE, 0.95, 0.25)
	# —— 虎皮裙：黄底裙 + 黑纹 ×8 + 腰绳 / tiger-skin skirt ——
	var skirt_r := H * 0.088 * B
	_cyl(r["hips"], skirt_r, skirt_r * 1.04, H * 0.17, Vector3(0, -H * 0.10, 0),
		Color(0.78, 0.60, 0.20), Vector3.ZERO, 0.0, 0.9, 14)
	for i in range(8):
		var ang := i * 45.0
		var rad := deg_to_rad(ang)
		_box(r["hips"], Vector3(0.02, H * 0.16, 0.05),
			Vector3(cos(rad) * skirt_r, -H * 0.10, sin(rad) * skirt_r),
			Color(0.12, 0.09, 0.07), Vector3(0, -ang, 0))
	_torus(r["hips"], H * 0.09 * B, H * 0.012, Vector3(0, -H * 0.025, 0),
		Color(0.35, 0.20, 0.10), Vector3.ZERO, 0.0, 0.95)
	# —— 武器：金箍棒 / auto-wield the Golden Cudgel ——
	if armed:
		var w := load("res://assets/wp_jingu_bang.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
