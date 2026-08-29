extends "res://assets/char_base.gd"
## @id   char_lvbu
## @name 吕布 / Lü Bu
## @category character
## @tags 三国,无双,猛将,方天画戟,雉鸡翎,紫金甲
## @desc 三国第一猛将：身高马大、头戴雉鸡翎金冠、紫金铠甲、深紫披风，手持方天画戟。The peerless warrior: towering build, pheasant-feather golden crown, purple-gold armor, deep purple cape and the Sky Piercer halberd.
## @usage preload("res://assets/char_lvbu.gd").new()

@export var armed := true  ## 自动佩戴方天画戟 / auto-wield the Sky Piercer halberd

func _define() -> Dictionary:
	## 中文：体型容貌——身高马大、紫金甲、披风、翎子金冠
	## English: body & face — towering, purple-gold armor, cape, feathered crown
	return {
		"height": 2.00, "bulk": 1.15, "shoulder_w": 1.18, "head_scale": 1.03,
		"skin": Color(0.88, 0.68, 0.53),
		"robe": Color(0.30, 0.12, 0.28), "robe2": Color(0.16, 0.05, 0.15),
		"armor": Color(0.45, 0.22, 0.42), "metal": 0.85,
		"hair": Color(0.07, 0.05, 0.04),
		"belt_metal": Color(0.88, 0.72, 0.30),
		"beard": "short", "brow": "angled", "eye": "narrow",
		"headwear": "feather", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——紫金冠箍金珠、兽面吞头肩、披风肩扣、
	##      胸甲金线护心镜、狮蛮腰带金牌、护臂胫甲；剪影为最高大
	##      的双翎金冠猛将。
	## English: signature parts — gold crown band with orb, beast pauldrons,
	##          cape clasps, chest gold lines with heart mirror, girdle with
	##          gold tablets, vambraces and greaves; silhouette: the tallest
	##          warrior with twin feathers and a halberd.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.88, 0.72, 0.30)
	var armor: Color = C["armor"]
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 紫金冠箍与冠顶金珠 / gold crown band + top orb ——
	_cyl(r["head"], hr * 1.00, hr * 1.05, hr * 0.15, Vector3(0, hr * 1.08, 0), gold, Vector3.ZERO, 0.9, 0.28, 14)
	_sph(r["head"], hr * 0.10, Vector3(0, hr * 1.30, 0), gold, Vector3.ONE, 0.9, 0.25)
	# —— 兽面吞头肩 ×2（含金眼獠牙）/ beast-head pauldrons ——
	for side in [-1.0, 1.0]:
		_sph(r["chest"], H * 0.046 * B, Vector3(side * sh_x, H * 0.075, 0), armor, Vector3(1.15, 0.85, 1.15), 0.85, 0.4)
		_sph(r["chest"], H * 0.010, Vector3(side * sh_x, H * 0.088, H * 0.040), gold, Vector3.ONE, 0.9, 0.25)
		_cap(r["chest"], H * 0.006, H * 0.030, Vector3(side * sh_x, H * 0.050, H * 0.040), gold, Vector3(-30, 0, 0))
	# —— 披风肩扣 ×2 / cape clasps ——
	_sph(r["chest"], H * 0.013, Vector3(-sh_x * 0.72, H * 0.065, -H * 0.030), gold, Vector3.ONE, 0.9, 0.25)
	_sph(r["chest"], H * 0.013, Vector3(sh_x * 0.72, H * 0.065, -H * 0.030), gold, Vector3.ONE, 0.9, 0.25)
	# —— 胸甲金线 ×3 + 护心镜 / chest gold lines + heart mirror ——
	for i in range(3):
		var yy := H * (0.090 - i * 0.038)
		_box(r["chest"], Vector3(H * 0.10, H * 0.012, H * 0.008), Vector3(0, yy, H * 0.075), gold, Vector3.ZERO, 0.8, 0.4)
	_cyl(r["chest"], H * 0.028, H * 0.028, H * 0.012, Vector3(0, H * 0.045, H * 0.082), gold, Vector3(90, 0, 0), 0.9, 0.22, 12)
	# —— 狮蛮宝带：宽腰带 + 金牌 ×3 / wide girdle with gold tablets ——
	_box(r["hips"], Vector3(H * 0.185 * B, H * 0.045, H * 0.016), Vector3(0, 0, H * 0.070), C["robe2"], Vector3.ZERO, 0.0, 0.85)
	for i in range(3):
		var px := (i - 1) * H * 0.055
		_box(r["hips"], Vector3(H * 0.030, H * 0.030, H * 0.006), Vector3(px, 0, H * 0.078), gold, Vector3.ZERO, 0.9, 0.3)
	# —— 护臂 ×2 / vambraces ——
	_cyl(r["arm_l"], H * 0.028, H * 0.026, H * 0.11, Vector3(0, -H * 0.085, 0), armor, Vector3.ZERO, 0.85, 0.4)
	_cyl(r["arm_r"], H * 0.028, H * 0.026, H * 0.11, Vector3(0, -H * 0.085, 0), armor, Vector3.ZERO, 0.85, 0.4)
	# —— 胫甲 ×2 / greaves ——
	for sfx in ["l", "r"]:
		_box(r["knee_" + sfx], Vector3(H * 0.055, H * 0.16, H * 0.028), Vector3(0, -H * 0.08, H * 0.030), armor, Vector3.ZERO, 0.85, 0.4)
	# —— 武器：方天画戟 / auto-wield the halberd ——
	if armed:
		var w := load("res://assets/wp_fangtian_halberd.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
