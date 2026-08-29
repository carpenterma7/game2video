extends "res://assets/char_base.gd"
## @id   char_tiezhang
## @name 铁扇公主 / Princess Iron Fan
## @category character
## @tags 西游,铁扇公主,罗刹女,发髻凤钗,长裙,芭蕉扇
## @desc 罗刹女铁扇公主：云鬓凤钗、耳坠红珠、紫红曳地长裙金缘、手持自建芭蕉大扇。Princess Iron Fan (Rakshasi): hair bun with phoenix hairpin, red-pearl earrings, floor-length crimson skirt with gold hem, holding a hand-built banana-leaf fan.
## @usage preload("res://assets/char_tiezhang.gd").new()

@export var armed := true  ## 手持芭蕉扇（本文件自建，不 load wp_banana_fan）/ holds the self-built banana fan

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、紫红长裙曳地、凤眼细眉
	## English: body & face — female figure, floor-length crimson
	##          skirt, phoenix eyes and thin brows
	return {
		"height": 1.66, "bulk": 0.78, "shoulder_w": 0.88, "head_scale": 0.96,
		"skin": Color(0.94, 0.82, 0.70),
		"robe": Color(0.55, 0.16, 0.34), "robe2": Color(0.30, 0.09, 0.20),
		"armor_on": false,
		"hair": Color(0.04, 0.03, 0.03),
		"belt_metal": Color(0.86, 0.68, 0.28),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——曳地长裙（裙摆放大+金缘）、发髻凤钗
	##      （金杆+凤羽片×2+凤目珠）、耳坠×2（金环+红珠）、
	##      腰绦垂穗、手持芭蕉扇（柄+骨×5+绿叶×5+叶缘）。
	## English: signature parts — floor-length skirt (enlarged hem
	##          + gold trim), phoenix hairpin (gold rod + 2 feather
	##          blades + eye bead), earrings ×2 (gold ring + red
	##          pearl), waist tassels, banana fan in hand (handle +
	##          5 ribs + 5 leaves + leaf trims).
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.68, 0.28)
	var red: Color = C["robe"]
	# —— 曳地长裙：裙摆放大 + 金缘 / floor-length skirt ——
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.05, Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.82
	# —— 发髻凤钗：金杆 + 凤羽片 ×2 + 凤目珠 / phoenix hairpin ——
	_cyl(r["head"], hr * 0.014, hr * 0.014, hr * 1.1, Vector3(0, hr * 1.34, -hr * 0.18), gold, Vector3(0, 0, 82), 0.9, 0.28, 6)
	for side in [-1.0, 1.0]:
		_box(r["head"], Vector3(hr * 0.05, hr * 0.3, 0.006), Vector3(side * hr * 0.42, hr * 1.5, -hr * 0.18), gold, Vector3(0, 0, side * 22), 0.9, 0.3)
	_sph(r["head"], hr * 0.045, Vector3(hr * 0.5, hr * 1.6, -hr * 0.18), Color(0.9, 0.2, 0.2), Vector3.ONE, 0.2, 0.4)
	# —— 耳坠 ×2：金环 + 红珠 / earrings ×2 ——
	for side in [-1.0, 1.0]:
		_torus(r["head"], hr * 0.07, hr * 0.018, Vector3(side * hr * 0.95, hr * 0.78, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		_sph(r["head"], hr * 0.055, Vector3(side * hr * 0.95, hr * 0.62, 0), Color(0.7, 0.18, 0.24), Vector3.ONE, 0.1, 0.4)
	# —— 腰绦垂穗 / waist tassels ——
	_cap(r["hips"], H * 0.006, H * 0.1, Vector3(-H * 0.014, -H * 0.05, H * 0.06), gold, Vector3(6, 0, 0), 0.0, 0.7, 5)
	_cap(r["hips"], H * 0.006, H * 0.09, Vector3(H * 0.014, -H * 0.05, H * 0.06), gold, Vector3(6, 0, -6), 0.0, 0.7, 5)
	# —— 芭蕉扇（自建挂右手，非 load）/ hand-built banana fan in right hand ——
	if armed:
		var fan := Node3D.new()
		fan.position = Vector3(0, 0.02, 0)
		fan.rotation_degrees = Vector3(0, 12, 0)
		r["hand_r"].add_child(fan)
		_cyl(fan, 0.012, 0.016, 0.24, Vector3(0, 0.1, 0), Color(0.42, 0.28, 0.14), Vector3.ZERO, 0.0, 0.8, 8)
		var leaf_a := Color(0.16, 0.42, 0.14)
		var leaf_b := Color(0.22, 0.52, 0.18)
		for i in range(5):
			var rib := Node3D.new()
			rib.position = Vector3(0, 0.22, 0)
			rib.rotation_degrees = Vector3(0, 0, -56.0 + i * 28.0)
			fan.add_child(rib)
			_box(rib, Vector3(0.012, 0.22, 0.005), Vector3(0, 0.11, 0), Color(0.1, 0.3, 0.1), Vector3.ZERO, 0.0, 0.85)
			_box(rib, Vector3(0.095, 0.17, 0.006), Vector3(0, 0.16, 0.003),
				leaf_a if i % 2 == 0 else leaf_b, Vector3.ZERO, 0.0, 0.7)
		_box(fan, Vector3(0.014, 0.24, 0.005), Vector3(-0.105, 0.24, 0.003), Color(0.3, 0.55, 0.24), Vector3(0, 0, -22), 0.0, 0.75)
		_box(fan, Vector3(0.014, 0.24, 0.005), Vector3(0.105, 0.24, 0.003), Color(0.3, 0.55, 0.24), Vector3(0, 0, 22), 0.0, 0.75)
