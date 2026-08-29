extends "res://assets/char_base.gd"
## @id   char_caopi
## @name 曹丕 / Cao Pi
## @category character
## @tags 三国,曹魏,文帝,七步成诗,龙纹锦袍,长剑
## @desc 魏文帝：俊朗青年帝王，玄黑锦袍上金线蟠龙，御剑而立。Emperor Wen of Wei: a handsome young sovereign in a black brocade robe with a gold coiled dragon, sword at the ready.
## @usage preload("res://assets/char_caopi.gd").new()

@export var armed := true  ## 自动佩戴长剑 / auto-wield the straight sword

func _define() -> Dictionary:
	## 中文：体型容貌——俊朗挺拔、玄黑锦袍、束冠
	## English: body & face — handsome and slender, black brocade, crown
	return {
		"height": 1.83, "bulk": 0.92, "shoulder_w": 1.0, "head_scale": 0.98,
		"skin": Color(0.93, 0.79, 0.65),
		"robe": Color(0.15, 0.13, 0.20), "robe2": Color(0.08, 0.07, 0.12),
		"armor_on": false,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.84, 0.68, 0.28),
		"beard": "short", "brow": "thin", "eye": "phoenix",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——胸前金线蟠龙（三折龙身+龙首+龙爪）、
	##      领口金缘、玉带板×4、绛红佩绶流苏、冠上金梁、翻缘袖口×2；
	##      剪影为玄袍金龙的俊朗帝王。
	## English: signature parts — gold coiled dragon on the chest (three
	##          bends, head and claws), gold collar trim, jade belt
	##          tablets x4, crimson ceremonial ribbon with tassel, crown
	##          gold beam, folded cuffs x2; silhouette: the dragon-robed
	##          young emperor.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.86, 0.70, 0.28)
	var crimson := Color(0.42, 0.12, 0.14)
	# —— 金线蟠龙：三折龙身 / gold coiled dragon, three bends ——
	_box(r["chest"], Vector3(H * 0.075, H * 0.009, H * 0.006), Vector3(-H * 0.012, H * 0.088, H * 0.068), gold, Vector3(0, 0, 18), 0.8, 0.35)
	_box(r["chest"], Vector3(H * 0.060, H * 0.009, H * 0.006), Vector3(-H * 0.030, H * 0.062, H * 0.070), gold, Vector3(0, 0, -32), 0.8, 0.35)
	_box(r["chest"], Vector3(H * 0.065, H * 0.009, H * 0.006), Vector3(-H * 0.008, H * 0.038, H * 0.072), gold, Vector3(0, 0, 28), 0.8, 0.35)
	# —— 龙首与龙爪 / dragon head and claws ——
	_sph(r["chest"], H * 0.011, Vector3(H * 0.038, H * 0.090, H * 0.070), gold, Vector3.ONE, 0.85, 0.3)
	_box(r["chest"], Vector3(H * 0.016, H * 0.007, H * 0.005), Vector3(H * 0.050, H * 0.084, H * 0.070), gold, Vector3(0, 0, -20), 0.85, 0.3)
	_box(r["chest"], Vector3(H * 0.012, H * 0.006, H * 0.005), Vector3(H * 0.020, H * 0.052, H * 0.072), gold, Vector3(0, 0, 40), 0.85, 0.3)
	# —— 领口金缘 / gold collar trim ——
	_box(r["chest"], Vector3(H * 0.11, H * 0.012, H * 0.012), Vector3(0, H * 0.088, H * 0.050), gold, Vector3.ZERO, 0.6, 0.5)
	# —— 玉带板 ×4 / jade belt tablets ——
	for i in range(4):
		var a := (i - 1.5) * 0.30
		var rr := H * 0.082
		_box(r["hips"], Vector3(H * 0.018, H * 0.024, H * 0.008), Vector3(sin(a) * rr, 0, cos(a) * rr), gold, Vector3(0, -a * 30.0, 0), 0.7, 0.4)
	# —— 绛红佩绶与流苏 / crimson ceremonial ribbon with tassel ——
	_box(r["chest"], Vector3(H * 0.018, H * 0.30, H * 0.008), Vector3(0, H * 0.02, H * 0.056), crimson, Vector3(0, 0, 28))
	_cap(r["hips"], H * 0.007, H * 0.07, Vector3(H * 0.052, -H * 0.055, H * 0.068), gold, Vector3(10, 0, 0), 0.0, 0.7, 5)
	# —— 冠上金梁 / crown gold beam ——
	_box(r["head"], Vector3(hr * 1.25, hr * 0.07, hr * 0.10), Vector3(0, hr * 1.48, -hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3)
	# —— 翻缘袖口 ×2 / folded cuffs ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.026, H * 0.04, Vector3(0, -H * 0.135, 0), gold, Vector3.ZERO, 0.4, 0.55)
	_cyl(r["elbow_r"], H * 0.024, H * 0.026, H * 0.04, Vector3(0, -H * 0.135, 0), gold, Vector3.ZERO, 0.4, 0.55)
	# —— 武器：长剑 / auto-wield the straight sword ——
	if armed:
		var w := load("res://assets/wp_straight_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
