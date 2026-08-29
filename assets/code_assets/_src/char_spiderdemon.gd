extends "res://assets/char_base.gd"
## @id   char_spiderdemon
## @name 蜘蛛精 / Spider Demon
## @category character
## @tags 西游,蜘蛛精,盘丝洞,蛛网披肩,黑紫纱裙,蛛形发簪
## @desc 盘丝洞蜘蛛精：黑紫纱裙曳地、肩披蛛网披肩、背垂黑丝、发簪蛛形、眼含紫影，妖媚惑人。The Spider Demon of Silk Cave: floor-length black-purple gauze dress, spider-web shoulder cape, black silk strands behind, spider hairpin, purple eye shadow.
## @usage preload("res://assets/char_spiderdemon.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、黑紫纱裙、凤眼细眉
	## English: body & face — female figure, black-purple gauze
	##          dress, phoenix eyes and thin brows
	return {
		"height": 1.64, "bulk": 0.76, "shoulder_w": 0.86, "head_scale": 0.96,
		"skin": Color(0.93, 0.80, 0.72),
		"robe": Color(0.16, 0.09, 0.24), "robe2": Color(0.09, 0.05, 0.14),
		"armor_on": false,
		"hair": Color(0.03, 0.02, 0.03),
		"belt_metal": Color(0.70, 0.55, 0.75),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——蛛网披肩（横丝×3+纵丝×3+斜丝×2）、
	##      背后黑丝×4、蛛形发簪（黑身+红目+八细腿）、
	##      紫眼影×2、红珠耳坠×2、曳地纱裙紫缘。
	## English: signature parts — web shoulder cape (3 horizontal +
	##          3 vertical + 2 diagonal threads), black silk strands
	##          ×4 behind, spider hairpin (black body + red eyes +
	##          8 thin legs), purple eye shadow ×2, red-pearl
	##          earrings ×2, floor gauze skirt with purple hem.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var thread := Color(0.05, 0.04, 0.06)
	# ===== 蛛网披肩 / spider-web shoulder cape =====
	for k in range(3):
		_box(r["chest"], Vector3(H * 0.24, 0.004, 0.004),
			Vector3(0, H * 0.075 - k * H * 0.05, H * 0.052), thread, Vector3.ZERO, 0.0, 0.9)
	for k in range(3):
		var lx := (k - 1.0) * H * 0.055
		_box(r["chest"], Vector3(0.004, H * 0.14, 0.004), Vector3(lx, H * 0.045, H * 0.054), thread, Vector3.ZERO, 0.0, 0.9)
	_box(r["chest"], Vector3(H * 0.22, 0.004, 0.004), Vector3(0, H * 0.045, H * 0.056), thread, Vector3(0, 0, 24), 0.0, 0.9)
	_box(r["chest"], Vector3(H * 0.22, 0.004, 0.004), Vector3(0, H * 0.045, H * 0.056), thread, Vector3(0, 0, -24), 0.0, 0.9)
	# ===== 背后黑丝 ×4 / black silk strands behind =====
	for i in range(4):
		var bx: float = (i - 1.5) * H * 0.035
		_cap(r["chest"], H * 0.0035, H * 0.30, Vector3(bx, -H * 0.06, -H * 0.05),
			thread, Vector3(10, 0, bx * 60.0), 0.0, 0.95, 4)
	# ===== 蛛形发簪 / spider hairpin =====
	_sph(r["head"], hr * 0.09, Vector3(0, hr * 1.58, -hr * 0.05), Color(0.06, 0.04, 0.06))
	_sph(r["head"], hr * 0.02, Vector3(-hr * 0.03, hr * 1.60, hr * 0.02), Color(0.60, 0.10, 0.14))
	_sph(r["head"], hr * 0.02, Vector3(hr * 0.03, hr * 1.60, hr * 0.02), Color(0.60, 0.10, 0.14))
	for i in range(8):
		var s: float = -1.0 if i < 4 else 1.0
		var k := i % 4
		_cap(r["head"], hr * 0.012, hr * 0.30,
			Vector3(s * hr * 0.15, hr * 1.58 + (k - 1.5) * hr * 0.06, -hr * 0.05),
			Color(0.06, 0.04, 0.06), Vector3(0, 0, s * (36.0 + k * 12.0)), 0.0, 0.9, 4)
	# ===== 紫眼影 ×2 / purple eye shadow ×2 =====
	for side: float in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.13, Vector3(side * hr * 0.38, hr * 1.06, hr * 0.78), Color(0.30, 0.12, 0.35), Vector3(1.0, 0.5, 0.4))
	# ===== 红珠耳坠 ×2 / red-pearl earrings ×2 =====
	for side: float in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.05, Vector3(side * hr * 0.95, hr * 0.66, 0), Color(0.65, 0.14, 0.20), Vector3.ONE, 0.1, 0.35)
	# ===== 曳地纱裙 + 紫缘 / floor gauze skirt + purple hem =====
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.05, Vector3(0, -H * 0.375, 0), Color(0.36, 0.16, 0.46), Vector3.ZERO, 0.0, 0.85, 14)
	hem.scale.z = 0.82
