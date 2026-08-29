extends "res://assets/char_base.gd"
## @id   char_dianwei
## @name 典韦 / Dian Wei
## @category character
## @tags 三国,曹魏,古之恶来,双铁戟,背戟,虎卫
## @desc 曹魏古之恶来：魁梧黄脸、虬髯环眼、背插小戟阵列，双手各持一柄铁戟。The "Elai of antiquity" of Wei: hulking sallow face, bristly beard, a fanned rack of small halberds on his back and twin iron halberds in hand.
## @usage preload("res://assets/char_dianwei.gd").new()

@export var armed := true  ## 自动佩戴双铁戟 / auto-wield the double halberds

func _define() -> Dictionary:
	## 中文：体型容貌——魁梧黄脸、虬髯环眼、铁甲战袍
	## English: body & face — hulking sallow face, bristly beard, iron armor
	return {
		"height": 1.92, "bulk": 1.30, "shoulder_w": 1.16, "head_scale": 1.02,
		"skin": Color(0.80, 0.60, 0.38),
		"robe": Color(0.30, 0.15, 0.11), "robe2": Color(0.16, 0.08, 0.06),
		"armor": Color(0.38, 0.36, 0.34), "metal": 0.7,
		"hair": Color(0.07, 0.05, 0.04),
		"belt_metal": Color(0.70, 0.56, 0.22),
		"beard": "bristly", "brow": "thick", "eye": "round",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——背插小戟×4（戟杆+戟头+戟枝）、双肩兽面吞头×2、
	##      护心铁镜、腰间铁扣与红绦、护腕×2、下摆甲片×3；
	##      剪影为背负戟阵、双手持戟的魁伟猛士。
	## English: signature parts — back halberd rack x4 (shaft, head and
	##          hook), beast-face pauldrons x2, iron heart mirror, iron
	##          buckle with red ribbon, bracers x2, skirt plates x3;
	##          silhouette: a giant bristling with halberds front and back.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var iron: Color = C["armor"]
	var bronze := Color(0.70, 0.56, 0.22)
	# —— 背插小戟 ×4（斜插如扇）/ back halberd rack, fanned ——
	for i in range(4):
		var ang: float = -18.0 + i * 12.0
		var jian := _pivot(r["chest"], Vector3((i - 1.5) * H * 0.045, H * 0.060, -H * 0.075))
		jian.rotation_degrees = Vector3(-24.0, 0.0, ang)
		_cyl(jian, H * 0.006, H * 0.007, H * 0.30, Vector3(0, H * 0.10, 0), Color(0.30, 0.19, 0.10))
		_box(jian, Vector3(H * 0.016, H * 0.05, H * 0.006), Vector3(0, H * 0.27, 0), iron, Vector3.ZERO, 0.8, 0.35)
		_box(jian, Vector3(H * 0.004, H * 0.03, H * 0.020), Vector3(0, H * 0.24, H * 0.010), iron, Vector3.ZERO, 0.8, 0.35)
	# —— 双肩兽面吞头 ×2 / beast-face pauldrons ——
	for side: float in [-1.0, 1.0]:
		var sx := H * 0.105 * B * float(C["shoulder_w"])
		_sph(r["chest"], H * 0.030, Vector3(side * sx, H * 0.090, 0), bronze, Vector3(1.1, 0.9, 1.0), 0.85, 0.3)
		_box(r["chest"], Vector3(H * 0.020, H * 0.020, H * 0.026), Vector3(side * sx, H * 0.082, H * 0.024), bronze, Vector3.ZERO, 0.85, 0.3)
	# —— 护心铁镜 / iron heart mirror ——
	_cyl(r["chest"], H * 0.032, H * 0.032, H * 0.012, Vector3(0, H * 0.045, H * 0.076), iron, Vector3(90, 0, 0), 0.85, 0.3, 12)
	# —— 腰间铁扣与红绦 / iron buckle with red ribbon ——
	_box(r["hips"], Vector3(H * 0.030, H * 0.024, H * 0.012), Vector3(0, 0, H * 0.086), bronze, Vector3.ZERO, 0.8, 0.3)
	_cap(r["hips"], H * 0.007, H * 0.06, Vector3(-H * 0.04, -H * 0.055, H * 0.080), Color(0.55, 0.14, 0.10), Vector3(8, 0, 0), 0.0, 0.9, 5)
	# —— 护腕 ×2 / bracers ——
	_cyl(r["elbow_l"], H * 0.027, H * 0.025, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	_cyl(r["elbow_r"], H * 0.027, H * 0.025, H * 0.05, Vector3(0, -H * 0.130, 0), iron, Vector3.ZERO, 0.7, 0.4)
	# —— 下摆甲片 ×3 / skirt plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.058
		var dz: float = abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.052, H * 0.11, H * 0.012), Vector3(px, -H * 0.17, H * 0.095 - dz), iron, Vector3.ZERO, 0.6, 0.45)
	# —— 武器：双铁戟左右手各一 / twin halberds, one per hand ——
	if armed:
		var w := load("res://assets/wp_double_halberd.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
			var wp2: Node3D = w.new()
			weapon_anchor_l.add_child(wp2)
