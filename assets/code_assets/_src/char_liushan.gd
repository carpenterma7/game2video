extends "res://assets/char_base.gd"
## @id   char_liushan
## @name 刘禅 / Liu Shan
## @category character
## @tags 三国,蜀汉,后主,昏弱君主,冕旒,玉笏
## @desc 蜀汉后主：微胖而面色白腻无神的昏弱君主，玄绛王袍冕旒，手持玉笏。The weak last ruler of Shu: chubby with a pale listless face, dark-crimson royal robe with bead curtain crown, holding the jade tablet.
## @usage preload("res://assets/char_liushan.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——微胖、面色白腻、细目无神、王冠玄袍
	## English: body & face — chubby, pale greasy face, slit listless eyes, royal crown and dark-crimson robe
	return {
		"height": 1.72, "bulk": 1.12, "shoulder_w": 1.00, "head_scale": 1.0,
		"skin": Color(0.93, 0.83, 0.76),
		"robe": Color(0.24, 0.07, 0.09), "robe2": Color(0.14, 0.04, 0.06),
		"armor_on": false,
		"hair": Color(0.06, 0.05, 0.04),
		"belt_metal": Color(0.85, 0.68, 0.28),
		"beard": "none", "brow": "thin", "eye": "narrow",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——冕板与旒珠串（前 7 串×3 珠）、冠口金箍、
	##      手持玉笏（笏板+笏顶）、广袖缘×2、腰间玉佩绦带
	##      与领口金缘；剪影为冕旒执笏的胖君主。
	## English: signature parts — crown board with bead curtains (7
	##          front strands x3 beads), gold crown rim, handheld jade
	##          tablet (board + top bar), wide cuff trims x2, jade
	##          pendant sash and gold collar trim; silhouette: a chubby
	##          crowned ruler holding the jade tablet.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold: Color = C["belt_metal"]
	var jade := Color(0.55, 0.78, 0.62)
	var bead := Color(0.75, 0.76, 0.78)
	# —— 冕板 / flat crown board ——
	_box(r["head"], Vector3(hr * 1.30, hr * 0.06, hr * 1.10),
		Vector3(0, hr * 1.44, hr * 0.10), Color(0.12, 0.09, 0.07))
	_box(r["head"], Vector3(hr * 1.32, hr * 0.03, hr * 1.12),
		Vector3(0, hr * 1.46, hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3)
	# —— 旒珠串（前 7 串 ×3 珠）/ bead curtains x7 (3 beads each) ——
	for i: int in range(7):
		var bx := (i - 3) * hr * 0.24
		for j: int in range(3):
			_sph(r["head"], hr * 0.032,
				Vector3(bx, hr * 1.36 - j * hr * 0.15, hr * 0.60), bead, Vector3.ONE, 0.3, 0.4)
	# —— 冠口金箍 / gold rim at the crown mouth ——
	_cyl(r["head"], hr * 0.96, hr * 0.98, hr * 0.06,
		Vector3(0, hr * 1.16, -hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3, 12)
	# —— 手持玉笏（左手）/ handheld jade tablet (left hand) ——
	_box(weapon_anchor_l, Vector3(H * 0.055, H * 0.26, H * 0.008),
		Vector3(0, H * 0.12, H * 0.006), jade, Vector3(-6, 0, 0), 0.1, 0.35)
	_box(weapon_anchor_l, Vector3(H * 0.062, H * 0.012, H * 0.010),
		Vector3(0, H * 0.24, H * 0.006), jade, Vector3(-6, 0, 0), 0.1, 0.35)
	# —— 广袖缘 ×2 / wide cuff trims x2 ——
	_cyl(r["elbow_l"], H * 0.040, H * 0.036, H * 0.030, Vector3(0, -H * 0.150, 0), Color(0.16, 0.05, 0.06))
	_cyl(r["elbow_r"], H * 0.040, H * 0.036, H * 0.030, Vector3(0, -H * 0.150, 0), Color(0.16, 0.05, 0.06))
	# —— 腰间玉佩绦带 / jade pendant sash ——
	_sph(r["hips"], H * 0.020, Vector3(0, -H * 0.01, H * 0.075), jade, Vector3(0.9, 0.9, 0.35), 0.1, 0.3)
	_cap(r["hips"], H * 0.006, H * 0.07, Vector3(H * 0.012, -H * 0.06, H * 0.070), gold, Vector3(6, 0, -5), 0.0, 0.7, 5)
	# —— 领口金缘 / gold collar trim ——
	_box(r["chest"], Vector3(H * 0.08, H * 0.012, H * 0.008),
		Vector3(0, H * 0.115, H * 0.040), gold, Vector3(0, 0, 0), 0.7, 0.4)
