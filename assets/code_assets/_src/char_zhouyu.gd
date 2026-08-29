extends "res://assets/char_base.gd"
## @id   char_zhouyu
## @name 周瑜 / Zhou Yu
## @category character
## @tags 三国,东吴,儒将,都督,古锭刀,雄姿英发
## @desc 江东大都督：儒将俊美、雄姿英发，金凤翅盔月白锦袍靛蓝披风，短髯俊朗，手持古锭刀。The dashing commander of Jiangdong: handsome young general in a phoenix-wing gold helm, pale robe and indigo cape, wielding the Ancient Ingot Saber.
## @usage preload("res://assets/char_zhouyu.gd").new()

@export var armed := true  ## 自动佩戴古锭刀 / auto-wield the Ancient Ingot Saber

func _define() -> Dictionary:
	## 中文：体型容貌——儒将俊美、短髯、凤翅金盔、披风
	## English: body & face — handsome scholar-general, short beard, phoenix helm, cape
	return {
		"height": 1.86, "bulk": 0.95, "shoulder_w": 1.02, "head_scale": 1.0,
		"skin": Color(0.92, 0.79, 0.65),
		"robe": Color(0.80, 0.84, 0.88), "robe2": Color(0.18, 0.28, 0.42),
		"armor": Color(0.70, 0.72, 0.76), "metal": 0.70,
		"hair": Color(0.09, 0.07, 0.05),
		"belt_metal": Color(0.80, 0.64, 0.28),
		"beard": "short", "brow": "thin", "eye": "phoenix",
		"headwear": "phoenix", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——盔顶红缨、披风肩扣与缘边、胸前云纹金线、
	##      腰间绦带流苏、银护腕与大襟缘条；剪影为金翅盔白袍
	##      蓝披风的儒将。
	## English: signature parts — red helm plume, cape clasps and trim,
	##          chest cloud-pattern gold lines, waist ribbon with tassel,
	##          silver bracers and lapel trims; silhouette: gold-winged
	##          helm, pale robe, indigo cape.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.82, 0.66, 0.26)
	var indigo: Color = C["robe2"]
	var pale: Color = C["robe"]
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# —— 盔顶红缨 / red plume orb on the helm ——
	_sph(r["head"], hr * 0.11, Vector3(0, hr * 1.44, 0), Color(0.65, 0.12, 0.10))
	# —— 披风肩扣 ×2 / cape clasps ——
	_sph(r["chest"], H * 0.012, Vector3(-sh_x * 0.72, H * 0.065, -H * 0.030), gold, Vector3.ONE, 0.9, 0.25)
	_sph(r["chest"], H * 0.012, Vector3(sh_x * 0.72, H * 0.065, -H * 0.030), gold, Vector3.ONE, 0.9, 0.25)
	# —— 披风外中缝缘边 / cape back center trim ——
	_box(r["chest"], Vector3(H * 0.014, H * 0.30, H * 0.005), Vector3(0, -H * 0.10, -H * 0.062), gold, Vector3.ZERO, 0.7, 0.5)
	# —— 胸前云纹金线 ×3 / chest cloud-pattern gold lines ——
	for i in range(3):
		var yy := H * (0.088 - i * 0.036)
		_box(r["chest"], Vector3(H * 0.09, H * 0.010, H * 0.008), Vector3(0, yy, H * 0.072), gold, Vector3(0, 0, 4 - i * 4), 0.8, 0.4)
	# —— 腰间绦带 + 流苏 / waist ribbon with tassels ——
	_box(r["hips"], Vector3(H * 0.014, H * 0.12, H * 0.008), Vector3(-H * 0.045, -H * 0.02, H * 0.075), gold, Vector3(0, 0, -14))
	_cap(r["hips"], H * 0.006, H * 0.05, Vector3(-H * 0.055, -H * 0.08, H * 0.072), gold, Vector3(8, 0, 0), 0.0, 0.7, 5)
	_cap(r["hips"], H * 0.006, H * 0.04, Vector3(-H * 0.038, -H * 0.07, H * 0.078), gold, Vector3(8, 0, -10), 0.0, 0.7, 5)
	# —— 银护腕 ×2 / silver bracers ——
	_cyl(r["elbow_l"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), C["armor"], Vector3.ZERO, 0.8, 0.35)
	_cyl(r["elbow_r"], H * 0.024, H * 0.022, H * 0.045, Vector3(0, -H * 0.135, 0), C["armor"], Vector3.ZERO, 0.8, 0.35)
	# —— 大襟与靛蓝缘条 ×2 / lapels with indigo trims ——
	_box(r["chest"], Vector3(H * 0.026, H * 0.24, H * 0.010), Vector3(-H * 0.038, H * 0.005, H * 0.052), pale, Vector3(0, 0, 24))
	_box(r["chest"], Vector3(H * 0.026, H * 0.24, H * 0.010), Vector3(H * 0.038, H * 0.005, H * 0.052), pale, Vector3(0, 0, -24))
	_box(r["chest"], Vector3(H * 0.008, H * 0.24, H * 0.012), Vector3(-H * 0.052, H * 0.005, H * 0.056), indigo)
	_box(r["chest"], Vector3(H * 0.008, H * 0.24, H * 0.012), Vector3(H * 0.052, H * 0.005, H * 0.056), indigo)
	# —— 武器：古锭刀 / auto-wield the ancient ingot saber ——
	if armed:
		var w := load("res://assets/wp_ancient_sword.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
