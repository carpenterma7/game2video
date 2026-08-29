extends "res://assets/char_base.gd"
## @id   char_yinjiao
## @name 银角大王 / Silver Horn King
## @category character
## @tags 西游,银角大王,平顶山,莲花洞,银角,紫金红葫芦,妖王
## @desc 平顶山银角大王：头顶银色弯角、面色银灰、络腮钢髯、身披狰狞白银甲胄、腰挂紫金红葫芦，凶悍威猛。The Silver Horn King of Lotus Cave: curved silver horns, pale silver-gray face, bristly beard, fierce silver armor, the purple-gold gourd hanging at his hip.
## @usage preload("res://assets/char_yinjiao.gd").new()

@export var armed := true  ## 腰挂紫金红葫芦 / purple-gold gourd at the hip

func _define() -> Dictionary:
	## 中文：体型容貌——魁伟妖王、银灰面色、络腮钢髯、银甲蓝袍
	## English: body & face — burly demon king, silver-gray skin,
	##          bristly beard, silver armor over dark-blue robe
	return {
		"height": 1.90, "bulk": 1.18, "shoulder_w": 1.10, "head_scale": 1.04,
		"skin": Color(0.74, 0.74, 0.76),
		"robe": Color(0.10, 0.13, 0.22), "robe2": Color(0.06, 0.07, 0.13),
		"armor": Color(0.66, 0.68, 0.72), "metal": 0.9,
		"armor_on": true,
		"hair": Color(0.10, 0.10, 0.12),
		"belt_metal": Color(0.78, 0.80, 0.84),
		"beard": "bristly", "brow": "angled", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——银色弯角×2（角根粗段+弯尖）、肩甲尖刺×2、
	##      铠甲腰裙（叠片×4）、护腕×2、面颊战纹×2、
	##      腰间红绦系挂紫金红葫芦。
	## English: signature parts — curved silver horns ×2 (thick
	##          base + curved tip), pauldron spikes ×2, armor
	##          skirt (4 layered strips), bracers ×2, cheek war
	##          stripes ×2, red cord with the purple-gold gourd
	##          hanging at the hip.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var horn := Color(0.80, 0.82, 0.86)
	# ===== 银色弯角 ×2 / curved silver horns ×2 =====
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * hr * 0.50, hr * 1.40, -hr * 0.06)
		_cyl(r["head"], hr * 0.07, hr * 0.13, hr * 0.72,
			base + Vector3(side * hr * 0.16, hr * 0.28, 0), horn, Vector3(6, 0, side * -34.0), 0.9, 0.28, 8)
		_cap(r["head"], hr * 0.065, hr * 0.80,
			base + Vector3(side * hr * 0.46, hr * 0.72, hr * 0.02), horn, Vector3(4, 0, side * -64.0), 0.9, 0.28, 8)
	# ===== 肩甲尖刺 ×2 / pauldron spikes ×2 =====
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	for side: float in [-1.0, 1.0]:
		_cyl(r["chest"], 0.0, hr * 0.09, hr * 0.34,
			Vector3(side * sh_x, H * 0.115, 0), horn, Vector3(0, 0, side * -18.0), 0.9, 0.28, 6)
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
			Vector3(side * hr * 0.55, hr * 0.60, hr * 0.72), Color(0.10, 0.16, 0.34), Vector3(0, 0, side * -14.0))
	# ===== 腰间红绦 + 紫金红葫芦 / red cord + gourd at the hip =====
	_cap(r["hips"], H * 0.007, H * 0.09, Vector3(H * 0.07, -H * 0.02, H * 0.05), Color(0.60, 0.12, 0.10), Vector3(0, 0, -40), 0.0, 0.9, 4)
	if armed:
		var w := load("res://assets/wp_purple_gourd.gd")
		if w:
			var g: Node3D = w.new()
			g.position = Vector3(H * 0.105, -H * 0.05, H * 0.055)
			g.rotation_degrees = Vector3(0, 0, -72.0)
			r["hips"].add_child(g)
