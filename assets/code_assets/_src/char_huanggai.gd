extends "res://assets/char_base.gd"
## @id   char_huanggai
## @name 黄盖 / Huang Gai
## @category character
## @tags 三国,东吴,三朝老臣,苦肉计,赤壁,白须,铁鞭,肩扛鞭
## @desc 东吴三朝老将：须发皆白、老当益壮，铁鞭扛肩，甘受苦肉之计。The three-reign veteran of Wu: white-haired but hale, iron whip over his shoulder, ready to pay any price for the fire attack.
## @usage preload("res://assets/char_huanggai.gd").new()

@export var armed := true  ## 自动佩戴铁鞭（肩扛）/ auto-wield the iron whip (shoulder carry)

func _define() -> Dictionary:
	## 中文：体型容貌——老将体格、白发白须、皮甲战袍
	## English: body & face — veteran build, white hair and beard, leather
	return {
		"height": 1.80, "bulk": 1.15, "shoulder_w": 1.06, "head_scale": 1.02,
		"skin": Color(0.84, 0.66, 0.50),
		"robe": Color(0.35, 0.22, 0.13), "robe2": Color(0.20, 0.13, 0.08),
		"armor": Color(0.40, 0.36, 0.30), "metal": 0.6,
		"hair": Color(0.80, 0.77, 0.72),
		"belt_metal": Color(0.72, 0.58, 0.24),
		"beard": "short", "brow": "thick", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——白眉覆盖×2、白须主绺、老将皮护肩×2、
	##      宽皮带铁扣、护腕×2、肩扛鞭姿态（挂点后仰过肩）；
	##      剪影为白发老将、鞭扛肩头的赤壁先锋。
	## English: signature parts — white brow overlays x2, white beard
	##          strand, leather shoulder guards x2, wide belt with iron
	##          buckle, bracers x2, shoulder-carry whip pose (weapon
	##          anchor tilted back); silhouette: the white-haired
	##          vanguard, whip over shoulder.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var white := Color(0.88, 0.85, 0.80)
	var leather := Color(0.32, 0.21, 0.12)
	var iron: Color = C["armor"]
	# —— 白眉覆盖 ×2 / white brow overlays ——
	_box(r["head"], Vector3(hr * 0.32, hr * 0.075, hr * 0.055), Vector3(-hr * 0.38, hr * 1.20, hr * 0.86), white, Vector3(0, 0, -6))
	_box(r["head"], Vector3(hr * 0.32, hr * 0.075, hr * 0.055), Vector3(hr * 0.38, hr * 1.20, hr * 0.86), white, Vector3(0, 0, 6))
	# —— 白须主绺 / white beard strand ——
	_cap(r["head"], hr * 0.30, hr * 1.2, Vector3(0, hr * 0.16, hr * 0.60), white, Vector3(158, 0, 0), 0.0, 0.95, 8)
	# —— 老将皮护肩 ×2 / leather shoulder guards ——
	for side: float in [-1.0, 1.0]:
		var sx := H * 0.105 * B * float(C["shoulder_w"])
		_cap(r["chest"], H * 0.040, H * 0.075, Vector3(side * sx, H * 0.070, 0), leather, Vector3(0, 0, side * 20.0), 0.0, 0.85, 8)
	# —— 宽皮带铁扣 / wide belt with iron buckle ——
	_cyl(r["hips"], H * 0.092, H * 0.096, H * 0.055, Vector3(0, -H * 0.012, 0), leather, Vector3.ZERO, 0.0, 0.9, 14)
	_box(r["hips"], Vector3(H * 0.028, H * 0.026, H * 0.012), Vector3(0, -H * 0.012, H * 0.092), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), leather, Vector3.ZERO, 0.0, 0.9)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), leather, Vector3.ZERO, 0.0, 0.9)
	# —— 武器：铁鞭肩扛（挂点后仰过肩）/ iron whip carried over the shoulder ——
	if armed:
		var w := load("res://assets/wp_iron_whip.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
			weapon_anchor.rotation_degrees = Vector3(-55.0, 0.0, 12.0)
