extends "res://assets/char_base.gd"
## @id   char_simayi
## @name 司马懿 / Sima Yi
## @category character
## @tags 三国,曹魏,权谋家,鹰视狼顾,冢虎,深紫袍,长剑
## @desc 曹魏权谋冢虎：鹰视狼顾、细目高颧、深紫黑袍广袖大氅，执长剑藏锋于鞘。The scheming "Tiger of Covetous Glances": narrow hawk eyes, high cheekbones, deep purple-black robe with wide sleeves and cloak, a straight sword in hand.
## @usage preload("res://assets/char_simayi.gd").new()

@export var armed := true  ## 自动佩戴长剑 / auto-wield the straight sword

func _define() -> Dictionary:
	## 中文：体型容貌——细目鹰视、高颧、深紫黑袍大氅
	## English: body & face — narrow hawk eyes, high cheekbones, purple robe
	return {
		"height": 1.82, "bulk": 0.96, "shoulder_w": 1.0, "head_scale": 1.0,
		"skin": Color(0.85, 0.70, 0.55),
		"robe": Color(0.17, 0.10, 0.27), "robe2": Color(0.09, 0.05, 0.16),
		"armor_on": false,
		"hair": Color(0.07, 0.06, 0.05),
		"belt_metal": Color(0.70, 0.66, 0.50),
		"beard": "goatee", "brow": "angled", "eye": "narrow",
		"headwear": "crown", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——高颧衬片×2、深紫立领、大氅玉扣与中缝缘边、
	##      斜襟×2、腰间玉钩绦带流苏、广袖×2、冠梁玉簪；
	##      剪影为深紫大氅、细目锐光的鹰视权臣。
	## English: signature parts — high cheekbone plates x2, standing
	##          collar, cloak jade clasps and center trim, crossed lapels
	##          x2, jade hook waist ribbon with tassel, wide sleeves x2,
	##          crown beam with jade pin; silhouette: the purple-cloaked
	##          schemer with piercing narrow eyes.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var purple: Color = C["robe"]
	var dark: Color = C["robe2"]
	var jade := Color(0.58, 0.64, 0.52)
	# —— 高颧衬片 ×2 / high cheekbone plates ——
	_box(r["head"], Vector3(hr * 0.36, hr * 0.15, hr * 0.05), Vector3(-hr * 0.58, hr * 0.55, hr * 0.70), C["skin"] * 0.93, Vector3(0, 0, 14))
	_box(r["head"], Vector3(hr * 0.36, hr * 0.15, hr * 0.05), Vector3(hr * 0.58, hr * 0.55, hr * 0.70), C["skin"] * 0.93, Vector3(0, 0, -14))
	# —— 深紫立领 / standing collar ——
	_cyl(r["chest"], H * 0.048, H * 0.054, H * 0.05, Vector3(0, H * 0.108, 0), dark)
	# —— 大氅玉扣 ×2 与中缝缘边 / cloak jade clasps and center trim ——
	_sph(r["chest"], H * 0.012, Vector3(-H * 0.062, H * 0.075, -H * 0.035), jade, Vector3.ONE, 0.2, 0.4)
	_sph(r["chest"], H * 0.012, Vector3(H * 0.062, H * 0.075, -H * 0.035), jade, Vector3.ONE, 0.2, 0.4)
	_box(r["chest"], Vector3(H * 0.016, H * 0.30, H * 0.005), Vector3(0, -H * 0.10, -H * 0.062), jade, Vector3.ZERO, 0.4, 0.5)
	# —— 斜襟 ×2 / crossed lapels ——
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(-H * 0.040, H * 0.005, H * 0.052), purple, Vector3(0, 0, 24))
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(H * 0.040, H * 0.005, H * 0.052), purple, Vector3(0, 0, -24))
	# —— 腰间玉钩与绦带流苏 / jade hook and ribbon tassel ——
	_sph(r["hips"], H * 0.015, Vector3(0, 0, H * 0.090), jade, Vector3.ONE, 0.2, 0.35)
	_cap(r["hips"], H * 0.007, H * 0.08, Vector3(-H * 0.014, -H * 0.05, H * 0.086), jade, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 广袖 ×2 / wide sleeves ——
	_cyl(r["elbow_l"], H * 0.033, H * 0.040, H * 0.11, Vector3(0, -H * 0.105, 0), dark)
	_cyl(r["elbow_r"], H * 0.033, H * 0.040, H * 0.11, Vector3(0, -H * 0.105, 0), dark)
	# —— 冠梁玉簪 / crown beam with jade pin ——
	_cyl(r["head"], hr * 0.016, hr * 0.016, hr * 1.3, Vector3(0, hr * 1.42, -hr * 0.10), jade, Vector3(0, 0, 90), 0.1, 0.4, 6)
	# —— 武器：长剑 / auto-wield the straight sword ——
	if armed:
		var w := load("res://assets/wp_straight_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
