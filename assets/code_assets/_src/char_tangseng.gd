extends "res://assets/char_base.gd"
## @id   char_tangseng
## @name 唐僧 / Tang Monk (Tang Seng)
## @category character
## @tags 西游,唐三藏,法师,毗卢帽,锦襕袈裟,九环锡杖
## @desc 唐三藏：白净无须、细眉温目、头戴毗卢帽、身披红底金格锦襕袈裟、颈挂佛珠、手持九环锡杖。The Tang Monk: fair clean-shaven face, gentle thin brows, the Pilu hat, red-and-gold kasaya robe, prayer beads, and the Nine-Ring Tin Staff.
## @usage preload("res://assets/char_tangseng.gd").new()

@export var armed := true  ## 自动佩戴九环锡杖 / auto-wield the Nine-Ring Tin Staff

func _define() -> Dictionary:
	## 中文：体型容貌——白净无须、细眉、红金袈裟
	## English: body & face — fair skin, no beard, thin brows, kasaya robe
	return {
		"height": 1.78, "bulk": 0.95, "shoulder_w": 0.94, "head_scale": 1.0,
		"skin": Color(0.92, 0.78, 0.66),
		"robe": Color(0.62, 0.12, 0.10), "robe2": Color(0.36, 0.26, 0.16),
		"armor_on": false,
		"hair": Color(0.07, 0.05, 0.04),
		"belt_metal": Color(0.85, 0.66, 0.26),
		"beard": "none", "brow": "thin", "eye": "normal",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——毗卢帽（帽体+金边+顶珠+前佛牌）、
	##      锦襕袈裟红底金格纹（横线×3+纵线×4）、胸前佛珠串
	##      （褐绳环+7 珠）、丝绦腰带与垂穗。
	## English: signature parts — Pilu hat (crown + gold brim + top
	##          pearl + front plaque), gold-grid kasaya pattern (3
	##          horizontal + 4 vertical lines), chest prayer beads
	##          (rope arc + 7 beads), silk waist band with tassels.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.66, 0.24)
	var kasaya: Color = C["robe"]
	# ===== 毗卢帽 / Pilu hat =====
	_sph(r["head"], hr * 0.85, Vector3(0, hr * 1.18, -hr * 0.08), Color(0.10, 0.08, 0.07), Vector3(1.15, 0.75, 1.05))
	_torus(r["head"], hr * 0.88, hr * 0.05, Vector3(0, hr * 0.95, 0), gold, Vector3.ZERO, 0.9, 0.28)
	_sph(r["head"], hr * 0.09, Vector3(0, hr * 1.62, -hr * 0.08), gold, Vector3.ONE, 0.9, 0.25)
	_box(r["head"], Vector3(hr * 0.16, hr * 0.2, hr * 0.03), Vector3(0, hr * 1.12, hr * 0.72), gold)
	# ===== 锦襕袈裟金格纹 / gold grid on the kasaya =====
	for k in range(3):
		_box(r["chest"], Vector3(H * 0.15 * B, 0.007, 0.005),
			Vector3(0, H * 0.05 - k * H * 0.05, H * 0.055), gold, Vector3.ZERO, 0.8, 0.4)
	for k in range(4):
		var lx := (-1.5 + k) * H * 0.04 * B
		_box(r["chest"], Vector3(0.007, H * 0.14, 0.005), Vector3(lx, H * 0.01, H * 0.058), gold, Vector3.ZERO, 0.8, 0.4)
	# ===== 佛珠串 / prayer beads =====
	_torus(r["chest"], H * 0.062, 0.004, Vector3(0, H * 0.05, H * 0.015), Color(0.32, 0.20, 0.12), Vector3(65, 0, 0), 0.0, 0.95)
	for i in range(7):
		var u := PI * i / 6.0
		_sph(r["chest"], H * 0.011,
			Vector3(cos(u) * H * 0.055, H * 0.048 - sin(u) * H * 0.042, H * 0.05 + (1.0 - cos(u)) * H * 0.018),
			Color(0.45, 0.26, 0.14), Vector3.ONE, 0.1, 0.55)
	# ===== 丝绦腰带与垂穗 / silk waist band with tassels =====
	_box(r["hips"], Vector3(H * 0.16 * B, H * 0.035, 0.012), Vector3(0, 0, H * 0.07), Color(0.36, 0.26, 0.16), Vector3.ZERO, 0.0, 0.9)
	_cap(r["hips"], H * 0.006, H * 0.09, Vector3(-H * 0.015, -H * 0.045, H * 0.068), gold, Vector3(6, 0, 0), 0.0, 0.7, 5)
	_cap(r["hips"], H * 0.006, H * 0.08, Vector3(H * 0.015, -H * 0.045, H * 0.068), gold, Vector3(6, 0, -6), 0.0, 0.7, 5)
	# —— 武器：九环锡杖 / auto-wield the Nine-Ring Tin Staff ——
	if armed:
		var w := load("res://assets/wp_xizhang.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
