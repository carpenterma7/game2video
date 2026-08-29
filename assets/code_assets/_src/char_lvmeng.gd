extends "res://assets/char_base.gd"
## @id   char_lvmeng
## @name 吕蒙 / Lü Meng
## @category character
## @tags 三国,东吴,白衣渡江,士别三日,手不释卷,大环刀
## @desc 士别三日的东吴都督：剽悍短须、吴绿战袍铁甲，腰悬书卷横刀。The reformed scholar-general of Wu: sturdy build, short goatee, green Wu war robe, a scroll at his belt and a ring saber in hand.
## @usage preload("res://assets/char_lvmeng.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the ring saber

func _define() -> Dictionary:
	## 中文：体型容貌——剽悍精壮、短须、吴绿战袍
	## English: body & face — sturdy and fierce, goatee, green Wu robe
	return {
		"height": 1.85, "bulk": 1.12, "shoulder_w": 1.06, "head_scale": 1.0,
		"skin": Color(0.85, 0.66, 0.48),
		"robe": Color(0.18, 0.30, 0.24), "robe2": Color(0.10, 0.18, 0.14),
		"armor": Color(0.42, 0.44, 0.42), "metal": 0.7,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.74, 0.58, 0.22),
		"beard": "goatee", "brow": "thick", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——束胸革带、护心镜、腰悬书卷（手不释卷）、
	##      护腕×2、下摆甲片×3、盔下抹额；剪影为束甲佩卷的吴将。
	## English: signature parts — leather chest band, heart mirror, a
	##          scroll at the waist (always studying), bracers x2, skirt
	##          plates x3, forehead band under the helm; silhouette: a
	##          general who reads between battles.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var iron: Color = C["armor"]
	var gold := Color(0.74, 0.58, 0.22)
	var leather := Color(0.32, 0.21, 0.12)
	var bamboo := Color(0.74, 0.64, 0.42)
	# —— 束胸革带 / leather chest band ——
	_cyl(r["chest"], H * 0.076, H * 0.078, H * 0.05, Vector3(0, H * 0.018, 0), leather, Vector3.ZERO, 0.0, 0.9, 14)
	# —— 护心镜 / heart mirror ——
	_cyl(r["chest"], H * 0.028, H * 0.028, H * 0.012, Vector3(0, H * 0.052, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.25, 12)
	# —— 腰悬书卷（卷身+绑绳×2）/ scroll at the waist ——
	var scroll := _pivot(r["hips"], Vector3(H * 0.070, -H * 0.030, H * 0.055))
	scroll.rotation_degrees = Vector3(0, 0, -75)
	_cap(scroll, H * 0.011, H * 0.085, Vector3.ZERO, bamboo, Vector3.ZERO, 0.0, 0.85, 8)
	_torus(scroll, H * 0.013, H * 0.004, Vector3(0, H * 0.018, 0), Color(0.45, 0.30, 0.16), Vector3(0, 0, 90))
	_torus(scroll, H * 0.013, H * 0.004, Vector3(0, -H * 0.018, 0), Color(0.45, 0.30, 0.16), Vector3(0, 0, 90))
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 下摆甲片 ×3 / skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.055
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012), Vector3(px, -H * 0.16, H * 0.090 - dz), iron, Vector3.ZERO, 0.6, 0.45)
	# —— 盔下抹额 / forehead band under the helm ——
	_box(r["head"], Vector3(hr * 1.5, hr * 0.10, hr * 0.20), Vector3(0, hr * 1.06, hr * 0.55), leather)
	# —— 武器：大环刀 / auto-wield the ring saber ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
