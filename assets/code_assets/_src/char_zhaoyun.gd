extends "res://assets/char_base.gd"
## @id   char_zhaoyun
## @name 赵云 / Zhao Yun
## @category character
## @tags 三国,蜀汉,五虎将,白马银枪,常山赵子龙
## @desc 蜀汉常山赵子龙：白马银枪、亮银铠甲、盔插白翎、剑眉朗目、年轻无须。The young hero of Changshan: bright silver armor, white robe, white plumes on his helm, angled brows and no beard, wielding the Silver Spear.
## @usage preload("res://assets/char_zhaoyun.gd").new()

@export var armed := true  ## 自动佩戴龙胆亮银枪 / auto-wield the Silver Spear

func _define() -> Dictionary:
	## 中文：体型容貌——亮银甲白袍、剑眉俊朗、无须
	## English: body & face — bright silver armor, white robe, angled brows, no beard
	return {
		"height": 1.88, "bulk": 1.02, "shoulder_w": 1.06, "head_scale": 1.0,
		"skin": Color(0.90, 0.75, 0.62),
		"robe": Color(0.88, 0.90, 0.93), "robe2": Color(0.66, 0.69, 0.75),
		"armor": Color(0.75, 0.77, 0.80), "metal": 0.85,
		"hair": Color(0.10, 0.08, 0.06),
		"belt_metal": Color(0.80, 0.82, 0.86),
		"beard": "none", "brow": "angled", "eye": "normal",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——盔侧白翎 ×2、兽吞银肩、护心镜金环、
	##      胸甲金线、束甲绦、护臂胫甲与白袍缘边；剪影为通体
	##      银白、盔带白翎的年轻枪将。
	## English: signature parts — twin white plumes, beast-head silver
	##          pauldrons, heart mirror with gold ring, chest gold lines,
	##          armor girdle, vambraces, greaves and robe hem; silhouette:
	##          an all-silver young general with white plumes.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.80, 0.62, 0.24)
	var silver: Color = C["armor"]
	var white: Color = C["robe"]
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 盔侧白翎 ×2 / twin white plumes ——
	for side in [-1.0, 1.0]:
		var plume := _pivot(r["head"], Vector3(side * hr * 0.45, hr * 1.25, -hr * 0.25))
		plume.rotation_degrees = Vector3(-18, 0, side * 24)
		_cap(plume, hr * 0.045, hr * 2.4, Vector3(0, hr * 1.2, 0), white, Vector3.ZERO, 0.0, 0.85)
	# —— 兽吞银肩 ×2 / beast-head silver pauldrons ——
	for side in [-1.0, 1.0]:
		_sph(r["chest"], H * 0.043 * B, Vector3(side * sh_x, H * 0.075, 0), silver, Vector3(1.15, 0.85, 1.15), 0.85, 0.35)
		_sph(r["chest"], H * 0.010, Vector3(side * sh_x, H * 0.086, H * 0.038), gold, Vector3.ONE, 0.9, 0.25)
	# —— 护心镜 + 金环 / heart mirror with gold ring ——
	_cyl(r["chest"], H * 0.026, H * 0.026, H * 0.012, Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.22, 12)
	_torus(r["chest"], H * 0.026, H * 0.007, Vector3(0, H * 0.045, H * 0.080), gold, Vector3(90, 0, 0), 0.9, 0.3)
	# —— 胸甲金线 ×2 / chest gold lines ——
	_box(r["chest"], Vector3(H * 0.024, H * 0.22, H * 0.008), Vector3(-H * 0.030, H * 0.02, H * 0.070), gold, Vector3(0, 0, -18), 0.8, 0.4)
	_box(r["chest"], Vector3(H * 0.024, H * 0.22, H * 0.008), Vector3(H * 0.030, H * 0.02, H * 0.070), gold, Vector3(0, 0, 18), 0.8, 0.4)
	# —— 束甲绦：宽腰带 + 金扣 / armor girdle with gold buckle ——
	_box(r["hips"], Vector3(H * 0.175 * B, H * 0.040, H * 0.016), Vector3(0, 0, H * 0.068), C["robe2"], Vector3.ZERO, 0.0, 0.85)
	_sph(r["hips"], H * 0.013, Vector3(0, 0, H * 0.076), gold, Vector3.ONE, 0.9, 0.25)
	# —— 护臂 ×2 / vambraces ——
	_cyl(r["arm_l"], H * 0.027, H * 0.025, H * 0.10, Vector3(0, -H * 0.085, 0), silver, Vector3.ZERO, 0.85, 0.35)
	_cyl(r["arm_r"], H * 0.027, H * 0.025, H * 0.10, Vector3(0, -H * 0.085, 0), silver, Vector3.ZERO, 0.85, 0.35)
	# —— 胫甲 ×2 / greaves ——
	for sfx in ["l", "r"]:
		_box(r["knee_" + sfx], Vector3(H * 0.055, H * 0.16, H * 0.028), Vector3(0, -H * 0.08, H * 0.030), silver, Vector3.ZERO, 0.85, 0.35)
	# —— 白袍下摆缘边 / white robe hem ——
	_cyl(r["hips"], H * 0.083 * B, H * 0.088 * B, H * 0.05, Vector3(0, -H * 0.37, 0), C["robe2"], Vector3.ZERO, 0.0, 0.85, 14)
	# —— 白袍大披风：白马银枪将的飘逸剪影 / white big cape — the dashing silhouette
	_big_cape(r, C["robe"])
	# —— 武器：龙胆亮银枪 / auto-wield the silver spear ——
	if armed:
		var w := load("res://assets/wp_silver_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
