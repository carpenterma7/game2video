extends "res://assets/char_base.gd"
## @id   char_jaderabbit
## @name 玉兔精 / Jade Rabbit Demon
## @category character
## @tags 西游,玉兔精,广寒宫,捣药杵,兔耳,月宫
## @desc 广寒宫玉兔精：头顶长长兔耳、额点金月印、一身雪白长裙、眼含红影、手持捣药杵，娇俏妖媚。The Jade Rabbit of the Moon Palace: long white rabbit ears, golden moon mark on the forehead, snow-white dress, red-tinted eyes, holding the medicine pestle.
## @usage preload("res://assets/char_jaderabbit.gd").new()

@export var armed := true  ## 手持捣药杵 / holds the medicine pestle

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、雪白长裙、凤眼细眉
	## English: body & face — female figure, snow-white dress,
	##          phoenix eyes and thin brows
	return {
		"height": 1.62, "bulk": 0.76, "shoulder_w": 0.86, "head_scale": 0.98,
		"skin": Color(0.95, 0.85, 0.78),
		"robe": Color(0.94, 0.92, 0.90), "robe2": Color(0.80, 0.78, 0.80),
		"armor_on": false,
		"hair": Color(0.95, 0.93, 0.90),
		"belt_metal": Color(0.80, 0.82, 0.86),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——长兔耳×2（白耳壳+粉内耳）、额间金月印、
	##      红瞳圈×2、雪白曳地长裙银缘、耳坠粉珠×2、
	##      手持捣药杵（木杆+双端圆头）。
	## English: signature parts — long rabbit ears ×2 (white shell
	##          + pink inner), golden moon mark on the forehead,
	##          red iris rings ×2, snow-white floor skirt with
	##          silver hem, pink-pearl earrings ×2, medicine
	##          pestle in hand (wood shaft + two round ends).
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var silver := Color(0.80, 0.82, 0.86)
	# ===== 长兔耳 ×2 / long rabbit ears ×2 =====
	for side: float in [-1.0, 1.0]:
		var ear := _pivot(r["head"], Vector3(side * hr * 0.30, hr * 1.55, -hr * 0.10))
		ear.rotation_degrees = Vector3(-6, 0, side * 14.0)
		if side < 0.0:
			r["ear_l"] = ear
		else:
			r["ear_r"] = ear
		_cap(ear, hr * 0.11, hr * 1.5, Vector3(0, hr * 0.7, 0), Color(0.96, 0.94, 0.92), Vector3.ZERO, 0.0, 0.85, 8)
		_cap(ear, hr * 0.055, hr * 1.0, Vector3(0, hr * 0.62, hr * 0.05), Color(0.97, 0.72, 0.74), Vector3.ZERO, 0.0, 0.9, 6)
	# ===== 额间金月印 / golden moon mark =====
	_sph(r["head"], hr * 0.06, Vector3(0, hr * 1.22, hr * 0.82), Color(0.95, 0.85, 0.45), Vector3(1.0, 0.7, 0.4), 0.7, 0.3)
	# ===== 红瞳圈 ×2 / red iris rings ×2 =====
	_torus(r["eye_l"], hr * 0.085, hr * 0.020, Vector3(0, 0, hr * 0.09), Color(0.90, 0.30, 0.25), Vector3(90, 0, 0), 0.6, 0.3)
	_torus(r["eye_r"], hr * 0.085, hr * 0.020, Vector3(0, 0, hr * 0.09), Color(0.90, 0.30, 0.25), Vector3(90, 0, 0), 0.6, 0.3)
	# ===== 雪白曳地长裙 + 银缘 / snow-white floor skirt + silver hem =====
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.05, Vector3(0, -H * 0.375, 0), silver, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.82
	# ===== 耳坠粉珠 ×2 / pink-pearl earrings ×2 =====
	for side: float in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.05, Vector3(side * hr * 0.95, hr * 0.64, 0), Color(0.94, 0.62, 0.68), Vector3.ONE, 0.1, 0.35)
	# ===== 手持捣药杵 / medicine pestle in the right hand =====
	if armed:
		var pestle := _pivot(r["hand_r"], Vector3(0, -H * 0.020, H * 0.008))
		pestle.rotation_degrees = Vector3(6, 0, 0)
		r["pestle"] = pestle
		_cyl(pestle, H * 0.009, H * 0.011, H * 0.14, Vector3(0, H * 0.07, 0), Color(0.48, 0.30, 0.16), Vector3.ZERO, 0.0, 0.8, 8)
		_sph(pestle, H * 0.017, Vector3(0, H * 0.145, 0), Color(0.55, 0.36, 0.20))
		_sph(pestle, H * 0.017, Vector3(0, -H * 0.005, 0), Color(0.55, 0.36, 0.20))

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加兔耳轻颤 / base pose plus ear twitch
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("ear_l"):
		rig["ear_l"].rotation_degrees.z = -14.0 + sin(t * 2.2) * 5.0
	if rig.has("ear_r"):
		rig["ear_r"].rotation_degrees.z = 14.0 - sin(t * 2.2 + 0.8) * 5.0
