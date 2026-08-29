extends "res://assets/char_base.gd"
## @id   char_weiyan
## @name 魏延 / Wei Yan
## @category character
## @tags 三国,蜀汉,大将,反骨,汉中太守,大环刀
## @desc 蜀汉猛将：面如重枣偏暗、脑后反骨凸起，性矜高而勇猛，手持大环刀。The proud general of Shu: dark jujube-red face with the traitor's bump at the back of his skull, wielding the great ring dao.
## @usage preload("res://assets/char_weiyan.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the great ring dao

func _define() -> Dictionary:
	## 中文：体型容貌——面如重枣偏暗、短须剑眉、脑后反骨、褐袍铜甲
	## English: body & face — dark jujube-red skin, short beard, angled brows, skull bump, brown robe and bronze armor
	return {
		"height": 1.90, "bulk": 1.10, "shoulder_w": 1.08, "head_scale": 1.02,
		"skin": Color(0.52, 0.23, 0.16),
		"robe": Color(0.18, 0.12, 0.09), "robe2": Color(0.10, 0.07, 0.05),
		"armor": Color(0.30, 0.24, 0.16), "metal": 0.70,
		"hair": Color(0.03, 0.02, 0.02),
		"belt_metal": Color(0.62, 0.48, 0.22),
		"beard": "short", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——脑后反骨凸起、深色抹额、胸前十字皮带×2、
	##      泡钉腰带×5、护腕×2 与腿甲×2；剪影为黑塔般持环刀
	##      的猛将，后脑凸起是独有记号。
	## English: signature parts — the skull bump at the back of the head,
	##          dark forehead band, crossed chest straps x2, studded belt
	##          x5, bracers x2 and greaves x2; silhouette: a dark tower
	##          with a ring dao, the skull bump as his unique mark.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var skinc: Color = C["skin"]
	var iron: Color = C["armor"]
	var brass: Color = C["belt_metal"]
	# —— 脑后反骨凸起 / the traitor's bump on the back of the skull ——
	_sph(r["head"], H * 0.062 * 1.02 * 0.20, Vector3(0, H * 0.062 * 1.02 * 0.82, -H * 0.062 * 1.02 * 0.78),
		skinc, Vector3(0.7, 0.85, 1.1))
	# —— 深色抹额 / dark forehead band ——
	_box(r["head"], Vector3(H * 0.135, H * 0.010, H * 0.020),
		Vector3(0, H * 0.069, H * 0.045), Color(0.08, 0.06, 0.05))
	# —— 胸前十字皮带 ×2 / crossed chest straps x2 ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.30, H * 0.012),
		Vector3(0, H * 0.02, H * 0.058), iron, Vector3(0, 0, 24), 0.7, 0.5)
	_box(r["chest"], Vector3(H * 0.030, H * 0.30, H * 0.012),
		Vector3(0, H * 0.02, H * 0.058), iron, Vector3(0, 0, -24), 0.7, 0.5)
	# —— 泡钉腰带 ×5 / studded belt x5 ——
	for i: int in range(5):
		var a := (i - 2) * 0.34
		_sph(r["hips"], H * 0.012,
			Vector3(sin(a) * H * 0.088 * B, 0, cos(a) * H * 0.088 * B), brass, Vector3.ONE, 0.9, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.7, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.7, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for s: String in ["l", "r"]:
		_box(r["knee_" + s], Vector3(H * 0.055, H * 0.16, H * 0.030),
			Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.7, 0.5)
	# —— 武器：大环刀 / auto-wield the great ring dao ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
