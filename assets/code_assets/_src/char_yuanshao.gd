extends "res://assets/char_base.gd"
## @id   char_yuanshao
## @name 袁绍 / Yuan Shao
## @category character
## @tags 三国,河北,诸侯盟主,金冠锦袍,仪表堂堂,长剑
## @desc 河北盟主：华贵诸侯金冠锦袍，仪表堂堂而色厉胆薄，手持长剑。Lord of Hebei: a splendid vassal in gold crown and brocade robe, dignified in bearing but shallow in nerve, wielding the straight sword.
## @usage preload("res://assets/char_yuanshao.gd").new()

@export var armed := true  ## 自动佩戴长剑 / auto-wield the straight sword

func _define() -> Dictionary:
	## 中文：体型容貌——仪表堂堂、锦袍金甲、进贤冠美髯
	## English: body & face — dignified bearing, brocade robe and gold armor, scholar crown with a neat goatee
	return {
		"height": 1.88, "bulk": 1.05, "shoulder_w": 1.04, "head_scale": 1.0,
		"skin": Color(0.91, 0.78, 0.64),
		"robe": Color(0.44, 0.15, 0.28), "robe2": Color(0.26, 0.08, 0.17),
		"armor": Color(0.62, 0.50, 0.26), "metal": 0.70,
		"hair": Color(0.05, 0.04, 0.03),
		"belt_metal": Color(0.84, 0.66, 0.26),
		"beard": "goatee", "brow": "thick", "eye": "phoenix",
		"headwear": "crown",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——金冠缘饰（冠口金箍+冠顶金边+冠顶宝珠）、
	##      锦袍大襟×2、腰间玉带钩与绦带、锦护腕×2、
	##      裙摆金缘×3 与胸前玉佩；剪影为金冠紫袍的诸侯。
	## English: signature parts — gold crown trims (rim + top edge +
	##          top gem), brocade lapels x2, jade belt hook with sash,
	##          brocade bracers x2, gold hem plates x3 and a chest jade
	##          pendant; silhouette: a gold-crowned vassal in purple.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold: Color = C["belt_metal"]
	var brocade: Color = C["robe"]
	var armorc: Color = C["armor"]
	# —— 金冠缘饰：冠口金箍 / gold crown rim ——
	_cyl(r["head"], hr * 0.96, hr * 0.98, hr * 0.06,
		Vector3(0, hr * 1.14, -hr * 0.12), gold, Vector3.ZERO, 0.85, 0.3, 12)
	# —— 冠顶金边 / gold crown top edge ——
	_box(r["head"], Vector3(hr * 1.32, hr * 0.04, hr * 0.92),
		Vector3(0, hr * 1.58, -hr * 0.18), gold, Vector3.ZERO, 0.85, 0.3)
	# —— 冠顶宝珠 / crown top gem ——
	_sph(r["head"], hr * 0.07, Vector3(0, hr * 1.64, -hr * 0.10), Color(0.55, 0.16, 0.42), Vector3.ONE, 0.2, 0.3)
	# —— 锦袍大襟 ×2 / brocade crossed lapels ——
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010),
		Vector3(-H * 0.045, H * 0.01, H * 0.055), brocade, Vector3(0, 0, 26))
	_box(r["chest"], Vector3(H * 0.030, H * 0.26, H * 0.010),
		Vector3(H * 0.045, H * 0.01, H * 0.055), brocade, Vector3(0, 0, -26))
	# —— 腰间玉带钩 + 绦带 / jade belt hook with sash ——
	_sph(r["hips"], H * 0.016, Vector3(0, 0, H * 0.092), gold, Vector3.ONE, 0.9, 0.25)
	_box(r["hips"], Vector3(H * 0.014, H * 0.11, H * 0.008),
		Vector3(-H * 0.05, -H * 0.02, H * 0.078), gold, Vector3(0, 0, -14))
	# —— 锦护腕 ×2 / brocade bracers ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.022, H * 0.040, Vector3(0, -H * 0.135, 0), armorc, Vector3.ZERO, 0.8, 0.35)
	_cyl(r["elbow_r"], H * 0.024, H * 0.022, H * 0.040, Vector3(0, -H * 0.135, 0), armorc, Vector3.ZERO, 0.8, 0.35)
	# —— 裙摆金缘 ×3 / gold hem plates ——
	for i: int in range(3):
		var px := (i - 1) * H * 0.055
		var pz: float = H * 0.092 - abs(px) * 0.30
		_box(r["hips"], Vector3(H * 0.050, H * 0.016, H * 0.012),
			Vector3(px, -H * 0.115, pz), gold, Vector3.ZERO, 0.8, 0.4)
	# —— 胸前玉佩 / chest jade pendant ——
	_sph(r["chest"], H * 0.014, Vector3(0, H * 0.005, H * 0.078), Color(0.55, 0.78, 0.62), Vector3(0.9, 0.9, 0.35), 0.1, 0.3)
	# —— 高冠叠梁 ×2：盟主的高冠剪影 / stacked crown beams — the leader's tall hat
	_tall_crown_beams(r, 2)
	# —— 紫红大披风：盟主的华贵剪影 / purple big cape — the alliance lord's pomp
	_big_cape(r, C["robe2"])
	# —— 武器：长剑 / auto-wield the straight sword ——
	if armed:
		var w := load("res://assets/wp_straight_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
