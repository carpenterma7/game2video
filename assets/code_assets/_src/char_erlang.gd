extends "res://assets/char_base.gd"
## @id   char_erlang
## @name 二郎神 / Erlang Shen
## @category character
## @tags 西游,杨戬,二郎神,第三眼,银甲,披风,哮天犬,三尖两刃刀
## @desc 显圣二郎真君：额生竖立第三眼、金冠银甲、深蓝披风，脚随哮天犬，手持三尖两刃刀。Lord Erlang the Sage: a vertical third eye on his brow, golden crown with silver armor and a deep-blue cape, the Howling Celestial Hound at his feet, wielding the Three-Pointed Saber.
## @usage preload("res://assets/char_erlang.gd").new()

@export var armed := true       ## 自动佩戴三尖两刃刀 / auto-wield the Three-Pointed Saber
@export var with_hound := true  ## 脚边跟随哮天犬 / hound companion at his feet

func _define() -> Dictionary:
	## 中文：体型容貌——高大银甲、深蓝披风、剑眉凤眼短须
	## English: body & face — tall silver-armored, deep-blue cape,
	##          angled brows, phoenix eyes, short beard
	return {
		"height": 1.95, "bulk": 1.05, "shoulder_w": 1.08, "head_scale": 1.02,
		"skin": Color(0.90, 0.74, 0.60),
		"robe": Color(0.70, 0.73, 0.79), "robe2": Color(0.15, 0.19, 0.30),
		"armor": Color(0.74, 0.77, 0.83), "metal": 0.9,
		"armor_on": true, "cape": true,
		"hair": Color(0.07, 0.06, 0.05),
		"belt_metal": Color(0.86, 0.67, 0.25),
		"beard": "short", "brow": "angled", "eye": "phoenix",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——额竖第三眼（白球+黑瞳）、三尖金冠
	##      （箍环+三尖锥）、披风肩扣×2、护腕×2、脚边哮天犬
	##      （身/头/吻/耳×2/眼×2/腿×4/尾/颈环共 12 件）。
	## English: signature parts — vertical third eye (white ball +
	##          dark pupil), three-peak golden crown (ring + 3
	##          peaks), cape clasps ×2, wrist guards ×2, and the
	##          hound (body/head/snout/ears/eyes/legs/tail/collar).
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.87, 0.68, 0.26)
	var silver: Color = C["armor"]
	# —— 额竖第三眼 / vertical third eye ——
	_sph(r["head"], hr * 0.14, Vector3(0, hr * 1.3, hr * 0.42), Color(0.97, 0.95, 0.90), Vector3(0.75, 1.35, 0.5))
	_sph(r["head"], hr * 0.045, Vector3(0, hr * 1.3, hr * 0.48), Color(0.05, 0.04, 0.03), Vector3(0.8, 1.3, 0.5))
	# —— 三尖金冠：箍环 + 三尖锥 / golden crown with three peaks ——
	_torus(r["head"], hr * 0.98, hr * 0.05, Vector3(0, hr * 1.05, 0), gold, Vector3.ZERO, 0.92, 0.24)
	for k in range(3):
		var h := (0.16 if k == 1 else 0.11)
		var px := (k - 1) * hr * 0.34
		_cyl(r["head"], 0.008, 0.024, hr * h, Vector3(px, hr * (1.05 + h * 0.5), hr * 0.35), gold, Vector3(-12, 0, px * 8), 0.9, 0.25, 8)
	# —— 披风肩扣 ×2 / cape clasps ×2 ——
	_sph(r["chest"], H * 0.016, Vector3(-H * 0.06, H * 0.095, -H * 0.05), gold, Vector3.ONE, 0.9, 0.25)
	_sph(r["chest"], H * 0.016, Vector3(H * 0.06, H * 0.095, -H * 0.05), gold, Vector3.ONE, 0.9, 0.25)
	# —— 护腕 ×2 / wrist guards ×2 ——
	_cyl(r["elbow_l"], H * 0.027, H * 0.025, H * 0.04, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.3)
	_cyl(r["elbow_r"], H * 0.027, H * 0.025, H * 0.04, Vector3(0, -H * 0.135, 0), silver, Vector3.ZERO, 0.9, 0.3)
	# —— 哮天犬（静态网格组合挂 root）/ the Howling Celestial Hound ——
	if with_hound:
		var dog := Node3D.new()
		dog.position = Vector3(H * 0.3, 0, H * 0.28)
		dog.rotation_degrees = Vector3(0, -30, 0)
		r["root"].add_child(dog)
		var fur := Color(0.92, 0.9, 0.86)
		var dark := Color(0.2, 0.18, 0.16)
		_cap(dog, 0.055, 0.30, Vector3(0, 0.14, 0), fur, Vector3(0, 0, 90), 0.0, 0.75)
		_sph(dog, 0.06, Vector3(0, 0.17, 0.17), fur, Vector3(1.0, 0.95, 1.0))
		_box(dog, Vector3(0.06, 0.05, 0.06), Vector3(0, 0.15, 0.23), fur, Vector3(15, 0, 0))
		_sph(dog, 0.028, Vector3(0.02, 0.15, 0.22), dark, Vector3(0.7, 0.7, 0.7))
		_sph(dog, 0.028, Vector3(-0.02, 0.15, 0.22), dark, Vector3(0.7, 0.7, 0.7))
		_box(dog, Vector3(0.015, 0.045, 0.008), Vector3(0.035, 0.23, 0.13), dark, Vector3(0, 0, 16))
		_box(dog, Vector3(0.015, 0.045, 0.008), Vector3(-0.035, 0.23, 0.13), dark, Vector3(0, 0, -16))
		for lx in [-0.045, 0.045]:
			for lz in [0.09, -0.09]:
				_cyl(dog, 0.014, 0.016, 0.1, Vector3(lx, 0.05, lz), fur, Vector3.ZERO, 0.0, 0.8, 8)
		_cyl(dog, 0.008, 0.014, 0.13, Vector3(0, 0.2, -0.16), fur, Vector3(-45, 0, 0), 0.0, 0.8, 8)
		_torus(dog, 0.045, 0.012, Vector3(0, 0.17, 0.11), Color(0.6, 0.12, 0.1), Vector3(90, 0, 0), 0.0, 0.8)
	# —— 武器：三尖两刃刀 / auto-wield the Three-Pointed Saber ——
	if armed:
		var w := load("res://assets/wp_trident_blade.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
