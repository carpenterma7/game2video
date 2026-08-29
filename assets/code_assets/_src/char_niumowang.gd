extends "res://assets/char_base.gd"
## @id   char_niumowang
## @name 牛魔王 / Bull Demon King
## @category character
## @tags 西游,牛魔王,平天大圣,牛角,鼻环,铁甲,混铁棍
## @desc 平天大圣牛魔王：巨弯白角牛头、金环穿鼻、宽鼻阔口、身披重铁甲、手提混铁棍，魔威滔天。The Bull Demon King: massive curved white horns, gold nose ring, broad muzzle, heavy iron armor, wielding the cast-iron rod.
## @usage preload("res://assets/char_niumowang.gd").new()

@export var armed := true  ## 手提混铁棍 / auto-wield the iron rod

func _define() -> Dictionary:
	## 中文：体型容貌——巨躯牛魔、棕红肤色、重铁甲、怒眉环眼
	## English: body & face — huge demon build, reddish-brown bull
	##          skin, heavy iron armor, angry brows
	return {
		"height": 2.02, "bulk": 1.40, "shoulder_w": 1.16, "head_scale": 1.10,
		"skin": Color(0.52, 0.32, 0.22),
		"robe": Color(0.20, 0.10, 0.08), "robe2": Color(0.12, 0.06, 0.05),
		"armor": Color(0.26, 0.25, 0.27), "metal": 0.85,
		"armor_on": true,
		"hair": Color(0.10, 0.07, 0.05),
		"belt_metal": Color(0.70, 0.54, 0.20),
		"beard": "none", "brow": "angled", "eye": "round",
		"headwear": "none",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——巨弯白角×2（主角干+弯尖+角根环）、
	##      宽鼻牛吻（吻部+鼻孔×2+金鼻环）、牛耳×2、
	##      胸口铆钉×2、兽面腰带扣、护腕×2；手提混铁棍。
	## English: signature parts — massive white curved horns ×2
	##          (shaft + curved tip + base ring), broad bovine
	##          muzzle (snout + nostrils ×2 + gold nose ring),
	##          bull ears ×2, chest rivets ×2, beast-face buckle,
	##          bracers ×2; auto-wields the iron rod.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var horn_col := Color(0.90, 0.85, 0.78)
	# ===== 巨弯白角 ×2 / massive white curved horns ×2 =====
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * hr * 0.62, hr * 1.38, -hr * 0.10)
		_cyl(r["head"], hr * 0.075, hr * 0.17, hr * 1.15,
			base + Vector3(side * hr * 0.20, hr * 0.44, 0), horn_col, Vector3(-4, 0, side * -26.0), 0.15, 0.5, 10)
		_cap(r["head"], hr * 0.070, hr * 1.0,
			base + Vector3(side * hr * 0.58, hr * 1.05, hr * 0.10), horn_col, Vector3(12, 0, side * -58.0), 0.15, 0.5, 8)
		_torus(r["head"], hr * 0.17, hr * 0.030, base, Color(0.45, 0.30, 0.18), Vector3.ZERO, 0.1, 0.6)
	# ===== 宽鼻牛吻：吻部 + 鼻孔×2 + 金鼻环 / broad muzzle =====
	_sph(r["head"], hr * 0.58, Vector3(0, hr * 0.42, hr * 0.58), Color(0.42, 0.26, 0.18), Vector3(1.55, 0.85, 1.0))
	_sph(r["head"], hr * 0.07, Vector3(-hr * 0.20, hr * 0.40, hr * 1.05), Color(0.20, 0.10, 0.08))
	_sph(r["head"], hr * 0.07, Vector3(hr * 0.20, hr * 0.40, hr * 1.05), Color(0.20, 0.10, 0.08))
	_torus(r["head"], hr * 0.17, hr * 0.030, Vector3(0, hr * 0.30, hr * 1.06), Color(0.78, 0.60, 0.22), Vector3(90, 0, 0), 0.9, 0.35)
	# ===== 牛耳 ×2 / bull ears ×2 =====
	for side: float in [-1.0, 1.0]:
		_cyl(r["head"], 0.0, hr * 0.13, hr * 0.34,
			Vector3(side * hr * 1.00, hr * 1.10, -hr * 0.05), Color(0.40, 0.24, 0.17), Vector3(0, 0, side * -62.0), 0.0, 0.6, 6)
	# ===== 胸口铆钉 ×2 / chest rivets ×2 =====
	_sph(r["chest"], H * 0.012, Vector3(-H * 0.045, H * 0.085, H * 0.062), Color(0.16, 0.15, 0.16), Vector3.ONE, 0.8, 0.4)
	_sph(r["chest"], H * 0.012, Vector3(H * 0.045, H * 0.085, H * 0.062), Color(0.16, 0.15, 0.16), Vector3.ONE, 0.8, 0.4)
	# ===== 兽面腰带扣 / beast-face belt buckle =====
	_box(r["hips"], Vector3(0.05, 0.04, 0.012), Vector3(0, 0, H * 0.080), Color(0.20, 0.16, 0.10))
	_sph(r["hips"], H * 0.012, Vector3(-H * 0.012, 0, H * 0.086), Color(0.78, 0.60, 0.22))
	_sph(r["hips"], H * 0.012, Vector3(H * 0.012, 0, H * 0.086), Color(0.78, 0.60, 0.22))
	# ===== 护腕 ×2 / bracers ×2 =====
	for side: float in [-1.0, 1.0]:
		var key := "elbow_l" if side < 0.0 else "elbow_r"
		_cyl(r[key], H * 0.030, H * 0.035, H * 0.08, Vector3(0, -H * 0.115, 0), C["armor"], Vector3.ZERO, 0.85, 0.4, 10)
	# ===== 手提混铁棍 / auto-wield the iron rod =====
	if armed:
		var w := load("res://assets/wp_iron_rod.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
