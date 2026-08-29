extends "res://assets/char_base.gd"
## @id   char_laojun
## @name 太上老君 / Lord Lao Zi (Taishang Laojun)
## @category character
## @tags 西游,太上老君,道祖,白眉长须,道袍,阴阳鱼,拂尘,八卦炉
## @desc 道祖太上老君：白眉长须、头顶道冠束白发髻，身着灰白道袍佩阴阳鱼胸饰，手持白丝拂尘，仙风道骨。Lord Lao Zi: long white brows and beard, Taoist crown over a white topknot, gray-white robe with a yin-yang chest emblem, white silk whisk in hand.
## @usage preload("res://assets/char_laojun.gd").new()

@export var armed := true  ## 手持白丝拂尘 / holds the white silk whisk

func _define() -> Dictionary:
	## 中文：体型容貌——老者身形、白眉长须、灰白道袍
	## English: body & face — elderly build, long white beard,
	##          gray-white Taoist robe
	return {
		"height": 1.80, "bulk": 0.95, "shoulder_w": 0.94, "head_scale": 1.0,
		"skin": Color(0.93, 0.80, 0.66),
		"robe": Color(0.82, 0.79, 0.72), "robe2": Color(0.60, 0.57, 0.50),
		"armor_on": false,
		"hair": Color(0.93, 0.91, 0.86),
		"belt_metal": Color(0.60, 0.55, 0.30),
		"beard": "long", "brow": "thin", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——道冠（冠体+金边+玉簪+白发髻）、阴阳鱼胸饰
	##      （外环+白盘+黑鱼+阴阳两点）、白丝拂尘（木柄+金箍+白丝×7）、
	##      长白眉×2、宽袖×2、腰绦垂穗。
	## English: signature parts — Taoist crown (body + gold rim +
	##          jade pin + white topknot), yin-yang chest emblem
	##          (outer ring + white disc + dark fish + two dots),
	##          white silk whisk (wood handle + gold ferrule + 7
	##          strands), long white brows ×2, wide sleeves ×2,
	##          waist tassels.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.66, 0.26)
	var white: Color = C["hair"]
	# ===== 白发髻 + 道冠 / white topknot + Taoist crown =====
	_sph(r["head"], hr * 0.30, Vector3(0, hr * 1.42, -hr * 0.15), white)
	_cyl(r["head"], hr * 0.55, hr * 0.62, hr * 0.42, Vector3(0, hr * 1.38, -hr * 0.15), Color(0.16, 0.13, 0.10), Vector3.ZERO, 0.0, 0.85, 12)
	_torus(r["head"], hr * 0.62, hr * 0.030, Vector3(0, hr * 1.18, -hr * 0.15), gold, Vector3.ZERO, 0.85, 0.3)
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.3, Vector3(0, hr * 1.36, -hr * 0.15), Color(0.45, 0.62, 0.55), Vector3(0, 0, 90), 0.1, 0.4, 6)
	# ===== 阴阳鱼胸饰 / yin-yang chest emblem =====
	_torus(r["chest"], H * 0.030, H * 0.005, Vector3(0, H * 0.045, H * 0.060), Color(0.12, 0.10, 0.10), Vector3(90, 0, 0), 0.0, 0.6)
	_cyl(r["chest"], H * 0.028, H * 0.028, H * 0.005, Vector3(0, H * 0.045, H * 0.060), Color(0.95, 0.93, 0.88), Vector3(90, 0, 0), 0.0, 0.6, 14)
	_cyl(r["chest"], H * 0.014, H * 0.014, H * 0.006, Vector3(0, H * 0.059, H * 0.060), Color(0.10, 0.08, 0.08), Vector3(90, 0, 0), 0.0, 0.6, 12)
	_sph(r["chest"], H * 0.005, Vector3(0, H * 0.059, H * 0.064), Color(0.95, 0.93, 0.88))
	_sph(r["chest"], H * 0.005, Vector3(0, H * 0.031, H * 0.064), Color(0.10, 0.08, 0.08))
	# ===== 白丝拂尘：木柄 + 金箍 + 白丝×7 / white silk whisk =====
	if armed:
		var whisk := _pivot(r["hand_r"], Vector3(0, -H * 0.016, H * 0.006))
		whisk.rotation_degrees = Vector3(14, 0, 0)
		r["whisk"] = whisk
		_cyl(whisk, H * 0.007, H * 0.009, H * 0.30, Vector3(0, H * 0.10, 0), Color(0.38, 0.16, 0.10), Vector3.ZERO, 0.0, 0.85, 8)
		_torus(whisk, H * 0.011, H * 0.004, Vector3(0, H * 0.245, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		for i in range(7):
			var a: float = -36.0 + i * 12.0
			var ray := _pivot(whisk, Vector3(0, H * 0.25, 0))
			ray.rotation_degrees = Vector3(0, 0, a)
			_cap(ray, H * 0.004, H * 0.17, Vector3(0, H * 0.085, 0), Color(0.97, 0.96, 0.92), Vector3.ZERO, 0.0, 0.95, 4)
	# ===== 长白眉 ×2 / long white brows =====
	for side: float in [-1.0, 1.0]:
		_cap(r["head"], hr * 0.035, hr * 0.50, Vector3(side * hr * 0.40, hr * 1.20, hr * 0.86),
			white, Vector3(0, 0, side * -10.0), 0.0, 0.9, 5)
	# ===== 宽袖 ×2 / wide sleeves =====
	_cyl(r["elbow_l"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	_cyl(r["elbow_r"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	# ===== 腰绦垂穗 / waist tassels =====
	_box(r["hips"], Vector3(H * 0.016, H * 0.14, H * 0.008), Vector3(0, -H * 0.02, H * 0.078), Color(0.45, 0.42, 0.34))
	_cap(r["hips"], H * 0.007, H * 0.06, Vector3(0, -H * 0.09, H * 0.078), Color(0.60, 0.55, 0.30), Vector3(10, 0, 0), 0.0, 0.7, 5)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加拂尘轻摆 / base pose plus whisk swaying
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("whisk"):
		rig["whisk"].rotation_degrees.x = 14.0 + sin(t * 1.6) * 8.0
