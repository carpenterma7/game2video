extends "res://assets/char_base.gd"
## @id   char_xuhuang
## @name 徐晃 / Xu Huang
## @category character
## @tags 三国,曹魏,五子良将,周亚夫之风,铁甲严整,开山大斧
## @desc 有周亚夫之风的曹魏名将：甲胄严整、治军肃穆，横开山大斧。The Wei general praised as Zhou Yafu reborn: immaculate iron armor, ranks always in order, a great battle axe in hand.
## @usage preload("res://assets/char_xuhuang.gd").new()

@export var armed := true  ## 自动佩戴开山大斧 / auto-wield the battle axe

func _define() -> Dictionary:
	## 中文：体型容貌——高大挺拔、银铁甲严整、面白短须
	## English: body & face — tall and upright, tidy silver armor, short beard
	return {
		"height": 1.90, "bulk": 1.10, "shoulder_w": 1.08, "head_scale": 1.0,
		"skin": Color(0.90, 0.76, 0.60),
		"robe": Color(0.27, 0.28, 0.31), "robe2": Color(0.15, 0.16, 0.19),
		"armor": Color(0.56, 0.58, 0.62), "metal": 0.8,
		"hair": Color(0.08, 0.06, 0.05),
		"belt_metal": Color(0.78, 0.62, 0.24),
		"beard": "short", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——严整横列甲片条×3、护心明镜、腰间扣带绦带、
	##      护腕×2、下摆横甲×3、披风金缘；剪影为银甲如雪的重将。
	## English: signature parts — three even laminar strips across the
	##          chest, bright heart mirror, buckled belt with ribbon,
	##          bracers x2, three even skirt plates, gold cape trim;
	##          silhouette: the silver-armored general, disciplined as
	##          parade troops.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var steel: Color = C["armor"]
	var gold := Color(0.78, 0.62, 0.24)
	# —— 严整横列甲片条 ×3（甲条+压线）/ even laminar strips ——
	for i in range(3):
		var yy := H * (0.088 - i * 0.038)
		_box(r["chest"], Vector3(H * 0.148 * B, H * 0.020, H * 0.014), Vector3(0, yy, H * 0.062), steel, Vector3.ZERO, 0.8, 0.35)
		_box(r["chest"], Vector3(H * 0.148 * B, H * 0.004, H * 0.016), Vector3(0, yy - H * 0.013, H * 0.062), Color(0.24, 0.25, 0.28), Vector3.ZERO, 0.4, 0.6)
	# —— 护心明镜 / bright heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.014, Vector3(0, H * 0.045, H * 0.080), steel, Vector3(90, 0, 0), 0.95, 0.15, 12)
	# —— 腰间扣带与绦带 / buckled belt with ribbon ——
	_box(r["hips"], Vector3(H * 0.030, H * 0.026, H * 0.012), Vector3(0, 0, H * 0.086), gold, Vector3.ZERO, 0.8, 0.3)
	_box(r["hips"], Vector3(H * 0.014, H * 0.12, H * 0.008), Vector3(H * 0.05, -H * 0.015, H * 0.074), gold, Vector3(0, 0, 14))
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), steel, Vector3.ZERO, 0.8, 0.3)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.05, Vector3(0, -H * 0.130, 0), steel, Vector3.ZERO, 0.8, 0.3)
	# —— 下摆横甲 ×3 / even skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.055
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.105, H * 0.012), Vector3(px, -H * 0.165, H * 0.092 - dz), steel, Vector3.ZERO, 0.7, 0.4)
	# —— 披风金缘 / gold cape trim ——
	_box(r["chest"], Vector3(H * 0.014, H * 0.30, H * 0.005), Vector3(0, -H * 0.10, -H * 0.064), gold, Vector3.ZERO, 0.6, 0.5)
	# —— 武器：开山大斧 / auto-wield the battle axe ——
	if armed:
		var w := load("res://assets/wp_battle_axe.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
