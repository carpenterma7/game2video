extends "res://assets/char_base.gd"
## @id   char_huangzhong
## @name 黄忠 / Huang Zhong
## @category character
## @tags 三国,蜀汉,五虎将,老将,神射,白须,铁胎弓
## @desc 蜀汉老将：须发皆白、面容坚毅，褐金战袍铜甲，背负箭囊，手持铁胎弓百步穿杨。The veteran of Shu: snow-white hair and long beard, resolute face, bronze armor, quiver on the back and the iron bow in hand.
## @usage preload("res://assets/char_huangzhong.gd").new()

@export var armed := true  ## 自动佩戴铁胎弓 / auto-wield the iron bow

func _define() -> Dictionary:
	## 中文：体型容貌——老将魁朗、灰白须发长髯、坚毅面容
	## English: body & face — sturdy veteran, gray-white hair and long beard, resolute look
	return {
		"height": 1.80, "bulk": 1.06, "shoulder_w": 1.06, "head_scale": 1.02,
		"skin": Color(0.86, 0.68, 0.55),
		"robe": Color(0.62, 0.50, 0.20), "robe2": Color(0.40, 0.31, 0.12),
		"armor": Color(0.55, 0.44, 0.25), "metal": 0.60,
		"hair": Color(0.85, 0.85, 0.82),
		"belt_metal": Color(0.72, 0.55, 0.22),
		"beard": "long", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——背负箭囊（皮筒+铜箍+箭羽×4）与斜肩背带、
	##      铜护心镜、袖口缚带×2、战裙甲片×3 与腰间铜钩；
	##      剪影为白须老将负囊挽弓。
	## English: signature parts — back quiver (leather tube + bronze rim
	##          + 4 fletched arrows) with diagonal strap, bronze heart
	##          mirror, bound sleeves x2, skirt plates x3 and belt hook;
	##          silhouette: white-bearded veteran with quiver and bow.
	var H := float(C["height"])
	var bronze: Color = C["armor"]
	var gold: Color = C["belt_metal"]
	var quiver_col := Color(0.28, 0.18, 0.10)
	var fletch := Color(0.82, 0.80, 0.75)
	# —— 背负箭囊（皮筒）/ back quiver tube ——
	var quiver := _cyl(r["chest"], H * 0.045, H * 0.040, H * 0.22,
		Vector3(H * 0.065, H * 0.05, -H * 0.075), quiver_col, Vector3(12, 0, -9), 0.0, 0.85, 10)
	r["quiver"] = quiver
	# 箭囊铜箍 / bronze rim of the quiver
	_cyl(r["chest"], H * 0.047, H * 0.047, H * 0.030,
		Vector3(H * 0.065, H * 0.15, -H * 0.075), gold, Vector3(12, 0, -9), 0.7, 0.4, 10)
	# —— 箭羽 ×4（箭杆+羽）/ arrows x4 (shaft + fletching) ——
	for i: int in range(4):
		var off := (i - 1.5) * H * 0.012
		_cap(r["chest"], H * 0.006, H * 0.26,
			Vector3(H * 0.065 + off, H * 0.25, -H * 0.075 + off * 0.5),
			Color(0.55, 0.40, 0.22), Vector3(10, 0, -6 - i * 2), 0.0, 0.8, 5)
		_box(r["chest"], Vector3(H * 0.022, H * 0.030, H * 0.004),
			Vector3(H * 0.065 + off, H * 0.19, -H * 0.075 + off * 0.5),
			fletch, Vector3(10, 0, -6 - i * 2))
	# —— 箭囊斜肩背带 / diagonal quiver strap ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.32, H * 0.010),
		Vector3(-H * 0.03, H * 0.02, H * 0.055), quiver_col, Vector3(0, 0, 24))
	# —— 铜护心镜 / bronze heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.012,
		Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.85, 0.3, 12)
	# —— 袖口缚带 ×2 / bound sleeves ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), Color(0.30, 0.22, 0.10))
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), Color(0.30, 0.22, 0.10))
	# —— 战裙甲片 ×3 / skirt armor plates ——
	for i: int in range(3):
		var px := (i - 1) * H * 0.055
		var pz: float = H * 0.092 - abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012),
			Vector3(px, -H * 0.16, pz), bronze, Vector3.ZERO, 0.5, 0.5)
	# —— 腰间铜钩 / belt bronze hook ——
	_sph(r["hips"], H * 0.014, Vector3(0, 0, H * 0.092), gold, Vector3.ONE, 0.85, 0.3)
	# —— 武器：铁胎弓 / auto-wield the iron bow ——
	if armed:
		var w := load("res://assets/wp_bow_arrow.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
