extends "res://assets/char_base.gd"
## @id   char_dragonking
## @name 东海龙王敖广 / Ao Guang, Dragon King of the East Sea
## @category character
## @tags 西游,龙王,敖广,东海,龙角,龙须,青金龙袍,笏板
## @desc 东海龙王敖广：头顶分叉鹿角、腮垂龙须、身着青金龙袍覆鳞纹、手持象牙笏板，威严水君。Ao Guang of the East Sea: branching antler horns, drooping dragon whiskers, teal-gold dragon robe with a scale pattern, ivory court tablet in hand.
## @usage preload("res://assets/char_dragonking.gd").new()

@export var armed := true  ## 手持笏板 / holds the court tablet

func _define() -> Dictionary:
	## 中文：体型容貌——水君身形、青灰肤色、银青须发、青金龙袍
	## English: body & face — sea-lord build, teal-gray skin,
	##          silver-teal hair, teal-gold dragon robe
	return {
		"height": 1.84, "bulk": 1.05, "shoulder_w": 1.02, "head_scale": 1.02,
		"skin": Color(0.62, 0.70, 0.66),
		"robe": Color(0.08, 0.34, 0.40), "robe2": Color(0.05, 0.20, 0.26),
		"armor_on": false,
		"hair": Color(0.72, 0.80, 0.76),
		"belt_metal": Color(0.86, 0.66, 0.24),
		"beard": "droopy", "brow": "thick", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——头顶双鹿角（主枝+上叉+前叉 各侧）、
	##      龙须×2（弯垂长须）、腮须×2、胸前金鳞阵列（错排4行）、
	##      额金冠带+宝珠、手持象牙笏板。
	## English: signature parts — branching antlers ×2 (main beam +
	##          upper fork + front tine on each side), drooping
	##          dragon whiskers ×2, cheek barbels ×2, gold scale
	##          array on the chest (4 staggered rows), gold circlet
	##          with a front gem, ivory tablet in hand.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.84, 0.64, 0.24)
	var antler := Color(0.80, 0.64, 0.28)
	var whisker := Color(0.78, 0.86, 0.80)
	# ===== 头顶双鹿角 / branching antlers =====
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * hr * 0.45, hr * 1.52, -hr * 0.15)
		_cyl(r["head"], hr * 0.045, hr * 0.075, hr * 1.25,
			base + Vector3(side * hr * 0.22, hr * 0.50, -hr * 0.18),
			antler, Vector3(-14, 0, side * -26.0), 0.5, 0.45, 8)
		_cap(r["head"], hr * 0.042, hr * 0.75,
			base + Vector3(side * hr * 0.62, hr * 0.95, -hr * 0.30),
			antler, Vector3(-10, 0, side * -52.0), 0.5, 0.45, 6)
		_cap(r["head"], hr * 0.035, hr * 0.55,
			base + Vector3(side * hr * 0.38, hr * 0.72, hr * 0.05),
			antler, Vector3(-48, 0, side * -30.0), 0.5, 0.45, 6)
	# ===== 龙须×2 + 腮须×2 / dragon whiskers + cheek barbels =====
	for side: float in [-1.0, 1.0]:
		_cap(r["head"], hr * 0.028, hr * 2.0, Vector3(side * hr * 0.55, hr * 0.05, hr * 0.68),
			whisker, Vector3(10, 0, side * -152.0), 0.0, 0.9, 6)
		_cap(r["head"], hr * 0.024, hr * 0.95, Vector3(side * hr * 0.92, hr * 0.28, hr * 0.30),
			whisker, Vector3(8, 0, side * -138.0), 0.0, 0.9, 6)
	# ===== 额金冠带 + 宝珠 / gold circlet + gem =====
	_torus(r["head"], hr * 0.99, hr * 0.045, Vector3(0, hr * 1.12, 0), gold, Vector3.ZERO, 0.9, 0.3)
	_sph(r["head"], hr * 0.08, Vector3(0, hr * 1.14, hr * 0.95), Color(0.90, 0.30, 0.24), Vector3.ONE, 0.2, 0.3)
	# ===== 胸前金鳞阵列（错排 4 行）/ gold scale array, 4 staggered rows =====
	for row in range(4):
		var ry: float = H * 0.075 - row * H * 0.032
		var n := 6 - row
		var off: float = H * 0.012 * float(row % 2)
		for i in range(n):
			var rx: float = (i - (n - 1.0) * 0.5) * H * 0.024 * B + off
			_sph(r["chest"], H * 0.013,
				Vector3(rx, ry, H * 0.058 + row * H * 0.003),
				Color(0.84, 0.64, 0.22), Vector3(1.0, 0.8, 0.4), 0.8, 0.35)
	# ===== 手持象牙笏板 / ivory tablet in the right hand =====
	if armed:
		var hu := _pivot(r["hand_r"], Vector3(0, -H * 0.005, H * 0.01))
		hu.rotation_degrees = Vector3(0, 0, 3)
		r["hu"] = hu
		_box(hu, Vector3(H * 0.034, H * 0.17, H * 0.006), Vector3(0, H * 0.095, 0), Color(0.93, 0.91, 0.84), Vector3.ZERO, 0.1, 0.35)
		_box(hu, Vector3(H * 0.044, H * 0.032, H * 0.006), Vector3(0, H * 0.19, 0), Color(0.93, 0.91, 0.84), Vector3.ZERO, 0.1, 0.35)
