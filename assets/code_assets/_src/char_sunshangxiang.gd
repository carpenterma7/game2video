extends "res://assets/char_base.gd"
## @id   char_sunshangxiang
## @name 孙尚香 / Sun Shangxiang
## @category character
## @tags 三国,东吴,弓腰姬,女将,戎装,双剑,束发
## @desc 东吴弓腰姬：不让须眉的女将，绯红轻铠束发戎装，双剑出鞘如飞。The "Archer Maiden" of Wu: a heroine second to none, crimson light armor and topknot, twin blades flashing.
## @usage preload("res://assets/char_sunshangxiang.gd").new()

@export var armed := true  ## 自动佩戴双股剑 / auto-wield the twin swords

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、轻甲戎装、束发金环
	## English: body & face — female figure, light armor, gold hair ring
	return {
		"height": 1.64, "bulk": 0.80, "shoulder_w": 0.96, "head_scale": 0.96,
		"skin": Color(0.94, 0.82, 0.70),
		"robe": Color(0.55, 0.15, 0.20), "robe2": Color(0.30, 0.08, 0.12),
		"armor": Color(0.66, 0.60, 0.56), "metal": 0.55,
		"hair": Color(0.06, 0.05, 0.05),
		"belt_metal": Color(0.82, 0.66, 0.28),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——束发金环与高马尾、轻铠胸缘+护心铜镜、
	##      护腕×2、束腰绦带流苏、裙甲短摆甲片×3、护腿缚×2；
	##      剪影为绯甲束发、双手剑光的女将。
	## English: signature parts — gold hair ring with high ponytail,
	##          armor trim with bronze mirror, bracers x2, waist ribbon
	##          with tassel, short battle-skirt plates x3, leg bindings
	##          x2; silhouette: the crimson-armored sword maiden.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.82, 0.66, 0.28)
	var bronze := Color(0.70, 0.54, 0.22)
	var armor_c: Color = C["armor"]
	# —— 裙摆微放 / slightly flare the battle skirt ——
	r["skirt"].scale.y = 1.15
	# —— 束发金环 + 高马尾 / gold hair ring and high ponytail ——
	_cyl(r["head"], hr * 0.99, hr * 1.02, hr * 0.10, Vector3(0, hr * 1.12, 0), gold, Vector3.ZERO, 0.85, 0.3, 12)
	_cap(r["head"], hr * 0.13, hr * 0.55, Vector3(0, hr * 1.30, -hr * 0.45), C["hair"], Vector3(38, 0, 0), 0.0, 0.9, 6)
	# —— 轻铠胸缘 + 护心铜镜 / armor trim and bronze mirror ——
	_box(r["chest"], Vector3(H * 0.135, H * 0.012, H * 0.010), Vector3(0, H * 0.098, H * 0.048), gold, Vector3.ZERO, 0.7, 0.4)
	_cyl(r["chest"], H * 0.024, H * 0.024, H * 0.010, Vector3(0, H * 0.045, H * 0.076), bronze, Vector3(90, 0, 0), 0.85, 0.3, 12)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.022, H * 0.04, Vector3(0, -H * 0.130, 0), armor_c, Vector3.ZERO, 0.6, 0.4)
	_cyl(r["elbow_r"], H * 0.024, H * 0.022, H * 0.04, Vector3(0, -H * 0.130, 0), armor_c, Vector3.ZERO, 0.6, 0.4)
	# —— 束腰绦带流苏 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.013, H * 0.10, H * 0.008), Vector3(-H * 0.045, -H * 0.010, H * 0.074), gold, Vector3(0, 0, -14))
	_cap(r["hips"], H * 0.005, H * 0.05, Vector3(-H * 0.056, -H * 0.07, H * 0.072), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 裙甲短摆甲片 ×3 / short battle-skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.052
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.046, H * 0.085, H * 0.012), Vector3(px, -H * 0.14, H * 0.088 - dz), armor_c, Vector3.ZERO, 0.55, 0.45)
	# —— 护腿缚 ×2 / leg bindings ——
	_cyl(r["knee_l"], H * 0.028, H * 0.026, H * 0.09, Vector3(0, -H * 0.02, 0), Color(0.55, 0.14, 0.10), Vector3.ZERO, 0.0, 0.9, 10)
	_cyl(r["knee_r"], H * 0.028, H * 0.026, H * 0.09, Vector3(0, -H * 0.02, 0), Color(0.55, 0.14, 0.10), Vector3.ZERO, 0.0, 0.9, 10)
	# —— 武器：双股剑左右手各一 / twin swords, one per hand ——
	if armed:
		var w := load("res://assets/wp_dual_swords.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
			var wp2: Node3D = w.new()
			weapon_anchor_l.add_child(wp2)
