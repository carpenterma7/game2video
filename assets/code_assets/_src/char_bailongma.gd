extends "res://assets/char_base.gd"
## @id   char_bailongma
## @name 白龙马（人形）/ White Dragon Horse (human form)
## @category character
## @tags 西游,小白龙,敖烈,白衣公子,银甲,白马
## @desc 西海龙宫三太子人形：白衣银甲俊朗公子、束发玉冠、无须细眉，可持龙胆亮银枪（默认徒手）。Prince of the West Sea in human form: white-robed silver-armored elegant youth with jade hairpin; may wield the Silver Spear (unarmed by default).
## @usage preload("res://assets/char_bailongma.gd").new()

@export var armed := false  ## 置 true 持龙胆亮银枪（load 守卫）/ set true to wield the Silver Spear (guarded load)

func _define() -> Dictionary:
	## 中文：体型容貌——白衣银甲、发髻玉冠、细眉凤眼
	## English: body & face — white robe with silver armor, hair bun
	##          with jade pin, thin brows and phoenix eyes
	return {
		"height": 1.80, "bulk": 0.92, "shoulder_w": 1.0, "head_scale": 1.0,
		"skin": Color(0.93, 0.80, 0.65),
		"robe": Color(0.92, 0.93, 0.95), "robe2": Color(0.66, 0.70, 0.78),
		"armor": Color(0.78, 0.80, 0.85), "metal": 0.85,
		"armor_on": true,
		"hair": Color(0.06, 0.05, 0.05),
		"belt_metal": Color(0.88, 0.88, 0.92),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——银甲龙纹斜线×2、护心银镜+玉环、
	##      白玉腰带与玉扣、发带、袖口银缘×2、肩银饰×2、裙摆银边。
	## English: signature parts — silver dragon-pattern lines ×2,
	##          heart mirror with jade ring, white jade belt with
	##          buckle, hair ribbon, silver sleeve cuffs ×2, shoulder
	##          ornaments ×2, silver skirt hem.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var silver: Color = C["armor"]
	var jade := Color(0.80, 0.86, 0.82)
	# —— 银甲龙纹斜线 ×2 / silver dragon-pattern lines ×2 ——
	_box(r["chest"], Vector3(H * 0.022, H * 0.2, 0.007), Vector3(-H * 0.035, H * 0.02, H * 0.06), silver, Vector3(0, 0, -20), 0.85, 0.35)
	_box(r["chest"], Vector3(H * 0.022, H * 0.2, 0.007), Vector3(H * 0.035, H * 0.02, H * 0.06), silver, Vector3(0, 0, 20), 0.85, 0.35)
	# —— 护心银镜 + 玉环 / heart mirror with jade ring ——
	_cyl(r["chest"], H * 0.026, H * 0.026, H * 0.012, Vector3(0, H * 0.045, H * 0.075), silver, Vector3(90, 0, 0), 0.9, 0.2, 12)
	_torus(r["chest"], H * 0.026, H * 0.006, Vector3(0, H * 0.045, H * 0.078), jade, Vector3(90, 0, 0), 0.3, 0.4)
	# —— 白玉腰带 + 玉扣 / white jade belt with buckle ——
	_box(r["hips"], Vector3(H * 0.175 * B, H * 0.038, 0.014), Vector3(0, 0, H * 0.07), Color(0.85, 0.86, 0.88), Vector3.ZERO, 0.1, 0.5)
	_sph(r["hips"], H * 0.013, Vector3(0, 0, H * 0.078), jade, Vector3.ONE, 0.2, 0.4)
	# —— 发带（束髻）/ hair ribbon on the bun ——
	_torus(r["head"], hr * 0.32, hr * 0.05, Vector3(0, hr * 1.33, -hr * 0.2), Color(0.92, 0.93, 0.95), Vector3(20, 0, 0), 0.1, 0.6)
	# —— 袖口银缘 ×2 / silver sleeve cuffs ×2 ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.03, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.85, 0.35)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.03, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.85, 0.35)
	# —— 肩银饰 ×2 / shoulder ornaments ×2 ——
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	_sph(r["chest"], H * 0.02, Vector3(-sh_x, H * 0.085, 0), jade, Vector3.ONE, 0.3, 0.4)
	_sph(r["chest"], H * 0.02, Vector3(sh_x, H * 0.085, 0), jade, Vector3.ONE, 0.3, 0.4)
	# —— 裙摆银边 / silver skirt hem ——
	var hem := _cyl(r["hips"], H * 0.084 * B, H * 0.09 * B, H * 0.04, Vector3(0, -H * 0.375, 0), silver, Vector3.ZERO, 0.85, 0.35, 14)
	hem.scale.z = 0.82
	# —— 武器：龙胆亮银枪（load 守卫）/ guarded spear load ——
	if armed:
		var w := load("res://assets/wp_silver_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
