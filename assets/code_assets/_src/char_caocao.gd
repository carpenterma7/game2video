extends "res://assets/char_base.gd"
## @id   char_caocao
## @name 曹操 / Cao Cao
## @category character
## @tags 三国,曹魏,枭雄,丞相,七星宝刀
## @desc 乱世奸雄：细目锐利、颔下短须、黑红锦袍玉带，身姿精悍，腰悬七星宝刀。The cunning warlord: narrow piercing eyes, short goatee, black-red brocade robe with jade belt, lean and sharp, carrying the Seven Star Sword.
## @usage preload("res://assets/char_caocao.gd").new()

@export var armed := true  ## 自动佩戴七星宝刀 / auto-wield the Seven Star Sword

func _define() -> Dictionary:
	## 中文：体型容貌——精悍细目、短须、黑红锦袍
	## English: body & face — lean build, narrow eyes, goatee, black-red robe
	return {
		"height": 1.76, "bulk": 0.95, "shoulder_w": 1.0, "head_scale": 0.98,
		"skin": Color(0.87, 0.68, 0.54),
		"robe": Color(0.34, 0.10, 0.10), "robe2": Color(0.15, 0.04, 0.05),
		"armor_on": false,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.70, 0.55, 0.25),
		"beard": "goatee", "brow": "angled", "eye": "narrow",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——高立领、深色斜襟、玉带板、斜挎绶带流苏、
	##      翻缘袖口与冠上金梁；剪影为黑红锦袍的精悍枭雄。
	## English: signature parts — high collar, dark lapels, jade belt tablets,
	##          shoulder-to-hip ribbon with tassel, folded cuffs and crown
	##          gold bar; silhouette: a lean warlord in black-red robe.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.80, 0.62, 0.24)
	var dark: Color = C["robe2"]
	var robe_col: Color = C["robe"]
	# —— 高立领 / high collar ——
	_cyl(r["chest"], H * 0.050 * B, H * 0.056 * B, H * 0.045, Vector3(0, H * 0.112, 0), dark)
	# —— 深色斜襟 ×2 / crossed dark lapels ——
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(-H * 0.040, H * 0.005, H * 0.052), dark, Vector3(0, 0, 24))
	_box(r["chest"], Vector3(H * 0.028, H * 0.24, H * 0.010), Vector3(H * 0.040, H * 0.005, H * 0.052), dark, Vector3(0, 0, -24))
	# —— 腰间玉带板 ×4 / jade belt tablets ——
	for i in range(4):
		var a := (i - 1.5) * 0.30
		var rr := H * 0.086 * B
		_box(r["hips"], Vector3(H * 0.020, H * 0.026, H * 0.008), Vector3(sin(a) * rr, 0, cos(a) * rr), gold, Vector3(0, -a * 30.0, 0), 0.7, 0.4)
	# —— 斜挎绶带 + 流苏 / shoulder-to-hip ribbon with tassel ——
	_box(r["chest"], Vector3(H * 0.020, H * 0.30, H * 0.008), Vector3(0, H * 0.02, H * 0.058), dark, Vector3(0, 0, -30))
	_cap(r["hips"], H * 0.008, H * 0.07, Vector3(-H * 0.055, -H * 0.06, H * 0.070), dark, Vector3(12, 0, 0), 0.0, 0.9, 5)
	# —— 翻缘袖口 ×2 / folded cuffs ——
	_cyl(r["elbow_l"], H * 0.025, H * 0.027, H * 0.045, Vector3(0, -H * 0.135, 0), robe_col)
	_cyl(r["elbow_r"], H * 0.025, H * 0.027, H * 0.045, Vector3(0, -H * 0.135, 0), robe_col)
	# —— 冠上金梁与冠缨 / crown gold bar + tassel orb ——
	_box(r["head"], Vector3(hr * 1.2, hr * 0.07, hr * 0.10), Vector3(0, hr * 1.46, -hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3)
	_sph(r["head"], hr * 0.09, Vector3(0, hr * 1.30, -hr * 0.25), dark)
	# —— 高冠叠梁：枭雄的高冠剪影 / stacked crown beams — the tall-hat look
	_tall_crown_beams(r, 1)
	# —— 玄色大披风：权臣的厚重剪影 / dark big cape — the chancellor's weight
	_big_cape(r, C["robe2"])
	# —— 武器：七星宝刀 / auto-wield the seven star sword ——
	if armed:
		var w := load("res://assets/wp_sevenstar_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
