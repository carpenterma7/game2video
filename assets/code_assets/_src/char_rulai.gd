extends "res://assets/char_base.gd"
## @id   char_rulai
## @name 如来佛祖 / Tathagata Buddha
## @category character
## @tags 西游,如来,佛祖,螺发肉髻,大耳垂肩,袈裟,盘坐,莲台,背光
## @desc 西天佛祖如来：金色肤身、头顶螺发肉髻、大耳垂肩、身披金红格纹袈裟、盘坐莲台结定印，身后大背光环绕光点。The Tathagata: golden skin, snail-curl usnisa crown, long drooping earlobes, gold-red grid kasaya, seated in lotus meditation on a lotus throne, grand halo with light dots behind.
## @usage preload("res://assets/char_rulai.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——金色肤身、螺发青黑、盘坐富态
	## English: body & face — golden skin, blue-black snail curls,
	##          broad seated build
	return {
		"height": 1.86, "bulk": 1.08, "shoulder_w": 1.04, "head_scale": 1.04,
		"skin": Color(0.85, 0.68, 0.30),
		"robe": Color(0.66, 0.28, 0.10), "robe2": Color(0.44, 0.17, 0.06),
		"armor_on": false,
		"hair": Color(0.10, 0.11, 0.15),
		"belt_metal": Color(0.86, 0.66, 0.24),
		"beard": "none", "brow": "thin", "eye": "normal",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——头顶螺发阵列+顶上肉髻+眉间白毫、大耳垂肩×2、
	##      胸前金红格纹袈裟+斜披袈裟带、袈裟下摆宽筒遮腿、
	##      莲台（座面+花瓣×8+台座）、身后大背光（双层光环+光点×8）。
	## English: signature parts — snail-curl array + usnisa topknot +
	##          urna dot, long drooping earlobes ×2, gold-red grid
	##          kasaya with diagonal sash, wide kasaya skirt hiding
	##          the legs, lotus throne (seat + 8 petals + pedestal),
	##          grand double-ring halo with 8 light dots.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var skin: Color = C["skin"]
	var curl := Color(0.10, 0.11, 0.15)
	var gold := Color(0.87, 0.67, 0.24)
	# ===== 头顶螺发阵列 / snail-curl array =====
	for row in range(3):
		var elev: float = deg_to_rad(16.0 + row * 26.0)
		var n := 10 - row * 2
		for i in range(n):
			var a: float = i * TAU / n
			var dir := Vector3(cos(a) * cos(elev), sin(elev), sin(a) * cos(elev))
			_sph(r["head"], hr * 0.15, Vector3(0, hr * 0.95, 0) + dir * hr * 0.97, curl, Vector3.ONE, 0.0, 0.6)
	# 顶上肉髻（双层）/ usnisa topknot (two tiers)
	_sph(r["head"], hr * 0.36, Vector3(0, hr * 1.86, -hr * 0.04), curl, Vector3.ONE, 0.0, 0.6)
	_sph(r["head"], hr * 0.22, Vector3(0, hr * 2.14, -hr * 0.04), curl, Vector3.ONE, 0.0, 0.6)
	# 眉间白毫 / urna (white dot between brows)
	_sph(r["head"], hr * 0.05, Vector3(0, hr * 1.12, hr * 0.88), Color(0.98, 0.94, 0.80), Vector3.ONE, 0.0, 0.4)
	# ===== 大耳垂肩 ×2 / long drooping earlobes =====
	for side: float in [-1.0, 1.0]:
		_cap(r["head"], hr * 0.09, hr * 0.62, Vector3(side * hr * 0.92, hr * 0.55, 0), skin, Vector3(4, 0, side * -6.0))
		_sph(r["head"], hr * 0.085, Vector3(side * hr * 0.92, hr * 0.22, 0), skin)
	# ===== 胸前金红格纹袈裟 / gold-red grid kasaya =====
	for k in range(3):
		_box(r["chest"], Vector3(H * 0.16 * B, 0.007, 0.005),
			Vector3(0, H * 0.05 - k * H * 0.05, H * 0.058), gold, Vector3.ZERO, 0.85, 0.4)
	for k in range(4):
		var lx := (-1.5 + k) * H * 0.045 * B
		_box(r["chest"], Vector3(0.007, H * 0.15, 0.005), Vector3(lx, H * 0.012, H * 0.061), gold, Vector3.ZERO, 0.85, 0.4)
	# 斜披袈裟宽带 / diagonal kasaya sash
	_box(r["chest"], Vector3(H * 0.19, H * 0.075, H * 0.012), Vector3(-H * 0.01, H * 0.045, H * 0.05),
		Color(0.85, 0.62, 0.20), Vector3(0, 0, -32), 0.8, 0.45)
	# ===== 袈裟下摆宽筒遮腿 + 金缘 / wide kasaya skirt cone + gold hem =====
	_cyl(r["hips"], H * 0.095 * B, H * 0.165, H * 0.46, Vector3(0, -H * 0.225, 0), C["robe"], Vector3.ZERO, 0.0, 0.9, 14)
	_torus(r["hips"], H * 0.16, H * 0.012, Vector3(0, -H * 0.44, 0), gold, Vector3.ZERO, 0.8, 0.4)
	# ===== 莲台 / lotus throne =====
	var seat := _pivot(r["root"], Vector3(0, H * 0.50, 0))
	r["seat"] = seat
	_cyl(seat, H * 0.10, H * 0.14, H * 0.06, Vector3(0, -H * 0.055, 0), Color(0.72, 0.54, 0.20), Vector3.ZERO, 0.6, 0.5, 12)
	_cyl(seat, H * 0.105, H * 0.115, H * 0.04, Vector3(0, 0.005, 0), Color(0.80, 0.62, 0.24), Vector3.ZERO, 0.6, 0.5, 12)
	for i in range(8):
		var a: float = i * TAU / 8.0
		var petal := _sph(seat, H * 0.052,
			Vector3(sin(a) * H * 0.125, -H * 0.015, cos(a) * H * 0.125),
			Color(0.94, 0.80, 0.86), Vector3(0.85, 1.0, 0.45))
		petal.rotation_degrees = Vector3(-14, rad_to_deg(a), 0)
	# ===== 身后大背光：双层光环 + 光点 / grand double-ring halo + dots =====
	var halo := _torus(r["spine"], H * 0.38, H * 0.014, Vector3(0, H * 0.42, -H * 0.10), Color(1.0, 0.90, 0.62), Vector3(90, 0, 0), 0.0, 0.5)
	halo.material_override = _emissive(Color(1.0, 0.90, 0.60), 1.7)
	r["halo"] = halo
	var halo2 := _torus(r["spine"], H * 0.27, H * 0.010, Vector3(0, H * 0.42, -H * 0.10), Color(1.0, 0.95, 0.75), Vector3(90, 0, 0), 0.0, 0.5)
	halo2.material_override = _emissive(Color(1.0, 0.95, 0.72), 1.3)
	for i in range(8):
		var a: float = i * TAU / 8.0
		var dot := _sph(r["spine"], H * 0.013,
			Vector3(sin(a) * H * 0.40, H * 0.42 + cos(a) * H * 0.44, -H * 0.11), Color(1.0, 0.96, 0.80))
		dot.material_override = _emissive(Color(1.0, 0.96, 0.78), 2.2)

func _pose_idle() -> void:
	## 中文：盘坐入定——双腿盘起、双手腹前结定印、呼吸微动
	## English: lotus meditation — crossed legs, dhyana-mudra hands
	##          in the lap, gentle breathing sway
	var t := Time.get_ticks_msec() * 0.001
	var br := sin(t * 1.2) * 1.8
	_jp("hips", Vector3(-6.0, 0, 0))
	_jp("spine", Vector3(3.0 + br * 0.4, 0, 0))
	_jp("chest", Vector3(2.0 + br * 0.6, 0, 0))
	_jp("neck", Vector3(-4.0, sin(t * 0.4) * 2.5, 0))
	_jp("leg_l", Vector3(-82.0, 16.0, -10.0))
	_jp("leg_r", Vector3(-82.0, -16.0, 10.0))
	_jp("knee_l", Vector3(96.0, 0, 0))
	_jp("knee_r", Vector3(96.0, 0, 0))
	_jp("arm_l", Vector3(-30.0, 0, 16.0))
	_jp("arm_r", Vector3(-30.0, 0, -16.0))
	_jp("elbow_l", Vector3(-60.0, 0, -12.0))
	_jp("elbow_r", Vector3(-60.0, 0, 12.0))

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
		var k: float = 1.0 + sin(t * 1.1) * 0.035
		rig["halo"].scale = Vector3(k, 1.0, k)
