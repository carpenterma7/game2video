extends "res://assets/char_base.gd"
## @id   char_zuoci
## @name 左慈 / Zuo Ci
## @category character
## @tags 三国,仙道,方士,鹤发,道袍,拂尘,仙气
## @desc 乌角先生：鹤发童颜的仙道，灰白道袍宽袖飘然，手持白丝拂尘戏曹。Master Black Ox-Horn: an immortal daoist with crane-white hair, flowing gray robe with billowing sleeves and a white-horse-whisk in hand.
## @usage preload("res://assets/char_zuoci.gd").new()

func _define() -> Dictionary:
	## 中文：体型容貌——清瘦仙风、鹤发白须、道髻布巾
	## English: body & face — lean immortal bearing, crane-white hair and beard, daoist topknot
	return {
		"height": 1.74, "bulk": 0.88, "shoulder_w": 0.95, "head_scale": 0.98,
		"skin": Color(0.93, 0.85, 0.75),
		"robe": Color(0.74, 0.76, 0.78), "robe2": Color(0.52, 0.54, 0.58),
		"armor_on": false,
		"hair": Color(0.88, 0.89, 0.90),
		"belt_metal": Color(0.60, 0.50, 0.32),
		"beard": "long", "brow": "thin", "eye": "phoenix",
		"headwear": "bun",
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——白丝拂尘（木柄+金环+丝束×7，挂右手）、
	##      仙气宽袖×2（喇叭锥袖）与袖缘、腰间丝绦垂穗、
	##      道髻木簪与胸前鹤纹（V 形纹线×2）；
	##      剪影为宽袖白须执拂尘的仙道。
	## English: signature parts — white silk whisk (wood handle +
	##          gold ring + 7 strands, on the right hand), billowing
	##          flared sleeves x2 with trims, waist sash with tassel,
	##          daoist hairpin and crane-pattern V lines x2 on the
	##          chest; silhouette: wide-sleeved immortal with a whisk.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var robe_col: Color = C["robe"]
	var trim: Color = C["robe2"]
	var wood := Color(0.45, 0.30, 0.16)
	var gold: Color = C["belt_metal"]
	var silk := Color(0.94, 0.95, 0.92)
	# —— 白丝拂尘（挂右手）/ white silk whisk on the right hand ——
	var whisk := _pivot(weapon_anchor, Vector3.ZERO)
	whisk.rotation_degrees = Vector3(12, 0, 6)
	r["whisk"] = whisk
	_cap(whisk, H * 0.007, H * 0.30, Vector3(0, H * 0.10, 0), wood, Vector3(6, 0, 0), 0.0, 0.6, 6)
	_cyl(whisk, H * 0.009, H * 0.007, H * 0.020, Vector3(0, H * 0.24, 0), gold, Vector3.ZERO, 0.8, 0.3, 8)
	for i: int in range(7):
		var sa := (i - 3) * 0.16
		_cap(whisk, H * 0.004, H * 0.17,
			Vector3(sin(sa) * H * 0.020, H * 0.14, cos(sa) * H * 0.020), silk,
			Vector3(10.0 + sin(sa) * 30.0, 0, cos(sa) * 30.0), 0.0, 0.85, 4)
	# —— 仙气宽袖 ×2（喇叭锥袖+袖缘）/ billowing flared sleeves ——
	_cyl(r["elbow_l"], H * 0.018, H * 0.050, H * 0.15, Vector3(0, -H * 0.150, 0), robe_col)
	_cyl(r["elbow_r"], H * 0.018, H * 0.050, H * 0.15, Vector3(0, -H * 0.150, 0), robe_col)
	_cyl(r["elbow_l"], H * 0.051, H * 0.050, H * 0.012, Vector3(0, -H * 0.222, 0), trim)
	_cyl(r["elbow_r"], H * 0.051, H * 0.050, H * 0.012, Vector3(0, -H * 0.222, 0), trim)
	# —— 腰间丝绦 + 垂穗 / waist sash with tassel ——
	_box(r["hips"], Vector3(H * 0.018, H * 0.040, H * 0.010), Vector3(0, 0, H * 0.068), gold)
	_cap(r["hips"], H * 0.006, H * 0.09, Vector3(H * 0.014, -H * 0.05, H * 0.064), gold, Vector3(6, 0, -6), 0.0, 0.7, 5)
	# —— 道髻木簪 / daoist hairpin ——
	_cyl(r["head"], hr * 0.014, hr * 0.014, hr * 1.1, Vector3(0, hr * 1.34, -hr * 0.20), wood, Vector3(0, 0, 80), 0.0, 0.6, 6)
	# —— 胸前鹤纹（V 形纹线 ×2）/ crane-pattern V lines ——
	for i: int in range(2):
		var dy := H * (0.10 - i * 0.05)
		_box(r["chest"], Vector3(H * 0.075, H * 0.006, H * 0.006),
			Vector3(0, dy, H * 0.075), trim, Vector3(0, 0, 0), 0.2, 0.6)
		_box(r["chest"], Vector3(H * 0.075, H * 0.006, H * 0.006),
			Vector3(0, dy - H * 0.02, H * 0.075), trim, Vector3(0, 0, 18), 0.2, 0.6)

func _process(d: float) -> void:
	## 中文：基类姿态之上拂尘轻摆 / base pose plus whisk sway
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	if rig.has("whisk"):
		rig["whisk"].rotation_degrees.z = 6.0 + sin(t * 1.7) * 6.0
		rig["whisk"].rotation_degrees.x = 12.0 + sin(t * 1.1) * 4.0
