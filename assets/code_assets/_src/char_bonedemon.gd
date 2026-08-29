extends "res://assets/char_base.gd"
## @id   char_bonedemon
## @name 白骨精 / White Bone Demon
## @category character
## @tags 西游,白骨精,白骨夫人,尸魔,骨饰,妖骨刀
## @desc 尸魔白骨夫人：惨白肤色、白发披散、细目阴森、头插白骨簪、颈挂白骨珠链、腕缠骨环、手提妖骨刀。The White Bone Demon: corpse-pale skin, flowing white hair, sinister narrow eyes, skull hairpin, bone-bead necklace, bone bangles, wielding the demon bone-blade.
## @usage preload("res://assets/char_bonedemon.gd").new()

@export var armed := true  ## 手持妖骨刀 / auto-wield the demon blade

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、惨白肤色、白发细目、灰白长裙
	## English: body & face — female figure, corpse-pale skin,
	##          white hair, narrow eyes, ash-white long dress
	return {
		"height": 1.66, "bulk": 0.80, "shoulder_w": 0.86, "head_scale": 0.98,
		"skin": Color(0.90, 0.88, 0.85),
		"robe": Color(0.62, 0.60, 0.64), "robe2": Color(0.38, 0.36, 0.41),
		"armor_on": false,
		"hair": Color(0.88, 0.87, 0.85),
		"belt_metal": Color(0.55, 0.52, 0.50),
		"beard": "none", "brow": "thin", "eye": "narrow",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——白发披散（后发×2+侧发×2+前络×2）、
	##      头骨发簪（骨簪杆+骷髅头+眼窝×2+颌骨）、锁骨白骨珠链
	##      （珠×9+骨爪坠）、腕骨环×2、裙摆破絮×6、眼下阴影×2。
	## English: signature parts — flowing white hair (back ×2 +
	##          sides ×2 + front strands ×2), skull hairpin (pin +
	##          skull + eye sockets ×2 + jaw), collarbone bone-bead
	##          necklace (9 beads + claw pendant), bone bangles ×2,
	##          ragged hem strips ×6, dark under-eye shades ×2.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var white: Color = C["hair"]
	var bone := Color(0.93, 0.91, 0.88)
	# ===== 白发披散 / flowing white hair =====
	for side: float in [-1.0, 1.0]:
		_cap(r["head"], hr * 0.22, hr * 2.6, Vector3(side * hr * 0.42, hr * 0.90, -hr * 0.55), white, Vector3(14, 0, side * -6.0), 0.0, 0.95, 6)
		_cap(r["head"], hr * 0.16, hr * 1.7, Vector3(side * hr * 0.88, hr * 0.75, -hr * 0.15), white, Vector3(6, 0, side * -14.0), 0.0, 0.95, 6)
		_cap(r["head"], hr * 0.10, hr * 1.5, Vector3(side * hr * 0.60, hr * 1.00, hr * 0.50), white, Vector3(-4, 0, side * -12.0), 0.0, 0.95, 6)
	# ===== 头骨发簪 / skull hairpin =====
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.3, Vector3(hr * 0.30, hr * 1.32, hr * 0.30), Color(0.28, 0.24, 0.22), Vector3(0, 0, 78), 0.0, 0.8, 6)
	_sph(r["head"], hr * 0.11, Vector3(hr * 0.62, hr * 1.38, hr * 0.28), bone)
	_sph(r["head"], hr * 0.028, Vector3(hr * 0.55, hr * 1.42, hr * 0.36), Color(0.10, 0.08, 0.08))
	_sph(r["head"], hr * 0.028, Vector3(hr * 0.69, hr * 1.42, hr * 0.36), Color(0.10, 0.08, 0.08))
	_box(r["head"], Vector3(hr * 0.10, hr * 0.06, hr * 0.06), Vector3(hr * 0.62, hr * 1.30, hr * 0.30), bone)
	# ===== 锁骨白骨珠链 + 骨爪坠 / bone-bead necklace + claw pendant =====
	for i in range(9):
		var u := PI * i / 8.0
		_sph(r["chest"], H * 0.011,
			Vector3(cos(u) * H * 0.056, H * 0.050 - sin(u) * H * 0.040, H * 0.052 + (1.0 - cos(u)) * H * 0.014),
			bone, Vector3.ONE, 0.0, 0.55)
	_cap(r["chest"], H * 0.007, H * 0.05, Vector3(0, -H * 0.008, H * 0.062), bone, Vector3(0, 0, 88), 0.0, 0.6, 4)
	# ===== 腕骨环 ×2 / bone bangles ×2 =====
	_torus(r["hand_l"], H * 0.020, H * 0.004, Vector3(0, -H * 0.004, 0), bone, Vector3.ZERO, 0.0, 0.5)
	_torus(r["hand_r"], H * 0.020, H * 0.004, Vector3(0, -H * 0.004, 0), bone, Vector3.ZERO, 0.0, 0.5)
	# ===== 眼下阴影 ×2 / dark under-eye shades ×2 =====
	for side: float in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.12, Vector3(side * hr * 0.38, hr * 0.62, hr * 0.80), Color(0.35, 0.30, 0.33), Vector3(1.0, 0.5, 0.4))
	# ===== 曳地长裙 + 破絮裙摆 / floor dress + ragged hem =====
	r["skirt"].scale.y = 1.8
	for i in range(6):
		var a: float = i * TAU / 6.0
		_box(r["hips"], Vector3(0.030, H * 0.10, 0.012),
			Vector3(sin(a) * H * 0.058, -H * 0.40, cos(a) * H * 0.058),
			Color(0.30, 0.28, 0.33), Vector3(6, rad_to_deg(a), 0))
	# ===== 手持妖骨刀 / auto-wield the demon blade =====
	if armed:
		var w := load("res://assets/wp_demon_blade.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
