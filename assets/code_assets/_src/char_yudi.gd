extends "res://assets/char_base.gd"
## @id   char_yudi
## @name 玉皇大帝 / Jade Emperor
## @category character
## @tags 西游,天庭,玉皇大帝,冕旒,平天冠,金龙袍,玉笏
## @desc 天庭之主玉皇大帝：头戴平天冕旒冠、前垂白珠帘、身披金色龙袍（胸前金线浮雕）、白须短髯、手持玉笏，威仪堂堂。Lord of Heaven: flat-top mianliu crown with a white bead curtain, golden dragon robe with gold relief lines, short white beard, jade tablet in hand.
## @usage preload("res://assets/char_yudi.gd").new()

@export var armed := true  ## 手持玉笏 / holds the jade tablet

func _define() -> Dictionary:
	## 中文：体型容貌——帝王身形、白须短髯、金色龙袍
	## English: body & face — imperial build, short white beard,
	##          golden dragon robe
	return {
		"height": 1.86, "bulk": 1.02, "shoulder_w": 1.0, "head_scale": 1.0,
		"skin": Color(0.91, 0.76, 0.62),
		"robe": Color(0.76, 0.56, 0.16), "robe2": Color(0.52, 0.36, 0.10),
		"armor_on": false,
		"hair": Color(0.90, 0.87, 0.82),
		"belt_metal": Color(0.87, 0.68, 0.26),
		"beard": "short", "brow": "thin", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——平天冕旒冠（冠体+冠板+金边+前珠帘5×4）、
	##      胸前金龙纹浮雕（金线竖条×3+龙珠+横襟）、腰间玉带板×3、
	##      袖口金环×2、手持玉笏（笏身+宽笏顶）。
	## English: signature parts — flat-top mianliu crown (body +
	##          board + gold trim + 5×4 front bead curtain), gold
	##          dragon relief on the chest (3 vertical gold strips
	##          + dragon pearl + collar line), jade belt plaques
	##          ×3, gold sleeve cuffs ×2, jade tablet (board +
	##          wider top) in hand.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.88, 0.70, 0.26)
	var jade := Color(0.62, 0.78, 0.60)
	# ===== 平天冕旒冠 / flat-top mianliu crown =====
	_cyl(r["head"], hr * 0.82, hr * 0.95, hr * 0.42, Vector3(0, hr * 1.16, 0), Color(0.09, 0.07, 0.06), Vector3.ZERO, 0.0, 0.85, 14)
	_box(r["head"], Vector3(hr * 1.75, hr * 0.13, hr * 1.15), Vector3(0, hr * 1.46, -hr * 0.06), Color(0.09, 0.07, 0.06))
	_box(r["head"], Vector3(hr * 1.78, hr * 0.035, hr * 1.18), Vector3(0, hr * 1.46, -hr * 0.06), gold, Vector3.ZERO, 0.9, 0.3)
	# 前珠帘 5×4 / front bead curtain, 5 columns × 4 rows
	for col in range(5):
		var cx: float = (col - 2.0) * hr * 0.34
		for row in range(4):
			var cy: float = hr * 1.36 - row * hr * 0.20
			_sph(r["head"], hr * 0.05, Vector3(cx, cy, hr * 0.52), Color(0.93, 0.93, 0.90), Vector3.ONE, 0.1, 0.35)
	# ===== 胸前金龙纹浮雕 / gold dragon relief on the chest =====
	for k in range(3):
		var lx := (k - 1.0) * H * 0.036 * B
		_box(r["chest"], Vector3(H * 0.012, H * 0.13, H * 0.008),
			Vector3(lx, H * 0.045, H * 0.058), gold, Vector3(0, 0, (k - 1.0) * 6.0), 0.9, 0.35)
	_sph(r["chest"], H * 0.014, Vector3(0, H * 0.115, H * 0.058), Color(0.95, 0.85, 0.45), Vector3.ONE, 0.9, 0.3)
	_box(r["chest"], Vector3(H * 0.05, H * 0.008, H * 0.006), Vector3(0, -H * 0.005, H * 0.058), gold, Vector3.ZERO, 0.9, 0.35)
	# ===== 腰间玉带板 ×3 / jade belt plaques =====
	for k in range(3):
		_box(r["hips"], Vector3(H * 0.024, H * 0.024, H * 0.010),
			Vector3((k - 1.0) * H * 0.05, 0, H * 0.082), jade, Vector3.ZERO, 0.2, 0.4)
	# ===== 袖口金环 ×2 / gold sleeve cuffs =====
	for side: float in [-1.0, 1.0]:
		var key := "elbow_l" if side < 0.0 else "elbow_r"
		_cyl(r[key], H * 0.026, H * 0.030, H * 0.045, Vector3(0, -H * 0.145, 0), gold, Vector3.ZERO, 0.85, 0.35, 10)
	# ===== 手持玉笏 / jade tablet in the right hand =====
	if armed:
		var hu := _pivot(r["hand_r"], Vector3(0, -H * 0.005, H * 0.01))
		hu.rotation_degrees = Vector3(0, 0, 3)
		r["hu"] = hu
		_box(hu, Vector3(H * 0.032, H * 0.16, H * 0.006), Vector3(0, H * 0.09, 0), jade, Vector3.ZERO, 0.15, 0.35)
		_box(hu, Vector3(H * 0.042, H * 0.03, H * 0.006), Vector3(0, H * 0.18, 0), jade, Vector3.ZERO, 0.15, 0.35)
