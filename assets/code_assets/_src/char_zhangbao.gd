extends "res://assets/char_base.gd"
## @id   char_zhangbao
## @name 张苞 / Zhang Bao
## @category character
## @tags 三国,蜀汉,张飞之子,虎背熊腰,丈八蛇矛,家传
## @desc 张飞之子：虎背熊腰的黑脸小张飞，深蓝战袍黑铁甲，手持家传丈八蛇矛。Zhang Fei's son: broad-backed and burly like a young Zhang Fei, deep-blue robe and black iron armor, wielding his father's Serpent Spear.
## @usage preload("res://assets/char_zhangbao.gd").new()

@export var armed := true  ## 自动佩戴家传丈八蛇矛 / auto-wield the family Serpent Spear

func _define() -> Dictionary:
	## 中文：体型容貌——虎背熊腰 bulk1.2、环眼虬髯、深蓝袍铁甲
	## English: body & face — burly hulk, round glaring eyes, bristly beard, deep-blue robe and iron armor
	return {
		"height": 1.90, "bulk": 1.20, "shoulder_w": 1.14, "head_scale": 1.03,
		"skin": Color(0.78, 0.56, 0.42),
		"robe": Color(0.08, 0.12, 0.22), "robe2": Color(0.05, 0.07, 0.13),
		"armor": Color(0.22, 0.21, 0.24), "metal": 0.75,
		"hair": Color(0.04, 0.03, 0.03),
		"belt_metal": Color(0.55, 0.42, 0.22),
		"beard": "bristly", "brow": "angled", "eye": "round",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——盔顶蓝缨束、吞头肩甲×2（蓝目无牙）、
	##      胸前横扣带×2+圆扣、泡钉腰带×5、护腕×2 与腿甲×2；
	##      剪影为蓝袍黑甲持家传蛇矛的壮汉。
	## English: signature parts — blue plume on the helm, beast-head
	##          pauldrons x2 (blue eyes, no fangs), twin horizontal
	##          straps with round buckles, studded belt x5, bracers x2
	##          and greaves x2; silhouette: a burly blue-robed warrior
	##          with the family serpent spear.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var iron: Color = C["armor"]
	var brass: Color = C["belt_metal"]
	var blue := Color(0.20, 0.32, 0.62)
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 盔顶蓝缨束 / blue plume bundle on the helm ——
	_cap(r["head"], H * 0.062 * 1.03 * 0.08, H * 0.062 * 1.03 * 0.5,
		Vector3(0, H * 0.062 * 1.03 * 1.7, 0), blue, Vector3(6, 0, 0), 0.0, 0.95, 6)
	# —— 吞头肩甲 ×2（蓝目无牙）/ beast-head pauldrons x2 ——
	for side: float in [-1.0, 1.0]:
		_sph(r["chest"], H * 0.045 * B, Vector3(side * sh_x, H * 0.075, 0), iron, Vector3(1.15, 0.85, 1.15), 0.75, 0.45)
		_sph(r["chest"], H * 0.011, Vector3(side * sh_x, H * 0.088, H * 0.040), blue, Vector3.ONE, 0.4, 0.3)
	# —— 胸前横扣带 ×2 + 圆扣 / twin horizontal straps with buckles ——
	for i: int in range(2):
		var yy := H * (0.092 - i * 0.052)
		_box(r["chest"], Vector3(H * 0.11, H * 0.024, H * 0.012),
			Vector3(0, yy, H * 0.062), iron, Vector3.ZERO, 0.7, 0.5)
		_sph(r["chest"], H * 0.013, Vector3(0, yy, H * 0.072), brass, Vector3.ONE, 0.85, 0.3)
	# —— 泡钉腰带 ×5 / studded belt x5 ——
	for i: int in range(5):
		var a := (i - 2) * 0.34
		_sph(r["hips"], H * 0.012,
			Vector3(sin(a) * H * 0.088 * B, 0, cos(a) * H * 0.088 * B), brass, Vector3.ONE, 0.9, 0.3)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.75, 0.45)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.055, Vector3(0, -H * 0.125, 0), iron, Vector3.ZERO, 0.75, 0.45)
	# —— 腿甲 ×2 / greaves ——
	for s: String in ["l", "r"]:
		_box(r["knee_" + s], Vector3(H * 0.055, H * 0.16, H * 0.030),
			Vector3(0, -H * 0.08, H * 0.030), iron, Vector3.ZERO, 0.7, 0.5)
	# —— 武器：家传丈八蛇矛 / auto-wield the family serpent spear ——
	if armed:
		var w := load("res://assets/wp_serpent_spear.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
