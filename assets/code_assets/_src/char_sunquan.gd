extends "res://assets/char_base.gd"
## @id   char_sunquan
## @name 孙权 / Sun Quan
## @category character
## @tags 三国,东吴,君主,碧眼紫髯,古锭刀
## @desc 江东之主：碧目紫髯、肤色微沉，深蓝锦袍银甲，手持古锭刀。Lord of Jiangdong: cyan-green eyes and purple beard, bronze-toned skin, deep blue robe with steel armor, wielding the Ancient Ingot Saber.
## @usage preload("res://assets/char_sunquan.gd").new()

@export var armed := true  ## 自动佩戴古锭刀 / auto-wield the Ancient Ingot Saber

func _define() -> Dictionary:
	## 中文：体型容貌——碧眼紫髯、肤色微沉、蓝袍银甲
	## English: body & face — cyan eyes, purple beard, bronze-toned skin, blue robe
	return {
		"height": 1.82, "bulk": 1.02, "shoulder_w": 1.05, "head_scale": 1.0,
		"skin": Color(0.82, 0.61, 0.45),
		"robe": Color(0.10, 0.18, 0.34), "robe2": Color(0.05, 0.09, 0.18),
		"armor": Color(0.32, 0.30, 0.34), "metal": 0.75,
		"hair": Color(0.28, 0.13, 0.30),
		"belt_metal": Color(0.80, 0.64, 0.28),
		"beard": "purple", "brow": "angled", "eye": "normal",
		"headwear": "band",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——碧目虹膜环 ×2、紫金束发箍与金翅、
	##      吞头肩、青玉护心镜、玉带钩与靴缘；剪影为紫髯碧目
	##      蓝袍君主。
	## English: signature parts — cyan iris rings on both eyes, purple-gold
	##          hairband with wings, beast pauldrons, jade heart mirror,
	##          belt hook and boot cuffs; silhouette: a blue-robed lord
	##          with purple beard and cyan eyes.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.80, 0.64, 0.28)
	var jade := Color(0.35, 0.62, 0.55)
	var cyan := Color(0.20, 0.70, 0.60)
	var armor: Color = C["armor"]
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 碧目：瞳周青碧虹膜环 ×2 / cyan iris rings around the pupils ——
	_torus(r["eye_l"], hr * 0.050, hr * 0.030, Vector3(0, 0, hr * 0.088), cyan, Vector3(90, 0, 0), 0.1, 0.35)
	_torus(r["eye_r"], hr * 0.050, hr * 0.030, Vector3(0, 0, hr * 0.088), cyan, Vector3(90, 0, 0), 0.1, 0.35)
	# —— 紫金束发箍 + 前额饰 + 金翅 ×2 / purple-gold hairband + wings ——
	_cyl(r["head"], hr * 0.99, hr * 1.03, hr * 0.18, Vector3(0, hr * 1.08, 0), gold, Vector3.ZERO, 0.85, 0.3, 14)
	_box(r["head"], Vector3(hr * 0.22, hr * 0.16, hr * 0.08), Vector3(0, hr * 1.10, hr * 0.90), jade)
	_box(r["head"], Vector3(hr * 0.06, hr * 0.42, hr * 0.04), Vector3(-hr * 0.95, hr * 1.15, -hr * 0.10), gold, Vector3(0, 0, -30), 0.85, 0.3)
	_box(r["head"], Vector3(hr * 0.06, hr * 0.42, hr * 0.04), Vector3(hr * 0.95, hr * 1.15, -hr * 0.10), gold, Vector3(0, 0, 30), 0.85, 0.3)
	# —— 兽面吞头肩 ×2 / beast pauldrons ——
	for side in [-1.0, 1.0]:
		_sph(r["chest"], H * 0.042 * B, Vector3(side * sh_x, H * 0.075, 0), armor, Vector3(1.15, 0.85, 1.15), 0.75, 0.45)
		_sph(r["chest"], H * 0.010, Vector3(side * sh_x, H * 0.086, H * 0.038), gold, Vector3.ONE, 0.9, 0.25)
	# —— 青玉护心镜 / jade heart mirror ——
	_cyl(r["chest"], H * 0.028, H * 0.028, H * 0.012, Vector3(0, H * 0.045, H * 0.078), jade, Vector3(90, 0, 0), 0.2, 0.25, 12)
	# —— 腰间玉带钩 / jade belt hook ——
	_sph(r["hips"], H * 0.014, Vector3(0, 0, H * 0.090), jade, Vector3.ONE, 0.1, 0.35)
	# —— 靴筒翻缘 ×2 / boot cuffs ——
	for sfx in ["l", "r"]:
		_cyl(r["knee_" + sfx], H * 0.030, H * 0.028, H * 0.04, Vector3(0, -H * 0.19, 0), C["robe2"])
	# —— 深蓝大披风：江东之主的稳重剪影 / deep-blue big cape — the lord's poise
	_big_cape(r, C["robe2"])
	# —— 武器：古锭刀 / auto-wield the ancient ingot saber ——
	if armed:
		var w := load("res://assets/wp_ancient_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
