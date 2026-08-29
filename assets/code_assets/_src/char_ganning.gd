extends "res://assets/char_base.gd"
## @id   char_ganning
## @name 甘宁 / Gan Ning
## @category character
## @tags 三国,东吴,锦帆贼,百骑劫魏营,铜铃,鸟羽,铁索链
## @desc 锦帆贼出身的东吴斗将：头插鸟翎、腰悬铜铃，铃声起处铁索横江。The river pirate turned Wu champion: bird feathers in his headband, bronze bells at his waist — where the bells ring, the iron chain swings.
## @usage preload("res://assets/char_ganning.gd").new()

@export var armed := true  ## 自动佩戴铁索链 / auto-wield the iron chain

func _define() -> Dictionary:
	## 中文：体型容貌——剽悍水贼、环眼锐利、青碧锦衣披风
	## English: body & face — fierce river raider, round sharp eyes, teal
	return {
		"height": 1.86, "bulk": 1.05, "shoulder_w": 1.05, "head_scale": 1.0,
		"skin": Color(0.80, 0.60, 0.42),
		"robe": Color(0.10, 0.36, 0.38), "robe2": Color(0.05, 0.20, 0.22),
		"armor": Color(0.35, 0.33, 0.30), "metal": 0.5,
		"hair": Color(0.07, 0.05, 0.04),
		"belt_metal": Color(0.72, 0.56, 0.20),
		"beard": "short", "brow": "angled", "eye": "round",
		"headwear": "band", "cape": true,
	}

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——腰间铜铃阵列×5（吊环+铃体+铃舌）、
	##      头插鸟翎×2、颈间锦巾、束臂绳×2、腰带铜扣、短打下摆；
	##      剪影为铃响羽扬的锦帆豪贼。
	## English: signature parts — bronze bell array x5 at the waist
	##          (loop + body + clapper), bird feathers x2 in the
	##          headband, neck kerchief, arm bindings x2, bronze belt
	##          buckle, short skirt; silhouette: the jingling,
	##          feathered river pirate.
	var H := float(C["height"])
	var B := float(C["bulk"])
	var hr := H * 0.062 * float(C["head_scale"])
	var bronze := Color(0.72, 0.54, 0.18)
	var teal: Color = C["robe"]
	var leather := Color(0.30, 0.20, 0.11)
	# —— 短打：裙摆收短 / shorten the robe skirt ——
	r["skirt"].scale.y = 0.85
	# —— 腰间铜铃阵列 ×5 / bronze bell array at the waist ——
	var bell_row := _pivot(r["hips"], Vector3(0, -H * 0.020, 0))
	r["bells"] = bell_row
	for i in range(5):
		var a := (i - 2.0) * 0.34
		var rr := H * 0.092 * B
		var bp := Vector3(sin(a) * rr, 0.0, cos(a) * rr)
		_torus(bell_row, H * 0.006, H * 0.003, bp + Vector3(0, H * 0.012, 0), bronze, Vector3.ZERO, 0.9, 0.3)
		_sph(bell_row, H * 0.011, bp, bronze, Vector3.ONE, 0.9, 0.3)
		_sph(bell_row, H * 0.005, bp + Vector3(0, -H * 0.010, 0), bronze * 0.7, Vector3.ONE, 0.9, 0.3)
	# —— 头插鸟翎 ×2（翎杆+翎尖）/ bird feathers in the headband ——
	for side: float in [-1.0, 1.0]:
		var feather := _cap(r["head"], hr * 0.045, hr * 1.9, Vector3(side * hr * 0.30, hr * 1.25, -hr * 0.15), Color(0.20, 0.16, 0.30), Vector3(-22, 0, side * 16), 0.0, 0.8, 5)
		feather.scale.z = 0.5
		_sph(r["head"], hr * 0.06, Vector3(side * hr * 0.55, hr * 2.05, -hr * 0.48), Color(0.90, 0.72, 0.20), Vector3(0.8, 1.2, 0.5))
	# —— 颈间锦巾（围脖+垂巾角）/ neck kerchief ——
	_cyl(r["neck"], hr * 0.30, hr * 0.40, H * 0.03, Vector3(0, -H * 0.005, 0), teal, Vector3.ZERO, 0.0, 0.9, 12)
	_cap(r["neck"], hr * 0.10, H * 0.06, Vector3(hr * 0.20, -H * 0.03, hr * 0.32), teal, Vector3(30, 0, 0), 0.0, 0.9, 6)
	# —— 束臂绳 ×2 / arm bindings ——
	_torus(r["arm_l"], H * 0.029, H * 0.008, Vector3(0, -H * 0.048, 0), leather)
	_torus(r["arm_r"], H * 0.029, H * 0.008, Vector3(0, -H * 0.048, 0), leather)
	# —— 腰带铜扣 / bronze belt buckle ——
	_box(r["hips"], Vector3(H * 0.026, H * 0.022, H * 0.012), Vector3(0, -H * 0.020, H * 0.094), bronze, Vector3.ZERO, 0.85, 0.3)
	# —— 武器：铁索链 / auto-wield the iron chain ——
	if armed:
		var w := load("res://assets/wp_iron_chain.gd")
		if w:
			var wp: Node3D = w.new()
			weapon_anchor.add_child(wp)
