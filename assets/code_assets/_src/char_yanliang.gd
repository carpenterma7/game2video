extends "res://assets/char_base.gd"
## @id   char_yanliang
## @name 颜良 / Yan Liang
## @category character
## @tags 三国,河北,袁绍麾下,名将,环眼虬髯,开山大斧
## @desc 河北名将：高大魁梧环眼虬髯，深红战袍黑钢重甲，手持开山大斧威震白马。The famed general of Hebei: tall and hulking with round glaring eyes and bristly beard, crimson robe and black steel armor, wielding the mountain-splitting axe.
## @usage preload("res://assets/char_yanliang.gd").new()

@export var armed := true  ## 自动佩戴开山大斧 / auto-wield the mountain-splitting axe

func _define() -> Dictionary:
	## 中文：体型容貌——高大 bulk1.2、环眼虬髯、深红袍黑钢甲
	## English: body & face — tall hulk bulk 1.2, round glaring eyes, bristly beard, crimson robe and black steel armor
	return {
		"height": 1.95, "bulk": 1.20, "shoulder_w": 1.15, "head_scale": 1.05,
		"skin": Color(0.85, 0.66, 0.52),
		"robe": Color(0.34, 0.10, 0.10), "robe2": Color(0.20, 0.05, 0.05),
		"armor": Color(0.26, 0.25, 0.28), "metal": 0.80,
		"hair": Color(0.04, 0.03, 0.02),
		"belt_metal": Color(0.60, 0.46, 0.24),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——盔顶双缨束（左右各一撮）、肩甲铁环×2、
	##      胸前虎纹横带×2+圆扣、泡钉腰带×5、护腕×2 与腿甲×2；
	##      剪影为红袍巨斧的河北虬髯将。
	## English: signature parts — twin plumes on the helm (left and
	##          right), iron shoulder rings x2, tiger-striped chest
	##          bands x2 with round buckles, studded belt x5, bracers
	##          x2 and greaves x2; silhouette: a crimson-robed Hebei
	##          general with a huge axe.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var iron: Color = C["armor"]
	var brass: Color = C["belt_metal"]
	var crimson: Color = C["robe"]
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 盔顶双缨束 ×2 / twin plumes on the helm ——
	for side: float in [-1.0, 1.0]:
		_cap(r["head"], hr * 0.07, hr * 0.42, Vector3(side * hr * 0.18, hr * 1.62, 0),
			crimson, Vector3(6, 0, side * -14), 0.0, 0.95, 6)
	# —— 肩甲铁环 ×2 / iron shoulder rings ——
	_torus(r["chest"], H * 0.040 * B, H * 0.012, Vector3(-sh_x, H * 0.070, 0), iron, Vector3(0, 90, 12), 0.8, 0.45)
	_torus(r["chest"], H * 0.040 * B, H * 0.012, Vector3(sh_x, H * 0.070, 0), iron, Vector3(0, 90, -12), 0.8, 0.45)
	# —— 胸前虎纹横带 ×2 + 圆扣 / tiger-striped chest bands x2 ——
	for i: int in range(2):
		var yy := H * (0.086 - i * 0.05)
		_box(r["chest"], Vector3(H * 0.12, H * 0.020, H * 0.012),
			Vector3(0, yy, H * 0.058), crimson, Vector3.ZERO, 0.3, 0.6)
		_box(r["chest"], Vector3(H * 0.12, H * 0.008, H * 0.013),
			Vector3(0, yy, H * 0.060), brass, Vector3.ZERO, 0.8, 0.4)
		_sph(r["chest"], H * 0.013, Vector3(0, yy, H * 0.072), brass, Vector3.ONE, 0.85, 0.3)
	# —— 泡钉腰带 ×5 / studded belt x5 ——
	for i: int in range(5):
		var a := (i - 2) * 0.34
		_sph(r["hips"], H * 0.012,
			Vector3(sin(a) * H * 0.088 * B, 0, cos(a) * H * 0.088 * B), brass, Vector3.ONE, 0.9, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.8, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for s: String in ["l", "r"]:
		_box(r["knee_" + s], Vector3(H * 0.055, H * 0.16, H * 0.030),
			Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.8, 0.5)
	# —— 武器：开山大斧 / auto-wield the mountain-splitting axe ——
	if armed:
		var w := load("res://assets/wp_battle_axe.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
