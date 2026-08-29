extends "res://assets/char_base.gd"
## @id   char_taibai
## @name 太白金星 / Golden Star Taibai (Venus)
## @category character
## @tags 西游,太白金星,白发白须,道冠,金星饰,诏书卷轴
## @desc 天庭老臣太白金星：白发白须慈祥老者、头戴道冠、身着月白道袍缀金星胸饰，手持金色诏书卷轴。The kindly old star-god: white hair and droopy white beard, Taoist crown, moon-white robe with a golden star emblem, holding a golden imperial scroll.
## @usage preload("res://assets/char_taibai.gd").new()

@export var armed := true  ## 手持金色卷轴 / holds the golden scroll

func _define() -> Dictionary:
	## 中文：体型容貌——老者身形、白发白须、月白道袍
	## English: body & face — elderly build, white hair and droopy
	##          beard, moon-white Taoist robe
	return {
		"height": 1.74, "bulk": 0.90, "shoulder_w": 0.92, "head_scale": 1.0,
		"skin": Color(0.92, 0.79, 0.65),
		"robe": Color(0.88, 0.85, 0.78), "robe2": Color(0.64, 0.60, 0.52),
		"armor_on": false,
		"hair": Color(0.92, 0.90, 0.85),
		"belt_metal": Color(0.85, 0.68, 0.30),
		"beard": "droopy", "brow": "thin", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——道冠（冠体+金边+玉簪）、胸前金星饰
	##      （金球+十字光芒）、金色卷轴（轴身+双轴头+红绦）、
	##      宽袖×2、腰绦玉佩。
	## English: signature parts — Taoist crown (body + gold rim +
	##          jade pin), golden star chest emblem (orb + cross
	##          rays), golden scroll (body + two end caps + red
	##          ribbon), wide sleeves ×2, jade waist pendant.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.68, 0.28)
	# ===== 道冠：冠体 + 金边 + 玉簪 / Taoist crown =====
	_cyl(r["head"], hr * 0.50, hr * 0.58, hr * 0.40, Vector3(0, hr * 1.30, -hr * 0.10), Color(0.14, 0.12, 0.16), Vector3.ZERO, 0.0, 0.85, 12)
	_torus(r["head"], hr * 0.58, hr * 0.028, Vector3(0, hr * 1.12, -hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3)
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.3, Vector3(0, hr * 1.28, -hr * 0.10), Color(0.45, 0.62, 0.55), Vector3(0, 0, 90), 0.1, 0.4, 6)
	_sph(r["head"], hr * 0.06, Vector3(-hr * 0.62, hr * 1.28, -hr * 0.10), gold, Vector3.ONE, 0.9, 0.3)
	# ===== 胸前金星饰 / golden star chest emblem =====
	_sph(r["chest"], H * 0.014, Vector3(0, H * 0.055, H * 0.060), Color(0.92, 0.78, 0.36), Vector3.ONE, 0.9, 0.3)
	_box(r["chest"], Vector3(H * 0.05, H * 0.006, H * 0.004), Vector3(0, H * 0.055, H * 0.061), gold, Vector3.ZERO, 0.9, 0.35)
	_box(r["chest"], Vector3(H * 0.006, H * 0.05, H * 0.004), Vector3(0, H * 0.055, H * 0.061), gold, Vector3.ZERO, 0.9, 0.35)
	# ===== 金色卷轴 / golden scroll in the right hand =====
	if armed:
		var sc := _pivot(r["hand_r"], Vector3(0, -H * 0.020, H * 0.008))
		r["scroll"] = sc
		_cyl(sc, H * 0.013, H * 0.013, H * 0.15, Vector3(0, H * 0.075, 0), Color(0.92, 0.84, 0.62), Vector3.ZERO, 0.0, 0.7, 10)
		for side: float in [-1.0, 1.0]:
			_cyl(sc, H * 0.017, H * 0.017, H * 0.02,
				Vector3(0, H * 0.075 + side * H * 0.078, 0), gold, Vector3.ZERO, 0.9, 0.3, 10)
		_box(sc, Vector3(H * 0.010, H * 0.05, H * 0.014), Vector3(0, H * 0.04, 0), Color(0.65, 0.16, 0.14), Vector3(0, 0, 6))
	# ===== 宽袖 ×2 / wide sleeves =====
	_cyl(r["elbow_l"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	_cyl(r["elbow_r"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	# ===== 腰绦玉佩 / jade waist pendant =====
	_box(r["hips"], Vector3(H * 0.016, H * 0.14, H * 0.008), Vector3(0, -H * 0.02, H * 0.078), Color(0.58, 0.55, 0.44))
	_sph(r["hips"], H * 0.012, Vector3(0, -H * 0.09, H * 0.078), Color(0.45, 0.62, 0.55), Vector3.ONE, 0.1, 0.4)
