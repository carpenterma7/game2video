extends "res://assets/char_base.gd"
## @id   char_guanyin
## @name 观音菩萨 / Guanyin Bodhisattva
## @category character
## @tags 西游,观音,菩萨,白袍,璎珞,宝冠,杨柳玉净瓶,背光
## @desc 大慈大悲观世音菩萨：白袍曳地、胸前璎珞珠串、肩披白纱、头戴化佛宝冠、肤白慈眉，手持杨柳玉净瓶，身后浅金大扁背光。Guanyin of Great Mercy: flowing white robe, beaded yingluo necklace, white shoulder veil, mini-Buddha jeweled crown, fair skin and kind brows, willow vase in hand, pale-gold flat halo behind.
## @usage preload("res://assets/char_guanyin.gd").new()

@export var armed := true  ## 手持杨柳玉净瓶 / auto-wield the willow vase

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、肤白如玉、细眉慈目、白袍曳地
	## English: body & face — female figure, jade-white skin, kind
	##          thin brows, floor-length white robe
	return {
		"height": 1.66, "bulk": 0.78, "shoulder_w": 0.88, "head_scale": 0.98,
		"skin": Color(0.95, 0.87, 0.78),
		"robe": Color(0.93, 0.91, 0.86), "robe2": Color(0.76, 0.74, 0.70),
		"armor_on": false,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.86, 0.68, 0.28),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——化佛宝冠（金冠带+三峰+冠中化佛）、胸前
	##      璎珞（双股金珠链+玉坠）、肩披白纱（左右垂纱+背覆纱）、
	##      曳地长裙金缘、耳坠红珠、身后浅金大扁背光与环绕光点。
	## English: signature parts — jeweled crown (gold band + three
	##          peaks + seated mini Buddha), chest yingluo (double
	##          gold bead strands + jade pendant), white shoulder
	##          veil (two drapes + back panel), floor skirt with
	##          gold hem, red-pearl earrings, pale-gold flat halo
	##          with orbiting light dots.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.68, 0.28)
	var white: Color = C["robe"]
	# ===== 化佛宝冠：金冠带 + 三峰 + 冠中化佛 / jeweled crown =====
	_torus(r["head"], hr * 0.92, hr * 0.06, Vector3(0, hr * 1.06, 0), gold, Vector3.ZERO, 0.9, 0.3)
	_box(r["head"], Vector3(hr * 0.17, hr * 0.44, hr * 0.05), Vector3(0, hr * 1.40, -hr * 0.04), gold, Vector3.ZERO, 0.9, 0.3)
	for side: float in [-1.0, 1.0]:
		_box(r["head"], Vector3(hr * 0.12, hr * 0.32, hr * 0.05),
			Vector3(side * hr * 0.30, hr * 1.34, -hr * 0.04), gold, Vector3(0, 0, side * -10.0), 0.9, 0.3)
	# 冠中化佛（小金佛）/ mini Buddha seated in the crown
	_sph(r["head"], hr * 0.08, Vector3(0, hr * 1.36, hr * 0.04), Color(0.88, 0.72, 0.38), Vector3.ONE, 0.9, 0.3)
	# ===== 胸前璎珞：双股金珠链 + 玉坠 / yingluo double strands + jade =====
	for i in range(9):
		var u := PI * i / 8.0
		_sph(r["chest"], H * 0.0095,
			Vector3(cos(u) * H * 0.058, H * 0.052 - sin(u) * H * 0.048, H * 0.052 + (1.0 - cos(u)) * H * 0.016),
			Color(0.88, 0.72, 0.34), Vector3.ONE, 0.9, 0.3)
		_sph(r["chest"], H * 0.0080,
			Vector3(cos(u) * H * 0.040, H * 0.048 - sin(u) * H * 0.036, H * 0.056 + (1.0 - cos(u)) * H * 0.012),
			Color(0.90, 0.78, 0.42), Vector3.ONE, 0.9, 0.3)
	_sph(r["chest"], H * 0.016, Vector3(0, -H * 0.006, H * 0.062), Color(0.45, 0.62, 0.55), Vector3.ONE, 0.2, 0.4)
	# ===== 肩披白纱：左右垂纱 + 背覆纱 / white shoulder veil =====
	for side: float in [-1.0, 1.0]:
		_box(r["chest"], Vector3(H * 0.052, H * 0.30, H * 0.006),
			Vector3(side * H * 0.088, H * 0.12, -H * 0.008), white, Vector3(0, 0, side * 4.0))
		_box(r["chest"], Vector3(H * 0.058, H * 0.012, H * 0.007),
			Vector3(side * H * 0.088, -H * 0.028, -H * 0.008), gold, Vector3.ZERO, 0.6, 0.5)
	_box(r["chest"], Vector3(H * 0.22, H * 0.34, H * 0.006), Vector3(0, -H * 0.02, -H * 0.055), white, Vector3(4, 0, 0))
	# ===== 曳地长裙 + 金缘 / floor-length skirt + gold hem =====
	r["skirt"].scale.y = 1.8
	var hem := _cyl(r["hips"], H * 0.062, H * 0.068, H * 0.05, Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.82
	# ===== 耳坠：金环 + 红珠 / gold-ring red-pearl earrings =====
	for side: float in [-1.0, 1.0]:
		_torus(r["head"], hr * 0.06, hr * 0.016, Vector3(side * hr * 0.95, hr * 0.76, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		_sph(r["head"], hr * 0.05, Vector3(side * hr * 0.95, hr * 0.62, 0), Color(0.72, 0.18, 0.22), Vector3.ONE, 0.1, 0.4)
	# ===== 身后浅金大扁背光 + 环绕光点 / pale-gold flat halo + dots =====
	var halo := _torus(r["spine"], H * 0.33, H * 0.012, Vector3(0, H * 0.40, -H * 0.09), Color(1.0, 0.93, 0.74), Vector3(90, 0, 0), 0.0, 0.5)
	halo.material_override = _emissive(Color(1.0, 0.92, 0.70), 1.6)
	r["halo"] = halo
	for i in range(6):
		var a: float = i * TAU / 6.0
		var dot := _sph(r["spine"], H * 0.011,
			Vector3(sin(a) * H * 0.36, H * 0.40 + cos(a) * H * 0.40, -H * 0.10), Color(1.0, 0.95, 0.78))
		dot.material_override = _emissive(Color(1.0, 0.95, 0.75), 2.0)
	# ===== 手持杨柳玉净瓶 / auto-wield the willow vase =====
	if armed:
		var w := load("res://assets/wp_vase_willow.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)

func _emissive(col: Color, energy := 2.2) -> StandardMaterial3D:
	## 中文：发光材质（char_base 无 _glow，本地实现）
	## English: emissive material (local impl; char_base has no _glow)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加背光呼吸 / base pose plus halo breathing
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("halo"):
		var k: float = 1.0 + sin(t * 1.3) * 0.04
		rig["halo"].scale = Vector3(k, 1.0, k)
