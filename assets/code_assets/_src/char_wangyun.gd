extends "res://assets/char_base.gd"
## @id   char_wangyun
## @name 王允 / Wang Yun
## @category character
## @tags 三国,东汉,司徒,连环计,白发白须,朝服,诏书
## @desc 汉末老司徒：白发白须、深青朝服玉绶，手捧诏书一卷定连环。The old minister who devised the chained stratagem: white hair and beard, dark cyan court robes with jade ribbon, the imperial edict scroll in hand.
## @usage preload("res://assets/char_wangyun.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——老者体态、白发白须、深青朝服
	## English: body & face — elder build, white hair, cyan court robe
	return {
		"height": 1.78, "bulk": 1.02, "shoulder_w": 1.0, "head_scale": 1.0,
		"skin": Color(0.88, 0.74, 0.60),
		"robe": Color(0.14, 0.20, 0.28), "robe2": Color(0.08, 0.11, 0.16),
		"armor_on": false,
		"hair": Color(0.80, 0.77, 0.72),
		"belt_metal": Color(0.60, 0.55, 0.35),
		"beard": "long", "brow": "round", "eye": "normal",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——手持诏书卷轴（卷身+轴头×2+玺印缎带）、
	##      朝服绛红佩绶与大流苏、白长须主绺、广袖×2、冠梁金簪、
	##      腰间玉佩绦；剪影为捧诏而立的苍白老臣。
	## English: signature parts — imperial edict scroll in hand (body,
	##          roller caps x2, seal ribbon), crimson ceremonial ribbon
	##          with grand tassel, white beard strand, wide sleeves x2,
	##          crown beam with gold pin, jade pendant on cord;
	##          silhouette: the old minister presenting the scroll.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var cyan: Color = C["robe"]
	var gold := Color(0.68, 0.58, 0.30)
	var paper := Color(0.88, 0.83, 0.72)
	var white := Color(0.86, 0.83, 0.78)
	# —— 手持诏书卷轴：卷身+轴头×2+玺印缎带 / edict scroll in hand ——
	var edict := _pivot(r["hand_r"], Vector3(0, -H * 0.006, H * 0.022))
	edict.rotation_degrees = Vector3(0, 0, 90)
	r["edict"] = edict
	_cyl(edict, H * 0.013, H * 0.013, H * 0.085, Vector3.ZERO, paper, Vector3.ZERO, 0.0, 0.85, 10)
	_cyl(edict, H * 0.016, H * 0.016, H * 0.008, Vector3(0, H * 0.046, 0), Color(0.35, 0.16, 0.10), Vector3.ZERO, 0.0, 0.6, 10)
	_cyl(edict, H * 0.016, H * 0.016, H * 0.008, Vector3(0, -H * 0.046, 0), Color(0.35, 0.16, 0.10), Vector3.ZERO, 0.0, 0.6, 10)
	_box(edict, Vector3(H * 0.006, H * 0.020, H * 0.015), Vector3(0, H * 0.010, 0), Color(0.62, 0.14, 0.12), Vector3(0, 30, 0))
	# —— 朝服绛红佩绶 + 大流苏 / crimson ceremonial ribbon with tassel ——
	_box(r["chest"], Vector3(H * 0.018, H * 0.32, H * 0.008), Vector3(0, H * 0.02, H * 0.056), Color(0.40, 0.12, 0.12), Vector3(0, 0, -28))
	_cap(r["hips"], H * 0.008, H * 0.08, Vector3(-H * 0.058, -H * 0.06, H * 0.070), gold, Vector3(12, 0, 0), 0.0, 0.7, 5)
	# —— 白长须主绺 / white beard strand ——
	_cap(r["head"], hr * 0.32, hr * 1.5, Vector3(0, hr * 0.12, hr * 0.58), white, Vector3(154, 0, 0), 0.0, 0.95, 8)
	# —— 广袖 ×2 / wide sleeves ——
	_cyl(r["elbow_l"], H * 0.032, H * 0.046, H * 0.12, Vector3(0, -H * 0.11, 0), cyan, Vector3.ZERO, 0.0, 0.92, 12)
	_cyl(r["elbow_r"], H * 0.032, H * 0.046, H * 0.12, Vector3(0, -H * 0.11, 0), cyan, Vector3.ZERO, 0.0, 0.92, 12)
	# —— 冠梁金簪 / crown beam with gold pin ——
	_cyl(r["head"], hr * 0.015, hr * 0.015, hr * 1.2, Vector3(0, hr * 1.42, -hr * 0.10), gold, Vector3(0, 0, 90), 0.6, 0.4, 6)
	# —— 腰间玉佩绦 / jade pendant on cord ——
	_cyl(r["hips"], H * 0.004, H * 0.004, H * 0.055, Vector3(-H * 0.05, -H * 0.015, H * 0.075), Color(0.45, 0.58, 0.52), Vector3(0, 0, 16), 0.0, 0.5, 5)
	_sph(r["hips"], H * 0.014, Vector3(-H * 0.06, -H * 0.05, H * 0.082), Color(0.48, 0.64, 0.56), Vector3.ONE, 0.1, 0.35)
