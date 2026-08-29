extends "res://assets/char_base.gd"
## @id   char_wangmu
## @name 王母娘娘 / Queen Mother of the West
## @category character
## @tags 西游,天庭,王母娘娘,瑶池,凤冠,蟠桃,霞帔
## @desc 瑶池王母娘娘：头戴金凤展翅凤冠、珠串垂珥，身着霞帔华服宽裙曳地，手持粉艳蟠桃，雍容华贵。Queen Mother of the West: golden phoenix crown with spreading wings and pearl strands, wide floor-length ceremonial skirt, pink peach of immortality in hand.
## @usage preload("res://assets/char_wangmu.gd").new()

@export var armed := true  ## 手持蟠桃 / holds the immortal peach

func _define() -> Dictionary:
	## 中文：体型容貌——女性身形、凤眼细眉、桃红霞帔
	## English: body & face — female figure, phoenix eyes and thin
	##          brows, rose-red ceremonial robe
	return {
		"height": 1.64, "bulk": 0.80, "shoulder_w": 0.90, "head_scale": 0.98,
		"skin": Color(0.94, 0.82, 0.70),
		"robe": Color(0.66, 0.18, 0.34), "robe2": Color(0.40, 0.09, 0.21),
		"armor_on": false,
		"hair": Color(0.04, 0.03, 0.03),
		"belt_metal": Color(0.87, 0.69, 0.28),
		"beard": "none", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——金凤冠（凤身+凤首+展翅×2+凤尾+垂珠×3×2）、
	##      宽摆曳地长裙金缘、霞帔云肩（左右云肩片+金缘+背覆）、
	##      耳坠金珠×2、手持蟠桃（粉桃+绿叶×2+短枝）。
	## English: signature parts — golden phoenix crown (body + head
	##          + spread wings ×2 + tail + hanging pearls 3×2),
	##          wider floor skirt with gold hem, cloud-shoulder cape
	##          (two panels + gold trim + back panel), gold-pearl
	##          earrings ×2, immortal peach (pink fruit + 2 leaves
	##          + stem) in hand.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.87, 0.69, 0.28)
	var red: Color = C["robe"]
	# ===== 金凤冠 / golden phoenix crown =====
	_sph(r["head"], hr * 0.11, Vector3(0, hr * 1.62, -hr * 0.15), gold, Vector3.ONE, 0.9, 0.28)
	_sph(r["head"], hr * 0.055, Vector3(0, hr * 1.70, hr * 0.02), Color(0.90, 0.20, 0.20), Vector3.ONE, 0.1, 0.4)
	for side: float in [-1.0, 1.0]:
		_box(r["head"], Vector3(hr * 0.42, hr * 0.15, hr * 0.035),
			Vector3(side * hr * 0.42, hr * 1.60, -hr * 0.18), gold, Vector3(0, 0, side * -16.0), 0.9, 0.3)
		_box(r["head"], Vector3(hr * 0.26, hr * 0.11, hr * 0.030),
			Vector3(side * hr * 0.50, hr * 1.48, -hr * 0.18), gold, Vector3(0, 0, side * -30.0), 0.9, 0.3)
	_box(r["head"], Vector3(hr * 0.05, hr * 0.55, hr * 0.03), Vector3(0, hr * 1.45, -hr * 0.55), gold, Vector3(-26, 0, 0), 0.9, 0.3)
	# 冠侧垂珠 ×3×2 / hanging pearls on both sides
	for side: float in [-1.0, 1.0]:
		for k in range(3):
			_sph(r["head"], hr * 0.04,
				Vector3(side * hr * (0.44 + k * 0.10), hr * 1.30 - k * hr * 0.22, -hr * 0.05),
				Color(0.92, 0.90, 0.86), Vector3.ONE, 0.1, 0.35)
	# ===== 宽摆曳地长裙 + 金缘 / wider floor skirt + gold hem =====
	r["skirt"].scale = Vector3(1.16, 1.8, 0.98)
	var hem := _cyl(r["hips"], H * 0.072, H * 0.078, H * 0.05, Vector3(0, -H * 0.375, 0), gold, Vector3.ZERO, 0.6, 0.5, 14)
	hem.scale.z = 0.95
	# ===== 霞帔云肩 / cloud-shoulder cape =====
	for side: float in [-1.0, 1.0]:
		_box(r["chest"], Vector3(H * 0.06, H * 0.16, H * 0.012),
			Vector3(side * H * 0.088, H * 0.075, -H * 0.01), red, Vector3(0, 0, side * -8.0))
		_box(r["chest"], Vector3(H * 0.066, H * 0.014, H * 0.013),
			Vector3(side * H * 0.088, -H * 0.008, -H * 0.01), gold, Vector3.ZERO, 0.7, 0.45)
	_box(r["chest"], Vector3(H * 0.20, H * 0.30, H * 0.008), Vector3(0, -H * 0.03, -H * 0.06), red, Vector3(4, 0, 0))
	# ===== 耳坠：金环 + 金珠 / gold earrings =====
	for side: float in [-1.0, 1.0]:
		_torus(r["head"], hr * 0.06, hr * 0.016, Vector3(side * hr * 0.95, hr * 0.76, 0), gold, Vector3(90, 0, 0), 0.9, 0.3)
		_sph(r["head"], hr * 0.05, Vector3(side * hr * 0.95, hr * 0.62, 0), Color(0.93, 0.86, 0.55), Vector3.ONE, 0.8, 0.3)
	# ===== 手持蟠桃 / the immortal peach in the right hand =====
	if armed:
		var peach := _pivot(r["hand_r"], Vector3(0, -H * 0.028, H * 0.012))
		r["peach"] = peach
		_sph(peach, H * 0.030, Vector3(0, H * 0.02, 0), Color(0.95, 0.62, 0.60), Vector3(1.0, 0.92, 0.9), 0.0, 0.5)
		_sph(peach, H * 0.008, Vector3(0, H * 0.055, 0), Color(0.35, 0.20, 0.10))
		for side: float in [-1.0, 1.0]:
			_box(peach, Vector3(H * 0.022, H * 0.010, H * 0.004),
				Vector3(side * H * 0.018, H * 0.05, 0), Color(0.22, 0.48, 0.20), Vector3(0, 0, side * -20.0))
