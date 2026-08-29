extends "res://assets/char_base.gd"
## @id   char_nezha
## @name 哪吒 / Nezha
## @category character
## @tags 西游,哪吒三太子,双丫髻,乾坤圈,混天绫,红肚兜,火尖枪
## @desc 哪吒三太子：少年身量、双丫髻红绳、红肚兜金边、颈后混天绫两片红飘带、左手乾坤金圈发光，右手火尖枪。Third Prince Nezha: boyish build, twin hair buns with red cords, red belly bib with gold trim, two Hun Tian ribbons behind, a glowing golden Qiankun ring in the left hand and the Fire-Tipped Spear in the right.
## @usage preload("res://assets/char_nezha.gd").new()

@export var armed := true  ## 自动佩戴火尖枪 / auto-wield the Fire-Tipped Spear

func _define() -> Dictionary:
	## 中文：体型容貌——少年身量、红肚兜、大眼无须
	## English: body & face — boyish build, red belly bib, round eyes, no beard
	return {
		"height": 1.45, "bulk": 0.90, "shoulder_w": 0.92, "head_scale": 1.10,
		"skin": Color(0.94, 0.80, 0.68),
		"robe": Color(0.70, 0.14, 0.10), "robe2": Color(0.45, 0.08, 0.06),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.86, 0.67, 0.25),
		"beard": "none", "brow": "thin", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——双丫髻（髻球×2+顶球×2+红绳×2）、
	##      左手乾坤圈（发光金环+柄）、混天绫×2（背后红飘带
	##      薄盒+金缘）、肚兜金边×2。
	## English: signature parts — twin buns (balls + tips + red
	##          cords), the glowing Qiankun ring in the left hand,
	##          Hun Tian ribbons ×2 (thin red boxes with gold hems)
	##          behind the back, belly-bib gold trim ×2.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var hair: Color = C["hair"]
	var red := Color(0.78, 0.13, 0.09)
	var gold := Color(0.88, 0.69, 0.27)
	# —— 双丫髻：髻球 + 顶球 + 红绳环 / twin hair buns with red cords ——
	for side in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.3, Vector3(side * hr * 0.75, hr * 1.35, -hr * 0.1), hair, Vector3(1.0, 0.9, 1.0))
		_sph(r["head"], hr * 0.16, Vector3(side * hr * 0.75, hr * 1.56, -hr * 0.1), hair)
		_torus(r["head"], hr * 0.15, hr * 0.04, Vector3(side * hr * 0.75, hr * 1.2, -hr * 0.1), red, Vector3(90, 0, 0), 0.0, 0.85)
	# —— 乾坤圈：左手发光金环 + 柄 / glowing Qiankun ring in left hand ——
	var ring := _torus(r["hand_l"], 0.085, 0.017, Vector3(0, 0, 0), gold, Vector3(90, 0, 0), 0.95, 0.22)
	ring.material_override = _emissive(Color(1.0, 0.85, 0.4))
	_cyl(r["hand_l"], 0.008, 0.01, 0.03, Vector3(0, -0.085, 0), gold, Vector3.ZERO, 0.9, 0.3, 8)
	# —— 混天绫 ×2：背后红飘带薄盒 + 金缘 / Hun Tian ribbons ×2 ——
	for side in [-1.0, 1.0]:
		var pibo := _pivot(r["chest"], Vector3(side * H * 0.06, H * 0.06, -H * 0.075))
		pibo.rotation_degrees = Vector3(0, 0, side * 10.0)
		if side < 0.0:
			rig["huntian_l"] = pibo
		else:
			rig["huntian_r"] = pibo
		_box(pibo, Vector3(H * 0.045, H * 0.38, 0.005), Vector3(0, -H * 0.19, 0), red, Vector3.ZERO, 0.0, 0.9)
		_box(pibo, Vector3(H * 0.05, H * 0.012, 0.006), Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.8, 0.4)
	# —— 肚兜金边 ×2 / belly-bib gold trim ×2 ——
	_box(r["chest"], Vector3(H * 0.02, H * 0.14, 0.005), Vector3(-H * 0.03, H * 0.01, H * 0.07), gold, Vector3(0, 0, 24), 0.8, 0.4)
	_box(r["chest"], Vector3(H * 0.02, H * 0.14, 0.005), Vector3(H * 0.03, H * 0.01, H * 0.07), gold, Vector3(0, 0, -24), 0.8, 0.4)
	# —— 武器：火尖枪（少年持枪略缩）/ auto-wield the Fire-Tipped Spear ——
	if armed:
		var w := load("res://assets/wp_fire_spear.gd")
		if w:
			var wp: Node3D = w.new()
			wp.scale = Vector3(0.85, 0.85, 0.85)
			weapon_anchor.add_child(wp)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加混天绫轻摆 / base pose plus Hun Tian ribbon sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("huntian_l"):
		rig["huntian_l"].rotation_degrees.z = -10.0 - sin(t * 1.6) * 4.0
		rig["huntian_r"].rotation_degrees.z = 10.0 + sin(t * 1.6 + 0.9) * 4.0

func _emissive(col: Color, energy := 2.2) -> StandardMaterial3D:
	## 中文：发光材质（char_base 无 _glow，本地实现）
	## English: emissive material (local impl; char_base has no _glow)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
