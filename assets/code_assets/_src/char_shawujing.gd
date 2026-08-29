extends "res://assets/char_base.gd"
## @id   char_shawujing
## @name 沙僧 / Sha Wujing
## @category character
## @tags 西游,沙悟净,卷帘大将,深肤色,红发蓬乱,骷髅项链,降妖宝杖
## @desc 沙悟净：深肤红发蓬乱、络腮钢髯、胸前大串骷髅珠项链、深褐直裰，手持降妖宝杖。Sha Wujing: deep skin with wild red hair, bristly beard, the big skull-bead necklace on his chest, dark brown robe, wielding the Demon-Subduing Staff.
## @usage preload("res://assets/char_shawujing.gd").new()

@export var armed := true  ## 自动佩戴降妖宝杖 / auto-wield the Demon-Subduing Staff

func _define() -> Dictionary:
	## 中文：体型容貌——深肤色、红棕发、络腮钢髯、深褐直裰
	## English: body & face — deep skin tone, red-brown hair, bristly
	##          beard, dark brown robe
	return {
		"height": 1.92, "bulk": 1.08, "shoulder_w": 1.05, "head_scale": 1.04,
		"skin": Color(0.62, 0.45, 0.33),
		"robe": Color(0.30, 0.20, 0.13), "robe2": Color(0.17, 0.11, 0.07),
		"armor_on": false,
		"hair": Color(0.45, 0.17, 0.11),
		"belt_metal": Color(0.62, 0.45, 0.24),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——蓬乱短发簇×10（高低错落）、大串珠项链
	##      （绳环+9 骷髅珠）、腰绳与垂穗、护腕×2。
	## English: signature parts — 10 wild hair tufts at jittered
	##          heights, big bead necklace (rope arc + 9 skull beads),
	##          waist rope with tassels, wrist wraps ×2.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var hair: Color = C["hair"]
	# —— 蓬乱短发簇 ×10 / wild hair tufts ×10 ——
	for i in range(10):
		var a := TAU * i / 10.0 + 0.2
		var jitter: float = 0.82 + 0.25 * abs(sin(i * 2.4))
		var tr: float = hr * (0.85 + 0.12 * abs(cos(i * 1.7)))
		_sph(r["head"], hr * 0.16,
			Vector3(cos(a) * tr, hr * (1.15 + 0.18 * jitter), -hr * 0.15 + sin(a) * tr * 0.7),
			hair, Vector3(1.0, jitter, 1.0))
	# —— 大串珠项链（骷髅珠）/ big skull-bead necklace ——
	_torus(r["chest"], H * 0.07, 0.005, Vector3(0, H * 0.045, H * 0.01), Color(0.25, 0.16, 0.1), Vector3(62, 0, 0), 0.0, 0.95)
	for i in range(9):
		var u := PI * (i + 0.5) / 9.0
		_sph(r["chest"], H * 0.015,
			Vector3(cos(u) * H * 0.062, H * 0.042 - sin(u) * H * 0.055, H * 0.05 + (1.0 - cos(u)) * H * 0.022),
			Color(0.88, 0.84, 0.76), Vector3(0.9, 1.12, 0.8), 0.0, 0.6)
	# —— 腰绳与垂穗 / waist rope with tassels ——
	_torus(r["hips"], H * 0.092 * B, H * 0.014, Vector3(0, -H * 0.02, 0), Color(0.35, 0.22, 0.12), Vector3.ZERO, 0.0, 0.95)
	_cap(r["hips"], H * 0.007, H * 0.1, Vector3(-H * 0.018, -H * 0.06, H * 0.06), Color(0.62, 0.45, 0.24), Vector3(6, 0, 0), 0.0, 0.7, 5)
	_cap(r["hips"], H * 0.007, H * 0.09, Vector3(H * 0.018, -H * 0.06, H * 0.06), Color(0.62, 0.45, 0.24), Vector3(6, 0, -6), 0.0, 0.7, 5)
	# —— 护腕 ×2 / wrist wraps ×2 ——
	_cyl(r["elbow_l"], H * 0.027, H * 0.025, H * 0.035, Vector3(0, -H * 0.135, 0), C["robe2"])
	_cyl(r["elbow_r"], H * 0.027, H * 0.025, H * 0.035, Vector3(0, -H * 0.135, 0), C["robe2"])
	# —— 武器：降妖宝杖 / auto-wield the Demon-Subduing Staff ——
	if armed:
		var w := load("res://assets/wp_monk_staff.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
