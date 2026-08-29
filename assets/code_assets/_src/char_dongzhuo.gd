extends "res://assets/char_base.gd"
## @id   char_dongzhuo
## @name 董卓 / Dong Zhuo
## @category character
## @tags 三国,相国,权奸,肥胖,酒色
## @desc 祸乱朝纲的相国：体态臃肿、大腹便便、凶眉细目、短须，貂裘锦袍，手擎金樽无武器。The scheming grand chancellor: obese build with a huge belly, fierce brows, narrow eyes, short beard, fur-collared robe, holding a golden wine cup; unarmed.
## @usage preload("res://assets/char_dongzhuo.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——肥胖臃肿、凶相、短须
	## English: body & face — obese, fierce look, short beard
	return {
		"height": 1.84, "bulk": 1.6, "shoulder_w": 1.12, "head_scale": 1.02,
		"skin": Color(0.85, 0.62, 0.46),
		"robe": Color(0.23, 0.10, 0.19), "robe2": Color(0.12, 0.05, 0.10),
		"armor_on": false,
		"hair": Color(0.20, 0.14, 0.10),
		"belt_metal": Color(0.82, 0.66, 0.26),
		"beard": "short", "brow": "angled", "eye": "narrow",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——大腹球与腹下兜布、双下巴颏肉、貂裘毛领、
	##      宽腰带玉板、冠上金梁与右手金樽（杯身+杯脚+酒液）；
	##      剪影为挺着大肚举杯的臃肿权臣。
	## English: signature parts — big belly sphere with under-cloth, double
	##          chin, fur collar, wide belt with jade tablets, crown gold
	##          bar and a golden wine cup in the right hand;
	##          silhouette: a fat chancellor raising a wine cup.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.85, 0.68, 0.28)
	var dark: Color = C["robe2"]
	var robe_col: Color = C["robe"]
	# —— 大腹球 + 腹下兜布 / big belly + under-cloth ——
	_sph(r["chest"], H * 0.095, Vector3(0, -H * 0.045, H * 0.085), robe_col, Vector3(1.25, 0.95, 1.05))
	_box(r["chest"], Vector3(H * 0.16, H * 0.10, H * 0.05), Vector3(0, -H * 0.145, H * 0.055), dark, Vector3(8, 0, 0))
	# —— 双下巴与颏肉 / double chin ——
	_sph(r["head"], hr * 0.42, Vector3(0, hr * 0.18, hr * 0.30), C["skin"], Vector3(1.05, 0.55, 0.95))
	_sph(r["head"], hr * 0.30, Vector3(0, hr * 0.05, hr * 0.35), C["skin"], Vector3(0.95, 0.5, 0.85))
	# —— 貂裘毛领 / fur collar ——
	_torus(r["chest"], H * 0.062 * B, H * 0.026, Vector3(0, H * 0.095, 0), Color(0.42, 0.30, 0.20), Vector3.ZERO, 0.0, 0.95)
	# —— 宽腰带 + 金扣 + 玉板 ×3 / wide belt with buckle and jade tablets ——
	_box(r["hips"], Vector3(H * 0.20 * B, H * 0.055, H * 0.018), Vector3(0, 0, H * 0.065), dark, Vector3.ZERO, 0.0, 0.9)
	_box(r["hips"], Vector3(H * 0.036, H * 0.036, H * 0.008), Vector3(0, 0, H * 0.074), gold, Vector3.ZERO, 0.85, 0.3)
	for i in range(3):
		var px := (i - 1) * H * 0.065
		_box(r["hips"], Vector3(H * 0.030, H * 0.030, H * 0.006), Vector3(px, 0, H * 0.072), Color(0.45, 0.62, 0.55))
	# —— 冠上金梁 / crown gold bar ——
	_box(r["head"], Vector3(hr * 1.2, hr * 0.07, hr * 0.10), Vector3(0, hr * 1.46, -hr * 0.10), gold, Vector3.ZERO, 0.85, 0.3)
	# —— 右手金樽：杯身 + 杯脚 + 酒液 / golden wine cup in the right hand ——
	var cup := _pivot(r["hand_r"], Vector3(0, -H * 0.018, H * 0.004))
	cup.rotation_degrees = Vector3(0, 0, -14)
	r["cup"] = cup
	_cyl(cup, H * 0.015, H * 0.009, H * 0.050, Vector3(0, H * 0.030, 0), gold, Vector3.ZERO, 0.9, 0.25, 10)
	_cyl(cup, H * 0.005, H * 0.005, H * 0.022, Vector3(0, H * 0.004, 0), gold, Vector3.ZERO, 0.9, 0.25, 8)
	_cyl(cup, H * 0.013, H * 0.013, H * 0.005, Vector3(0, H * 0.052, 0), Color(0.72, 0.45, 0.12), Vector3.ZERO, 0.2, 0.15, 10)
