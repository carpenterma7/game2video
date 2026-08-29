extends "res://assets/char_base.gd"
## @id   char_xuchu
## @name 许褚 / Xu Chu
## @category character
## @tags 三国,曹魏,虎痴,虎卫军,赤膊,束胸皮甲,开山大斧
## @desc 曹魏虎痴：虎背熊腰、赤膊束胸皮甲、虬髯环眼，马前无三合之敌。The "Tiger Fool" of Wei: massive bare torso bound with leather straps, bristly beard and glaring round eyes, swinging a great battle axe.
## @usage preload("res://assets/char_xuchu.gd").new()

@export var armed := true  ## 自动佩戴开山大斧 / auto-wield the battle axe

func _define() -> Dictionary:
	## 中文：体型容貌——虎背熊腰、深肤赤膊、虬髯环眼、发髻
	## English: body & face — hulking build, bare dark torso, bristly beard
	return {
		"height": 1.94, "bulk": 1.35, "shoulder_w": 1.18, "head_scale": 1.02,
		"skin": Color(0.72, 0.50, 0.36),
		"robe": Color(0.38, 0.26, 0.15), "robe2": Color(0.22, 0.15, 0.09),
		"armor_on": false,
		"hair": Color(0.07, 0.05, 0.04),
		"belt_metal": Color(0.60, 0.48, 0.20),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——裸胸覆体×2 与裸臂×2（赤膊感）、束胸皮甲宽带、
	##      护心铜镜、斜挎肩带、上臂皮环×2、虎纹腰裙斑纹×4；
	##      剪影为熊腰虎背、皮甲赤膊的巨汉。
	## English: signature parts — bare-chest skin overlays x2 and bare
	##          arms x2, wide leather chest band, bronze heart mirror,
	##          cross-body strap, leather arm rings x2, tiger-stripe
	##          skirt marks x4; silhouette: the bare-chested giant in
	##          leather straps.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var leather: Color = C["robe"]
	var leather2: Color = C["robe2"]
	var bronze := Color(0.68, 0.52, 0.22)
	# —— 赤膊：胸腹覆肤 ×2 / bare-chested skin overlays ——
	_cap(r["spine"], H * 0.077 * B, H * 0.155, Vector3(0, H * 0.045, 0), C["skin"])
	_cap(r["chest"], H * 0.072 * B, H * 0.145, Vector3(0, H * 0.035, 0), C["skin"])
	# —— 裸臂覆肤 ×2 / bare arm overlays ——
	_cap(r["arm_l"], H * 0.028 * B, H * 0.175, Vector3(0, -H * 0.085, 0), C["skin"])
	_cap(r["arm_r"], H * 0.028 * B, H * 0.175, Vector3(0, -H * 0.085, 0), C["skin"])
	# —— 束胸皮甲宽带 / wide leather chest band ——
	_cyl(r["chest"], H * 0.076 * B, H * 0.078 * B, H * 0.055, Vector3(0, H * 0.018, 0), leather, Vector3.ZERO, 0.0, 0.9, 14)
	# —— 护心铜镜 / bronze heart mirror ——
	_cyl(r["chest"], H * 0.032, H * 0.032, H * 0.014, Vector3(0, H * 0.055, H * 0.076), bronze, Vector3(90, 0, 0), 0.85, 0.3, 12)
	# —— 斜挎肩带 / cross-body leather strap ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.30, H * 0.012), Vector3(0, H * 0.015, H * 0.060), leather2, Vector3(0, 0, -32))
	# —— 上臂皮环 ×2 / leather arm rings ——
	_torus(r["arm_l"], H * 0.030 * B, H * 0.010, Vector3(0, -H * 0.045, 0), leather2)
	_torus(r["arm_r"], H * 0.030 * B, H * 0.010, Vector3(0, -H * 0.045, 0), leather2)
	# —— 虎纹腰裙斑纹 ×4 / tiger-stripe skirt marks ——
	for i in range(4):
		var px: float = (i - 1.5) * H * 0.042
		var dz: float = abs(px) * 0.28
		_box(r["hips"], Vector3(H * 0.018, H * 0.16, H * 0.010), Vector3(px, -H * 0.13, H * 0.082 - dz), Color(0.16, 0.10, 0.06), Vector3(0, 0, px * 6.0))
	# —— 武器：开山大斧 / auto-wield the battle axe ——
	if armed:
		var w := load("res://assets/wp_battle_axe.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
