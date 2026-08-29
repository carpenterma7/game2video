extends "res://assets/char_base.gd"
## @id   char_zhugeliang
## @name 诸葛亮 / Zhuge Liang
## @category character
## @tags 三国,蜀汉,军师,丞相,羽扇纶巾,鹤氅
## @desc 蜀汉丞相：身长八尺、纶巾鹤氅、儒雅从容，手持白羽扇（扇叶随时间轻摇）。The strategist prime minister: eight chi tall, silk hood and crane cloak, calmly waving a white feather fan.
## @usage preload("res://assets/char_zhugeliang.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——身长八尺、清瘦儒雅、纶巾束发
	## English: body & face — eight chi tall, slim scholar, silk hood
	return {
		"height": 1.90, "bulk": 0.88, "shoulder_w": 0.94, "head_scale": 1.0,
		"skin": Color(0.92, 0.80, 0.67),
		"robe": Color(0.90, 0.88, 0.80), "robe2": Color(0.72, 0.70, 0.62),
		"armor_on": false,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.45, 0.62, 0.55),
		"beard": "goatee", "brow": "thin", "eye": "phoenix",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——纶巾白绸与巾后垂带、白羽扇（七片羽+木柄+玉环）、
	##      腰间玉绶流苏与宽袖；剪影特征为白袍纶巾轻摇羽扇。
	## English: signature parts — white silk hood with back ribbons, feather
	##          fan (7 blades + wooden handle + jade ring), jade waist ribbon
	##          with tassel, wide sleeves; silhouette: white robe, hood, waving fan.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var white := Color(0.92, 0.90, 0.84)
	var jade := Color(0.45, 0.62, 0.55)
	var wood := Color(0.42, 0.26, 0.14)
	# —— 纶巾：白绸裹首 / silk hood wrap ——
	_cyl(r["head"], hr * 0.98, hr * 1.02, hr * 0.34, Vector3(0, hr * 1.06, 0), white, Vector3.ZERO, 0.0, 0.9, 14)
	# —— 巾后垂带 ×2 / hood ribbons behind ——
	_box(r["head"], Vector3(hr * 0.18, hr * 1.0, hr * 0.03), Vector3(-hr * 0.28, hr * 0.45, -hr * 0.80), white, Vector3(8, 0, 6))
	_box(r["head"], Vector3(hr * 0.18, hr * 1.0, hr * 0.03), Vector3(hr * 0.28, hr * 0.45, -hr * 0.80), white, Vector3(8, 0, -6))
	# —— 玉簪 / jade pin ——
	_cyl(r["head"], hr * 0.016, hr * 0.016, hr * 1.3, Vector3(0, hr * 1.28, -hr * 0.10), jade, Vector3(0, 0, 90), 0.1, 0.4, 6)
	# —— 白羽扇：木柄 + 玉环 + 七片白羽（放大到 4m 可读尺寸）——
	#    white feather fan — enlarged so it reads from 4 m
	var fan := _pivot(r["hand_r"], Vector3(0, -H * 0.016, H * 0.006))
	fan.rotation_degrees = Vector3(180, 0, 0)
	r["fan"] = fan
	_cyl(fan, H * 0.008, H * 0.011, H * 0.16, Vector3(0, -H * 0.062, 0), wood)
	_torus(fan, H * 0.018, H * 0.005, Vector3(0, -H * 0.150, 0), jade, Vector3(90, 0, 0), 0.1, 0.4)
	for i in range(7):
		var a: float = -54.0 + i * 18.0
		var ray := _pivot(fan, Vector3.ZERO)
		ray.rotation_degrees = Vector3(0, 0, a)
		var bl: float = H * (0.130 - abs(a) * 0.00075)
		_box(ray, Vector3(H * 0.034, bl, H * 0.005), Vector3(0, H * 0.070 + bl * 0.5, 0), Color(0.97, 0.96, 0.92))
	# —— 白鹤氅大披风：军师的飘逸剪影 / white crane cloak — the strategist's silhouette
	_big_cape(r, white)
	# —— 腰间玉绶与流苏 / jade waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.016, H * 0.14, H * 0.008), Vector3(0, -H * 0.02, H * 0.078), jade)
	_cap(r["hips"], H * 0.007, H * 0.06, Vector3(0, -H * 0.09, H * 0.078), jade, Vector3(10, 0, 0), 0.0, 0.7, 5)
	# —— 宽袖 ×2 / wide sleeves ——
	_cyl(r["elbow_l"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])
	_cyl(r["elbow_r"], H * 0.034, H * 0.040, H * 0.10, Vector3(0, -H * 0.105, 0), C["robe"])

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加轻摇羽扇动画 / base pose plus gentle fan waving
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("fan"):
		rig["fan"].rotation_degrees.z = sin(t * 1.8) * 9.0
