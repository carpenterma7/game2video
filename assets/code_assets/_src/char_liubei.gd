extends "res://assets/char_base.gd"
## @id   char_liubei
## @name 刘备 / Liu Bei
## @category character
## @tags 三国,蜀汉,君主,仁德,双股剑,白袍
## @desc 蜀汉昭烈帝：面如冠玉、大耳垂肩、双手过膝，束发金冠、白袍玉带，双手各持一股剑。Jade-faced founder of Shu Han with huge drooping ears and arms past his knees, gold topknot crown, white robe and twin swords.
## @usage preload("res://assets/char_liubei.gd").new()

@export var armed := true  ## 自动佩戴双股剑 / auto-wield the twin swords

func _define() -> Dictionary:
	## 中文：体型容貌——面白耳大臂长、儒雅仁君
	## English: body & face — fair skin, huge ears, long arms, gentle lord
	return {
		"height": 1.84, "bulk": 1.0, "shoulder_w": 1.04, "head_scale": 1.02,
		"skin": Color(0.93, 0.80, 0.66),
		"robe": Color(0.84, 0.81, 0.73), "robe2": Color(0.36, 0.28, 0.20),
		"armor_on": false,
		"hair": Color(0.10, 0.07, 0.05),
		"belt_metal": Color(0.82, 0.66, 0.26),
		"beard": "short", "brow": "thin", "eye": "normal",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——大耳垂肩、束发金冠、双手过膝（肘腕枢轴下移）、
	##      垂地大袖与腰间玉佩；剪影特征为金冠白袍双剑长袖。
	## English: signature parts — huge drooping ears, gold hair crown,
	##          arms past knees (elbow/wrist pivots lowered), wide hanging
	##          sleeves and jade pendant; silhouette: gold crown, white robe,
	##          twin swords, long sleeves.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.85, 0.68, 0.22)
	var jade := Color(0.55, 0.75, 0.62)
	var sleeve: Color = C["robe"]
	# —— 大耳垂肩 ×2 / huge drooping ears ——
	_sph(r["head"], hr * 0.30, Vector3(-hr * 1.05, hr * 0.72, 0), C["skin"], Vector3(0.5, 1.4, 0.75))
	_sph(r["head"], hr * 0.30, Vector3(hr * 1.05, hr * 0.72, 0), C["skin"], Vector3(0.5, 1.4, 0.75))
	# —— 束发金冠：金箍 + 发髻 + 金簪 / gold crown band + topknot + gold pin ——
	_cyl(r["head"], hr * 0.99, hr * 1.04, hr * 0.16, Vector3(0, hr * 1.10, 0), gold, Vector3.ZERO, 0.85, 0.30, 14)
	_sph(r["head"], hr * 0.33, Vector3(0, hr * 1.36, -hr * 0.06), C["hair"])
	_cyl(r["head"], hr * 0.018, hr * 0.018, hr * 1.5, Vector3(0, hr * 1.36, hr * 0.02), gold, Vector3(0, 0, 90), 0.9, 0.3, 6)
	# —— 双手过膝：肘/腕枢轴下移 + 上臂衔接段 / arms past knees ——
	for sfx in ["l", "r"]:
		r["elbow_" + sfx].position.y -= H * 0.050
		r["hand_" + sfx].position.y -= H * 0.045
		_cap(r["arm_" + sfx], H * 0.026, H * 0.10, Vector3(0, -H * 0.185, 0), sleeve)
		# 垂地大袖 / wide sleeve hanging past the hand
		_cap(r["hand_" + sfx], H * 0.030, H * 0.075, Vector3(0, -H * 0.045, 0), sleeve)
	# —— 腰间玉佩绶带 / jade pendant on silk cord ——
	_cyl(r["hips"], H * 0.004, H * 0.004, H * 0.07, Vector3(H * 0.06, -H * 0.02, H * 0.09), jade, Vector3(0, 0, 18), 0.0, 0.5, 6)
	_sph(r["hips"], H * 0.016, Vector3(H * 0.075, -H * 0.055, H * 0.095), jade, Vector3.ONE, 0.1, 0.35)
	# —— 金色衣领缘 / gold collar trim ——
	_box(r["chest"], Vector3(H * 0.11, H * 0.012, H * 0.012), Vector3(0, H * 0.085, H * 0.048), gold, Vector3.ZERO, 0.6, 0.5)
	# —— 天子冕旒珠帘：帝王专属剪影（昭烈帝称帝后的礼冠）——
	#    imperial mianliu bead curtain — the emperor's crown silhouette
	_mianliu(r)
	# —— 武器：双股剑双手各一 / twin swords, one in each hand ——
	if armed:
		var w := load("res://assets/wp_dual_swords.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
			var wp2: Node3D = w.new()
			weapon_anchor_l.add_child(wp2)
