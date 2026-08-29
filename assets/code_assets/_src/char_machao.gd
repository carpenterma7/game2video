extends "res://assets/char_base.gd"
## @id   char_machao
## @name 马超 / Ma Chao
## @category character
## @tags 三国,西凉,五虎将,锦马超,狮盔,银甲,白袍,马槊
## @desc 锦马超：白袍银甲狮盔兽带，狼牙覆额，人称神威天将军，手持马槊。The Splendid Ma Chao: white robe and bright silver armor, lion helm with wolf-fang brow band, wielding the horse lance.
## @usage preload("res://assets/char_machao.gd").new()

@export var armed := true  ## 自动佩戴马槊 / auto-wield the horse lance

func _define() -> Dictionary:
	## 中文：体型容貌——英武挺拔、白袍亮银甲、狮盔披氅、朗目无须
	## English: body & face — tall and heroic, white robe, bright silver armor, lion helm and cape, clean-shaven
	return {
		"height": 1.90, "bulk": 1.05, "shoulder_w": 1.05, "head_scale": 1.0,
		"skin": Color(0.90, 0.75, 0.60),
		"robe": Color(0.92, 0.92, 0.90), "robe2": Color(0.70, 0.72, 0.76),
		"armor": Color(0.74, 0.77, 0.82), "metal": 0.85,
		"hair": Color(0.06, 0.05, 0.04),
		"belt_metal": Color(0.80, 0.64, 0.28),
		"beard": "none", "brow": "angled", "eye": "phoenix",
		"headwear": "helmet", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——狮纹盔前脸（凸额+狮目+鬃纹×3）、盔顶红缨、
	##      狼牙覆额带（细齿×5）、胸甲银纹线×3、腰间绦带流苏
	##      与银护腕×2；剪影为白袍银枪的狮盔小将。
	## English: signature parts — lion-face helm front (brow plate +
	##          eyes + mane ridges x3), red plume, wolf-fang forehead
	##          band with 5 studs, chest silver lines x3, waist tassel
	##          and silver bracers x2; silhouette: lion-helmed young
	##          general in white with a lance.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var silver: Color = C["armor"]
	var gold: Color = C["belt_metal"]
	var crimson := Color(0.68, 0.12, 0.10)
	# —— 狮纹盔前脸 / lion-face helm front ——
	_sph(r["head"], hr * 0.30, Vector3(0, hr * 1.02, hr * 0.58), silver, Vector3(1.0, 0.75, 0.55), 0.85, 0.3)
	# 狮目 ×2 / lion eyes x2
	_sph(r["head"], hr * 0.055, Vector3(-hr * 0.24, hr * 1.12, hr * 0.66), gold, Vector3.ONE, 0.9, 0.25)
	_sph(r["head"], hr * 0.055, Vector3(hr * 0.24, hr * 1.12, hr * 0.66), gold, Vector3.ONE, 0.9, 0.25)
	# 狮鬃纹 ×3 / mane ridges x3
	for i: int in range(3):
		_box(r["head"], Vector3(hr * 0.06, hr * 0.10, hr * 0.10),
			Vector3((i - 1) * hr * 0.12, hr * 1.30, hr * 0.30), silver, Vector3.ZERO, 0.85, 0.3)
	# —— 盔顶红缨 / tall red plume on the helm ——
	_cap(r["head"], hr * 0.09, hr * 0.55, Vector3(0, hr * 1.75, 0), crimson, Vector3(6, 0, 0), 0.0, 0.95, 6)
	_sph(r["head"], hr * 0.10, Vector3(0, hr * 1.50, 0), crimson)
	# —— 狼牙覆额带 / wolf-fang forehead band ——
	_box(r["head"], Vector3(hr * 1.30, hr * 0.12, hr * 0.10), Vector3(0, hr * 1.10, hr * 0.62), Color(0.16, 0.13, 0.10))
	for i: int in range(5):
		var fx := (i - 2) * hr * 0.24
		_cap(r["head"], hr * 0.035, hr * 0.10, Vector3(fx, hr * 1.10, hr * 0.70),
			gold, Vector3(-90, 0, 0), 0.9, 0.3, 5)
	# —— 胸甲银纹线 ×3 / chest silver trim lines ——
	for i: int in range(3):
		var yy := H * (0.088 - i * 0.036)
		_box(r["chest"], Vector3(H * 0.10, H * 0.008, H * 0.006),
			Vector3(0, yy, H * 0.082), silver, Vector3(0, 0, 2 - i * 3), 0.9, 0.3)
	# —— 腰间绦带 + 流苏 / waist ribbon with tassel ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.12, H * 0.008),
		Vector3(-H * 0.048, -H * 0.02, H * 0.078), gold, Vector3(0, 0, -14))
	_cap(r["hips"], H * 0.006, H * 0.06, Vector3(-H * 0.058, -H * 0.085, H * 0.074), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	# —— 银护腕 ×2 / silver bracers ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.25)
	_cyl(r["elbow_r"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.25)
	# —— 武器：马槊 / auto-wield the horse lance ——
	if armed:
		var w := load("res://assets/wp_horse_lance.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
