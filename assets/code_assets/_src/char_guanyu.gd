extends "res://assets/char_base.gd"
## @id   char_guanyu
## @name 关羽 / Guan Yu
## @category character
## @tags 三国,蜀汉,五虎将,武圣,青龙偃月刀,长髯
## @desc 蜀汉武圣：面如重枣、卧蚕眉、丹凤眼、二尺长髯，绿战袍青铜甲，手持青龙偃月刀。The Saint of War: jujube-red face, thick brows, phoenix eyes, two-chi beard, green robe with bronze armor and the Green Dragon Crescent Blade.
## @usage preload("res://assets/char_guanyu.gd").new()

@export var armed := true  ## 自动佩戴青龙偃月刀 / auto-wield the Green Dragon Crescent Blade

func _define() -> Dictionary:
	## 中文：体型容貌——面如重枣、卧蚕眉、丹凤眼、二尺长髯、绿袍
	## English: body & face — jujube-red skin, thick brows, phoenix eyes, long beard, green robe
	return {
		"height": 1.96, "bulk": 1.10, "shoulder_w": 1.10, "head_scale": 1.05,
		"skin": Color(0.62, 0.28, 0.20),
		"robe": Color(0.13, 0.36, 0.16), "robe2": Color(0.07, 0.22, 0.10),
		"armor": Color(0.30, 0.26, 0.18), "metal": 0.70,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.80, 0.62, 0.24),
		"beard": "long", "brow": "thick", "eye": "phoenix",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——二尺长髯主绺与侧须、绿袍斜襟、护心镜、
	##      缚袖与下摆甲片；剪影特征为红脸长髯绿袍大刀。
	## English: signature parts — two-chi beard strand with side whiskers,
	##          crossed green lapels, heart mirror, bound sleeves and skirt
	##          plates; silhouette: red face, long beard, green robe, huge blade.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.80, 0.62, 0.24)
	var green: Color = C["robe"]
	var dark: Color = C["robe2"]
	# —— 二尺长髯：主绺垂胸 + 两绺侧须 / two-chi beard, main strand + side ——
	_cap(r["head"], hr * 0.36, hr * 3.4, Vector3(0, hr * 0.10, hr * 0.55), C["hair"], Vector3(152, 0, 0), 0.0, 0.95, 8)
	_cap(r["head"], hr * 0.09, hr * 1.6, Vector3(-hr * 0.30, hr * 0.12, hr * 0.52), C["hair"], Vector3(156, 0, -10), 0.0, 0.95, 6)
	_cap(r["head"], hr * 0.09, hr * 1.6, Vector3(hr * 0.30, hr * 0.12, hr * 0.52), C["hair"], Vector3(156, 0, 10), 0.0, 0.95, 6)
	# —— 额前抹额 / dark forehead band ——
	_box(r["head"], Vector3(hr * 1.5, hr * 0.10, hr * 0.20), Vector3(0, hr * 1.05, hr * 0.55), dark)
	# —— 绿袍斜襟 ×2 / crossed green lapels ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010), Vector3(-H * 0.045, H * 0.01, H * 0.055), green, Vector3(0, 0, 26))
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010), Vector3(H * 0.045, H * 0.01, H * 0.055), green, Vector3(0, 0, -26))
	# —— 青铜护心镜 / bronze heart mirror ——
	_cyl(r["chest"], H * 0.030, H * 0.030, H * 0.012, Vector3(0, H * 0.045, H * 0.078), gold, Vector3(90, 0, 0), 0.9, 0.25, 12)
	# —— 腰带玉钩 / belt jade hook ——
	_sph(r["hips"], H * 0.014, Vector3(0, 0, H * 0.092), gold, Vector3.ONE, 0.85, 0.3)
	# —— 袖口缚带 ×2 / bound sleeves ——
	_cyl(r["elbow_l"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), dark)
	_cyl(r["elbow_r"], H * 0.026, H * 0.024, H * 0.030, Vector3(0, -H * 0.135, 0), dark)
	# —— 战袍下摆甲片 ×3 / skirt armor plates ——
	for i in range(3):
		var px := (i - 1) * H * 0.055
		_box(r["hips"], Vector3(H * 0.050, H * 0.10, H * 0.012),
			Vector3(px, -H * 0.16, H * 0.092 - abs(px) * 0.30), C["armor"], Vector3.ZERO, 0.5, 0.5)
	# —— 墨绿大披风：武圣的宏大剪影 / dark-green big cape — grand silhouette
	_big_cape(r, C["robe2"])
	# —— 武器：青龙偃月刀 / auto-wield the guandao ——
	if armed:
		var w := load("res://assets/wp_guandao.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
