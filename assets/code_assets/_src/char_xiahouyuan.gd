extends "res://assets/char_base.gd"
## @id   char_xiahouyuan
## @name 夏侯渊 / Xiahou Yuan
## @category character
## @tags 三国,曹魏,疾行将军,神速,铁胎弓,箭囊,轻甲短打
## @desc 曹魏疾行将军：三日五百六日一千，轻甲短打、背挎箭囊，挽铁胎弓。The Swift General of Wei: light armor and short garb, quiver of arrows on his back, iron bow in hand — five hundred li in three days, a thousand in six.
## @usage preload("res://assets/char_xiahouyuan.gd").new()

@export var armed := true  ## 自动佩戴铁胎弓 / auto-wield the iron bow

func _define() -> Dictionary:
	## 中文：体型容貌——精瘦黝黑、络腮短须、轻甲短打
	## English: body & face — lean and tanned, full short beard, light armor
	return {
		"height": 1.87, "bulk": 1.02, "shoulder_w": 1.04, "head_scale": 1.0,
		"skin": Color(0.85, 0.66, 0.48),
		"robe": Color(0.34, 0.29, 0.20), "robe2": Color(0.20, 0.17, 0.12),
		"armor": Color(0.50, 0.48, 0.44), "metal": 0.6,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.68, 0.54, 0.22),
		"beard": "short", "brow": "thick", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——络腮腮胡×2、背后箭囊+带羽箭×4、束腰宽带、
	##      束臂绳×2、束腿×2、短打下摆（裙收短）；
	##      剪影为背箭囊、轻装疾行的神速将军。
	## English: signature parts — full sideburns x2, back quiver with
	##          fletched arrows x4, wide waist sash, arm bindings x2,
	##          leg wraps x2, shortened robe skirt; silhouette: the
	##          light-armed general always on the march.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var hair_c: Color = C["hair"]
	var leather := Color(0.34, 0.22, 0.12)
	var iron: Color = C["armor"]
	# —— 短打：裙摆收短 / shorten the robe skirt ——
	r["skirt"].scale.y = 0.72
	# —— 络腮腮胡 ×2 / full sideburns ——
	_sph(r["head"], hr * 0.30, Vector3(-hr * 0.72, hr * 0.50, hr * 0.28), hair_c, Vector3(0.6, 1.1, 0.7))
	_sph(r["head"], hr * 0.30, Vector3(hr * 0.72, hr * 0.50, hr * 0.28), hair_c, Vector3(0.6, 1.1, 0.7))
	# —— 背后箭囊 + 箭 ×4 / back quiver with arrows ——
	var quiver := _pivot(r["chest"], Vector3(-H * 0.075, H * 0.040, -H * 0.070))
	quiver.rotation_degrees = Vector3(14, 0, -10)
	r["quiver"] = quiver
	_cyl(quiver, H * 0.020, H * 0.024, H * 0.170, Vector3(0, -H * 0.03, 0), leather, Vector3.ZERO, 0.0, 0.85, 10)
	_cyl(quiver, H * 0.021, H * 0.020, H * 0.012, Vector3(0, H * 0.058, 0), iron, Vector3.ZERO, 0.6, 0.4, 10)
	for i in range(4):
		var ax: float = -0.03 + i * 0.02
		_cyl(quiver, H * 0.003, H * 0.003, H * 0.13, Vector3(ax * H, H * 0.13, 0), Color(0.42, 0.28, 0.15), Vector3(-4, 0, ax * 40.0), 0.0, 0.85, 6)
		_box(quiver, Vector3(H * 0.016, H * 0.020, H * 0.004), Vector3(ax * H * 1.6, H * 0.195, 0), Color(0.70, 0.20, 0.14), Vector3(-4, 0, ax * 40.0))
	# —— 束腰宽带 / wide waist sash ——
	_cyl(r["hips"], H * 0.088, H * 0.092, H * 0.05, Vector3(0, -H * 0.020, 0), leather, Vector3.ZERO, 0.0, 0.9, 14)
	# —— 束臂绳 ×2 / arm bindings ——
	_torus(r["arm_l"], H * 0.028, H * 0.008, Vector3(0, -H * 0.050, 0), leather)
	_torus(r["arm_r"], H * 0.028, H * 0.008, Vector3(0, -H * 0.050, 0), leather)
	# —— 束腿 ×2 / leg wraps ——
	_cyl(r["knee_l"], H * 0.030, H * 0.028, H * 0.10, Vector3(0, -H * 0.03, 0), leather, Vector3.ZERO, 0.0, 0.9, 10)
	_cyl(r["knee_r"], H * 0.030, H * 0.028, H * 0.10, Vector3(0, -H * 0.03, 0), leather, Vector3.ZERO, 0.0, 0.9, 10)
	# —— 武器：铁胎弓 / auto-wield the iron bow ——
	if armed:
		var w := load("res://assets/wp_bow_arrow.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
