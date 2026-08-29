extends "res://assets/char_base.gd"
## @id   char_guanping
## @name 关平 / Guan Ping
## @category character
## @tags 三国,蜀汉,关公义子,青年武将,大环刀,短须
## @desc 关羽义子：青年武将，面如重枣而略淡、短须无须髯，绿袍铜甲，手持大环刀。Guan Yu's sworn son: a young warrior with a light jujube-red face, short beard, green robe and bronze armor, wielding the great ring dao.
## @usage preload("res://assets/char_guanping.gd").new()

@export var armed := true  ## 自动佩戴大环刀 / auto-wield the great ring dao

func _define() -> Dictionary:
	## 中文：体型容貌——青年武将、重枣面色略淡、短须、绿袍铜甲
	## English: body & face — young warrior, light jujube-red face, short beard, green robe and bronze armor
	return {
		"height": 1.88, "bulk": 1.04, "shoulder_w": 1.06, "head_scale": 1.02,
		"skin": Color(0.68, 0.38, 0.26),
		"robe": Color(0.16, 0.40, 0.20), "robe2": Color(0.09, 0.25, 0.12),
		"armor": Color(0.32, 0.28, 0.20), "metal": 0.65,
		"hair": Color(0.04, 0.03, 0.02),
		"belt_metal": Color(0.80, 0.62, 0.24),
		"beard": "short", "brow": "thick", "eye": "phoenix",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——关羽风简化版：额前抹额、绿袍斜襟×2、
	##      铜护心镜、袖口缚带×2、战裙甲片×3 与白玉腰钩；
	##      剪形为绿袍抹额的青年刀将。
	## English: signature parts — simplified Guan-Yu style: forehead
	##          band, crossed green lapels x2, bronze heart mirror,
	##          bound sleeves x2, skirt plates x3 and a white-jade
	##          belt hook; silhouette: a young green-robed saber
	##          general.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var green: Color = C["robe"]
	var dark: Color = C["robe2"]
	var gold: Color = C["belt_metal"]
	var bronze: Color = C["armor"]
	# —— 额前抹额 / forehead band ——
	_box(r["head"], Vector3(hr * 1.5, hr * 0.10, hr * 0.20), Vector3(0, hr * 1.05, hr * 0.55), dark)
	# —— 绿袍斜襟 ×2 / crossed green lapels ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010),
		Vector3(-H * 0.045, H * 0.01, H * 0.055), green, Vector3(0, 0, 26))
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010),
		Vector3(H * 0.045, H * 0.01, H * 0.055), green, Vector3(0, 0, -26))
	# —— 铜护心镜 / bronze heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.012,
		Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.25, 12)
	# —— 袖口缚带 ×2 / bound sleeves ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), dark)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), dark)
	# —— 战裙甲片 ×3 / skirt armor plates ——
	for i: int in range(3):
		var px := (i - 1) * H * 0.055
		var pz: float = H * 0.092 - abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012),
			Vector3(px, -H * 0.16, pz), bronze, Vector3.ZERO, 0.5, 0.5)
	# —— 白玉腰钩 / white-jade belt hook ——
	_sph(r["hips"], H * 0.014, Vector3(0, 0, H * 0.092), Color(0.88, 0.90, 0.86), Vector3.ONE, 0.2, 0.3)
	# —— 武器：大环刀 / auto-wield the great ring dao ——
	if armed:
		var w := load("res://assets/wp_zhandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
