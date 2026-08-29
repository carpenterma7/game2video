extends "res://assets/char_base.gd"
## @id   char_yama
## @name 阎罗王 / King Yama
## @category character
## @tags 西游,地府,阎罗王,判官笔,冕旒,獠牙,黑袍金饰
## @desc 幽冥之主阎罗王：黑袍金饰、怒眉獠牙、头戴黑冕垂暗红珠帘、手持朱红判官笔，威慑鬼神。Lord of the Underworld: black robe with gold trim, angry brows and fangs, black crown with a dark-red bead curtain, crimson judge brush in hand.
## @usage preload("res://assets/char_yama.gd").new()

@export var armed := true  ## 手持判官笔 / holds the judge brush

func _define() -> Dictionary:
	## 中文：体型容貌——魁伟身形、暗红肤色、怒眉环眼、黑袍金饰
	## English: body & face — burly build, dark-red skin, angry
	##          angled brows, black robe with gold trim
	return {
		"height": 1.88, "bulk": 1.10, "shoulder_w": 1.06, "head_scale": 1.02,
		"skin": Color(0.55, 0.35, 0.30),
		"robe": Color(0.10, 0.09, 0.12), "robe2": Color(0.05, 0.05, 0.07),
		"armor_on": false,
		"hair": Color(0.07, 0.05, 0.05),
		"belt_metal": Color(0.84, 0.64, 0.22),
		"beard": "goatee", "brow": "angled", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——黑冕旒（冠体+冠板+金边+前珠帘5×3 暗红珠）、
	##      獠牙×2（上翘白锥）、领口金缘×2、袖口金环×2、
	##      腰间鬼面扣、手持判官笔（黑杆+金箍+朱毫尖）。
	## English: signature parts — black mianliu crown (body + board
	##          + gold trim + 5×3 dark-red bead curtain), fangs ×2
	##          (upward white cones), gold collar trims ×2, gold
	##          cuffs ×2, demon-face belt buckle, judge brush
	##          (black handle + gold ferrule + crimson tuft).
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.64, 0.22)
	# ===== 黑冕旒 / black mianliu crown =====
	_cyl(r["head"], hr * 0.82, hr * 0.95, hr * 0.42, Vector3(0, hr * 1.16, 0), Color(0.07, 0.06, 0.08), Vector3.ZERO, 0.0, 0.85, 14)
	_box(r["head"], Vector3(hr * 1.75, hr * 0.13, hr * 1.15), Vector3(0, hr * 1.46, -hr * 0.06), Color(0.07, 0.06, 0.08))
	_box(r["head"], Vector3(hr * 1.78, hr * 0.035, hr * 1.18), Vector3(0, hr * 1.46, -hr * 0.06), gold, Vector3.ZERO, 0.9, 0.3)
	# 前珠帘 5×3（暗红珠）/ front bead curtain, 5 columns × 3 rows
	for col in range(5):
		var cx: float = (col - 2.0) * hr * 0.34
		for row in range(3):
			var cy: float = hr * 1.34 - row * hr * 0.20
			_sph(r["head"], hr * 0.05, Vector3(cx, cy, hr * 0.52), Color(0.55, 0.14, 0.12), Vector3.ONE, 0.1, 0.35)
	# ===== 獠牙 ×2 / fangs ×2 =====
	for side: float in [-1.0, 1.0]:
		_cyl(r["head"], 0.0, hr * 0.05, hr * 0.24,
			Vector3(side * hr * 0.20, hr * 0.30, hr * 0.80),
			Color(0.94, 0.92, 0.86), Vector3(0, 0, side * -8.0), 0.0, 0.4, 6)
	# ===== 领口金缘 ×2 / gold collar trims =====
	for side: float in [-1.0, 1.0]:
		_box(r["chest"], Vector3(H * 0.010, H * 0.13, H * 0.006),
			Vector3(side * H * 0.040, H * 0.055, H * 0.056), gold, Vector3(0, 0, side * -14.0), 0.85, 0.4)
	# ===== 袖口金环 ×2 / gold cuffs =====
	for side: float in [-1.0, 1.0]:
		var key := "elbow_l" if side < 0.0 else "elbow_r"
		_cyl(r[key], H * 0.027, H * 0.031, H * 0.045, Vector3(0, -H * 0.145, 0), gold, Vector3.ZERO, 0.85, 0.35, 10)
	# ===== 腰间鬼面扣 / demon-face belt buckle =====
	_box(r["hips"], Vector3(H * 0.036 * B, H * 0.030, H * 0.012), Vector3(0, 0, H * 0.080), gold, Vector3.ZERO, 0.85, 0.35)
	_sph(r["hips"], H * 0.010, Vector3(-H * 0.010, 0, H * 0.086), Color(0.55, 0.14, 0.12))
	_sph(r["hips"], H * 0.010, Vector3(H * 0.010, 0, H * 0.086), Color(0.55, 0.14, 0.12))
	# ===== 手持判官笔 / judge brush in the right hand =====
	if armed:
		var pen := _pivot(r["hand_r"], Vector3(0, -H * 0.016, H * 0.006))
		pen.rotation_degrees = Vector3(8, 0, 0)
		r["pen"] = pen
		_cyl(pen, H * 0.006, H * 0.007, H * 0.14, Vector3(0, H * 0.06, 0), Color(0.16, 0.05, 0.05), Vector3.ZERO, 0.0, 0.8, 8)
		_cyl(pen, H * 0.009, H * 0.009, H * 0.02, Vector3(0, -H * 0.012, 0), gold, Vector3.ZERO, 0.9, 0.3, 8)
		_cyl(pen, H * 0.011, H * 0.002, H * 0.05, Vector3(0, -H * 0.048, 0), Color(0.75, 0.12, 0.10), Vector3.ZERO, 0.0, 0.85, 8)
