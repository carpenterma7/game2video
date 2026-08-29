extends "res://assets/char_base.gd"
## @id   char_zhenyuan
## @name 镇元大仙 / Zhenyuan the Great Immortal
## @category character
## @tags 西游,镇元子,地仙之祖,紫道袍,五缕美髯,拂尘,人参果
## @desc 地仙之祖镇元大仙：紫袍鹤氅、五缕美髯飘胸、头戴紫金道冠、手持拂尘、腰悬人参果，仙风道骨。Ancestor of Earthly Immortals: purple Taoist robe, five-strand flowing beard, purple-gold crown, whisk in hand, ginseng fruit hanging at the belt.
## @usage preload("res://assets/char_zhenyuan.gd").new()

@export var armed := true  ## 手持拂尘 / holds the whisk

func _define() -> Dictionary:
	## 中文：体型容貌——高瘦身形、黑发五缕美髯、紫道袍
	## English: body & face — tall build, black hair with a five-
	##          strand beard, purple Taoist robe
	return {
		"height": 1.86, "bulk": 1.0, "shoulder_w": 0.98, "head_scale": 1.0,
		"skin": Color(0.90, 0.76, 0.62),
		"robe": Color(0.40, 0.18, 0.50), "robe2": Color(0.24, 0.09, 0.32),
		"armor_on": false,
		"hair": Color(0.10, 0.08, 0.07),
		"belt_metal": Color(0.80, 0.62, 0.24),
		"beard": "five", "brow": "thick", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——紫金道冠（冠体+金边+顶珠+玉簪）、拂尘
	##      （玉柄+金箍+白丝×9）、人参果腰坠（红绦+金果+绿叶）、
	##      宽袖×2、衣缘金饰×2。
	## English: signature parts — purple-gold crown (body + gold
	##          rim + top pearl + jade pin), whisk (jade handle +
	##          gold ferrule + 9 white strands), ginseng-fruit belt
	##          pendant (red cord + golden fruit + leaf), wide
	##          sleeves ×2, gold collar trims ×2.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.66, 0.26)
	# ===== 紫金道冠 / purple-gold crown =====
	_cyl(r["head"], hr * 0.52, hr * 0.60, hr * 0.44, Vector3(0, hr * 1.32, -hr * 0.12), Color(0.20, 0.10, 0.26), Vector3.ZERO, 0.0, 0.85, 12)
	_torus(r["head"], hr * 0.60, hr * 0.028, Vector3(0, hr * 1.13, -hr * 0.12), gold, Vector3.ZERO, 0.85, 0.3)
	_sph(r["head"], hr * 0.06, Vector3(0, hr * 1.58, -hr * 0.12), gold, Vector3.ONE, 0.9, 0.25)
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.3, Vector3(0, hr * 1.30, -hr * 0.12), Color(0.45, 0.62, 0.55), Vector3(0, 0, 90), 0.1, 0.4, 6)
	# ===== 拂尘：玉柄 + 金箍 + 白丝×9 / whisk =====
	if armed:
		var whisk := _pivot(r["hand_r"], Vector3(0, -H * 0.016, H * 0.006))
		whisk.rotation_degrees = Vector3(12, 0, 0)
		r["whisk"] = whisk
		_cyl(whisk, H * 0.007, H * 0.009, H * 0.32, Vector3(0, H * 0.11, 0), Color(0.45, 0.62, 0.55), Vector3.ZERO, 0.1, 0.45, 8)
		_torus(whisk, H * 0.011, H * 0.004, Vector3(0, H * 0.26, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		for i in range(9):
			var a: float = -48.0 + i * 12.0
			var ray := _pivot(whisk, Vector3(0, H * 0.265, 0))
			ray.rotation_degrees = Vector3(0, 0, a)
			_cap(ray, H * 0.004, H * 0.20, Vector3(0, H * 0.10, 0), Color(0.96, 0.95, 0.91), Vector3.ZERO, 0.0, 0.95, 4)
	# ===== 人参果腰坠 / ginseng-fruit belt pendant =====
	_cap(r["hips"], H * 0.005, H * 0.07, Vector3(H * 0.055, -H * 0.05, H * 0.055), Color(0.60, 0.14, 0.12), Vector3(14, 0, -10), 0.0, 0.9, 4)
	_sph(r["hips"], H * 0.020, Vector3(H * 0.075, -H * 0.105, H * 0.058), Color(0.92, 0.82, 0.45), Vector3(1.0, 1.1, 0.9), 0.0, 0.5)
	_box(r["hips"], Vector3(H * 0.016, H * 0.008, H * 0.004), Vector3(H * 0.082, -H * 0.078, H * 0.058), Color(0.24, 0.50, 0.22), Vector3(0, 0, 24))
	# ===== 宽袖 ×2 / wide sleeves =====
	_cyl(r["elbow_l"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	_cyl(r["elbow_r"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	# ===== 衣缘金饰 ×2（V 领金线）/ gold V-collar trims =====
	for side: float in [-1.0, 1.0]:
		_box(r["chest"], Vector3(H * 0.010, H * 0.13, H * 0.006),
			Vector3(side * H * 0.040, H * 0.055, H * 0.056), gold, Vector3(0, 0, side * -14.0), 0.85, 0.4)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加拂尘轻摆 / base pose plus whisk swaying
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("whisk"):
		rig["whisk"].rotation_degrees.x = 12.0 + sin(t * 1.7 + 0.6) * 8.0
