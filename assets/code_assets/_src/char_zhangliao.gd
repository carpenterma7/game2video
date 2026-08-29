extends "res://assets/char_base.gd"
## @id   char_zhangliao
## @name 张辽 / Zhang Liao
## @category character
## @tags 三国,曹魏,五子良将,威震逍遥津,铁甲,大环刀
## @desc 威震逍遥津的曹魏名将：面黄精悍、铁甲缨盔，止小儿夜啼的横刀大将。The Wei general whose name hushed crying children at Xiaoyao Ford: sallow sharp face, iron armor and plumed helm, a great ring saber in hand.
## @usage preload("res://assets/char_zhangliao.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the ring saber

func _define() -> Dictionary:
	## 中文：体型容貌——面黄精悍、短须剑眉、铁甲战袍
	## English: body & face — sallow sharp face, short beard, iron armor
	return {
		"height": 1.88, "bulk": 1.08, "shoulder_w": 1.06, "head_scale": 1.0,
		"skin": Color(0.82, 0.68, 0.44),
		"robe": Color(0.24, 0.20, 0.15), "robe2": Color(0.13, 0.11, 0.08),
		"armor": Color(0.44, 0.44, 0.48), "metal": 0.75,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.76, 0.60, 0.22),
		"beard": "short", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——乌金护心镜、盔侧耳护×2、腰间绦带流苏、
	##      铁护腕×2、下摆甲片×3、斜襟×2；
	##      剪影为黑甲缨盔、精悍锐利的骁将。
	## English: signature parts — dark gold heart mirror, helm cheek
	##          guards x2, waist ribbon with tassel, iron bracers x2,
	##          skirt plates x3, crossed lapels x2; silhouette: the
	##          sharp general in black iron and plumed helm.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.76, 0.60, 0.22)
	var iron: Color = C["armor"]
	var robe_col: Color = C["robe"]
	# —— 乌金护心镜 / dark gold heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.012, Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.25, 12)
	# —— 盔侧耳护 ×2 / helm cheek guards ——
	_box(r["head"], Vector3(hr * 0.10, hr * 0.30, hr * 0.16), Vector3(-hr * 0.78, hr * 0.62, hr * 0.42), iron, Vector3(0, 0, 8), 0.7, 0.4)
	_box(r["head"], Vector3(hr * 0.10, hr * 0.30, hr * 0.16), Vector3(hr * 0.78, hr * 0.62, hr * 0.42), iron, Vector3(0, 0, -8), 0.7, 0.4)
	# —— 腰间绦带 + 流苏 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.11, H * 0.008), Vector3(-H * 0.048, -H * 0.015, H * 0.076), gold, Vector3(0, 0, -14))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(-H * 0.060, -H * 0.08, H * 0.074), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 铁护腕 ×2 / iron bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 下摆甲片 ×3 / skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.055
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012), Vector3(px, -H * 0.16, H * 0.092 - dz), iron, Vector3.ZERO, 0.6, 0.45)
	# —— 斜襟 ×2 / crossed lapels ——
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(-H * 0.040, H * 0.005, H * 0.052), robe_col, Vector3(0, 0, 24))
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(H * 0.040, H * 0.005, H * 0.052), robe_col, Vector3(0, 0, -24))
	# —— 上臂甲环 ×2（B 用于半径）/ upper-arm iron rings ——
	_torus(r["arm_l"], H * 0.030 * B, H * 0.007, Vector3(0, -H * 0.040, 0), iron, Vector3.ZERO, 0.7, 0.4)
	_torus(r["arm_r"], H * 0.030 * B, H * 0.007, Vector3(0, -H * 0.040, 0), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 武器：大环刀 / auto-wield the ring saber ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
