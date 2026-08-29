extends "res://assets/char_base.gd"
## @id   char_xiahoudun
## @name 夏侯惇 / Xiahou Dun
## @category character
## @tags 三国,曹魏,独眼,拔矢啖睛,眼罩,刀疤,大环刀
## @desc 曹魏独眼猛将：左眼蒙黑罩、颊带刀疤，铁甲战袍横刀，拔矢啖睛之烈。The one-eyed tiger of Wei: black patch over the lost left eye, blade scar across the cheek, iron armor and a great ring saber — the man who swallowed his own eyeball.
## @usage preload("res://assets/char_xiahoudun.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the ring saber

func _define() -> Dictionary:
	## 中文：体型容貌——精悍猛将、短须、凤目独眼蒙罩
	## English: body & face — burly general, short beard, patched left eye
	return {
		"height": 1.90, "bulk": 1.12, "shoulder_w": 1.08, "head_scale": 1.0,
		"skin": Color(0.88, 0.70, 0.55),
		"robe": Color(0.30, 0.25, 0.19), "robe2": Color(0.16, 0.13, 0.10),
		"armor": Color(0.46, 0.45, 0.49), "metal": 0.72,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.76, 0.60, 0.22),
		"beard": "short", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——左眼黑色眼罩与系带（额前斜带+脑后段）、
	##      颊上刀疤×2、护心镜、腰间绦带流苏、护腕×2、下摆甲片×3；
	##      剪影为蒙眼铁甲的凶悍独目将。
	## English: signature parts — black eye patch with straps (front
	##          diagonal + rear), cheek scars x2, heart mirror, waist
	##          ribbon with tassel, bracers x2, skirt plates x3;
	##          silhouette: the one-eyed general in dark iron.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var iron: Color = C["armor"]
	var gold := Color(0.76, 0.60, 0.22)
	var patch := Color(0.05, 0.05, 0.06)
	# —— 左眼黑色眼罩 / black eye patch over the left eye ——
	_box(r["head"], Vector3(hr * 0.44, hr * 0.36, hr * 0.08), Vector3(-hr * 0.38, hr * 0.92, hr * 0.82), patch)
	# —— 眼罩系带：额前斜带 + 脑后段 / patch straps ——
	_box(r["head"], Vector3(hr * 1.9, hr * 0.09, hr * 0.05), Vector3(hr * 0.10, hr * 1.08, hr * 0.58), patch, Vector3(0, 0, -16))
	_box(r["head"], Vector3(hr * 1.9, hr * 0.09, hr * 0.05), Vector3(-hr * 0.08, hr * 0.98, -hr * 0.62), patch, Vector3(0, 0, 12))
	# —— 颊上刀疤 ×2 / blade scars across the left cheek ——
	_box(r["head"], Vector3(hr * 0.055, hr * 0.52, hr * 0.02), Vector3(-hr * 0.52, hr * 0.62, hr * 0.76), Color(0.90, 0.80, 0.72), Vector3(0, 0, 24))
	_box(r["head"], Vector3(hr * 0.04, hr * 0.36, hr * 0.02), Vector3(-hr * 0.66, hr * 0.72, hr * 0.66), Color(0.90, 0.80, 0.72), Vector3(0, 0, 38))
	# —— 护心镜 / heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.012, Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.25, 12)
	# —— 腰间绦带流苏 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.11, H * 0.008), Vector3(-H * 0.05, -H * 0.015, H * 0.076), gold, Vector3(0, 0, -12))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(-H * 0.062, -H * 0.08, H * 0.074), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 下摆甲片 ×3 / skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.055
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012), Vector3(px, -H * 0.16, H * 0.092 - dz), iron, Vector3.ZERO, 0.6, 0.45)
	# —— 武器：大环刀 / auto-wield the ring saber ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
