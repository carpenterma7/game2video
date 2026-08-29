extends "res://assets/char_base.gd"
## @id   char_jinjiao
## @name 金角大王 / Golden Horn King
## @category character
## @tags 西游,金角大王,平顶山,莲花洞,金角,紫金铃,妖王
## @desc 平顶山金角大王：头顶金色弯角、面如金纸、身披狰狞黄金甲胄、手擎紫金铃，凶悍威猛。The Golden Horn King of Lotus Cave: curved golden horns, gold-tinted face, fierce golden armor, wielding the purple-gold bells.
## @usage preload("res://assets/char_jinjiao.gd").new()

@export var armed := true  ## 手擎紫金铃 / auto-wield the golden bells

func _define() -> Dictionary:
	## 中文：体型容貌——魁伟妖王、金纸面色、怒眉环眼、金甲红袍
	## English: body & face — burly demon king, gold-tinted skin,
	##          angry brows, gold armor over crimson robe
	return {
		"height": 1.90, "bulk": 1.18, "shoulder_w": 1.10, "head_scale": 1.04,
		"skin": Color(0.80, 0.62, 0.28),
		"robe": Color(0.42, 0.09, 0.08), "robe2": Color(0.24, 0.05, 0.05),
		"armor": Color(0.82, 0.62, 0.20), "metal": 0.85,
		"armor_on": true,
		"hair": Color(0.14, 0.09, 0.05),
		"belt_metal": Color(0.86, 0.66, 0.24),
		"beard": "none", "brow": "angled", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——金色弯角×2（角根粗段+弯尖）、肩甲尖刺×2、
	##      铠甲腰裙（叠片×4）、护腕×2、面颊战纹×2；
	##      手擎紫金铃。
	## English: signature parts — curved golden horns ×2 (thick
	##          base + curved tip), pauldron spikes ×2, armor
	##          skirt (4 layered strips), bracers ×2, cheek war
	##          stripes ×2; auto-wields the purple-gold bells.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var horn := Color(0.88, 0.70, 0.26)
	# ===== 金色弯角 ×2 / curved golden horns ×2 =====
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * hr * 0.50, hr * 1.40, -hr * 0.06)
		_cyl(r["head"], hr * 0.07, hr * 0.13, hr * 0.72,
			base + Vector3(side * hr * 0.16, hr * 0.28, 0), horn, Vector3(6, 0, side * -34.0), 0.9, 0.3, 8)
		_cap(r["head"], hr * 0.065, hr * 0.80,
			base + Vector3(side * hr * 0.46, hr * 0.72, hr * 0.02), horn, Vector3(4, 0, side * -64.0), 0.9, 0.3, 8)
	# ===== 肩甲尖刺 ×2 / pauldron spikes ×2 =====
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	for side: float in [-1.0, 1.0]:
		_cyl(r["chest"], 0.0, hr * 0.09, hr * 0.34,
			Vector3(side * sh_x, H * 0.115, 0), horn, Vector3(0, 0, side * -18.0), 0.9, 0.3, 6)
	# ===== 铠甲腰裙（叠片×4）/ layered armor skirt strips =====
	for i in range(4):
		var a: float = -0.6 + i * 0.4
		_box(r["hips"], Vector3(H * 0.045, H * 0.10, H * 0.008),
			Vector3(sin(a) * H * 0.09 * B, -H * 0.07, cos(a) * H * 0.09 * B),
			C["armor"], Vector3(12, rad_to_deg(-a), 0), float(C["metal"]), 0.4)
	# ===== 护腕 ×2 / bracers ×2 =====
	for side: float in [-1.0, 1.0]:
		var key := "elbow_l" if side < 0.0 else "elbow_r"
		_cyl(r[key], H * 0.026, H * 0.030, H * 0.07, Vector3(0, -H * 0.115, 0), C["armor"], Vector3.ZERO, 0.85, 0.4, 10)
	# ===== 面颊战纹 ×2 / cheek war stripes ×2 =====
	for side: float in [-1.0, 1.0]:
		_box(r["head"], Vector3(hr * 0.02, hr * 0.24, hr * 0.006),
			Vector3(side * hr * 0.55, hr * 0.60, hr * 0.72), Color(0.45, 0.08, 0.06), Vector3(0, 0, side * -14.0))
	# ===== 手擎紫金铃 / auto-wield the golden bells =====
	if armed:
		var w := load("res://assets/wp_golden_bells.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
