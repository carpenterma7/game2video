extends Node3D
## @id   animal_chicken
## @name 鸡 / Chicken
## @category animal
## @tags 动物,鸡,公鸡,母鸡,啄食
## @desc 鸡：圆身小头周期啄食、双腿细碎迈步；rooster=true 为红冠长尾大公鸡，否则为柴黄母鸡。/ Chicken: round body, small head with periodic pecking, quick tiny steps; rooster=true gives a big rooster with red crest and long sickle tail, otherwise a buff hen.
## @usage preload("res://assets/animal_chicken.gd").new()

@export var rooster := false   ## 公鸡形态 / rooster form

var _t := 0.0
var rig := {}

func _ready() -> void:
	var body_col := Color(0.78, 0.62, 0.3)    ## 母鸡柴黄 / buff hen
	var wing_col := Color(0.62, 0.46, 0.2)
	var comb_col := Color(0.85, 0.12, 0.08)
	if rooster:
		body_col = Color(0.68, 0.26, 0.12)    ## 大红袍 / russet rooster
		wing_col = Color(0.5, 0.18, 0.08)
		scale = Vector3.ONE * 1.18            ## 公鸡更大 / bigger
	# ===== 圆身 / round body
	var body := _pv(self, Vector3(0, 0.27, 0))
	rig["body"] = body
	var trunk := _sp(body, 0.13, Vector3.ZERO, body_col, Vector3(0.95, 0.92, 1.3))
	trunk.rotation_degrees.x = 6
	_sp(body, 0.09, Vector3(0, -0.03, 0.1), body_col * 1.15, Vector3(1.0, 0.95, 1.0))   # 胸 / breast
	# ===== 双翼（枢轴可扑扇）/ wings on pivots
	for side in [-1.0, 1.0]:
		var wing := _pv(body, Vector3(side * 0.1, 0.02, -0.01))
		if side < 0.0:
			rig["wing_l"] = wing
		else:
			rig["wing_r"] = wing
		var w := _sp(wing, 0.09, Vector3(side * 0.02, 0, -0.03), wing_col, Vector3(0.38, 0.7, 1.25))
		w.rotation_degrees.z = side * 12
	# ===== 尾羽 / tail feathers
	var tail := _pv(body, Vector3(0, 0.05, -0.15))
	rig["tail"] = tail
	if rooster:
		# 长镰羽三根上翘 / three long sickle feathers
		for i in range(3):
			var f := _cp(tail, 0.011, 0.34, Vector3(0, 0.03, -0.02 * i), wing_col * 0.8,
				Vector3(-38 - i * 7, 0, (i - 1) * 16), 0.0, 0.85, 6)
			f.scale.z = 0.5
		_cp(tail, 0.02, 0.16, Vector3(0, 0.02, -0.04), wing_col, Vector3(-20, 0, 0), 0.0, 0.9, 6)  # 覆羽 / coverts
	else:
		for i in range(3):
			_cp(tail, 0.018, 0.12, Vector3((i - 1) * 0.02, 0.02, -0.02), wing_col,
				Vector3(-25, 0, (i - 1) * 18), 0.0, 0.9, 6)
	# ===== 颈与头（啄食枢轴）/ neck & head pecking pivot
	var neck := _pv(body, Vector3(0, 0.1, 0.1))
	neck.rotation_degrees.x = -18
	rig["neck"] = neck
	_cp(neck, 0.034, 0.15, Vector3(0, 0.07, 0.01), body_col * 1.1, Vector3.ZERO, 0.0, 0.8, 6)
	var head := _pv(neck, Vector3(0, 0.15, 0.02))
	rig["head"] = head
	_sp(head, 0.05, Vector3.ZERO, body_col * 1.2)                                 # 头 / skull
	_cy(head, 0.004, 0.013, 0.05, Vector3(0, 0.004, 0.055), Color(0.9, 0.72, 0.12), Vector3(90, 0, 0), 0.0, 0.5, 6)  # 上喙 / upper beak
	var lowbeak := _pv(head, Vector3(0, -0.008, 0.018))
	rig["lowbeak"] = lowbeak
	_cy(lowbeak, 0.003, 0.01, 0.038, Vector3(0, 0, 0.026), Color(0.8, 0.6, 0.1), Vector3(90, 0, 0), 0.0, 0.5, 6)  # 下喙 / lower beak
	# 红冠与肉髯 / comb & wattle
	if rooster:
		for i in range(3):
			var c := _sp(head, 0.017, Vector3(0, 0.055, 0.028 - i * 0.026), comb_col, Vector3(0.5, 0.9, 0.8))
			c.rotation_degrees.z = (i - 1) * 8
	else:
		_sp(head, 0.012, Vector3(0, 0.055, 0.02), comb_col, Vector3(0.5, 0.8, 0.9))
	var wat := _cp(head, 0.011, 0.045, Vector3(0, -0.03, 0.032), comb_col, Vector3(160, 0, 0), 0.0, 0.8, 4)  # 肉髯 / wattle
	wat.scale.z = 0.6
	# 眼 / eyes
	_sp(head, 0.008, Vector3(-0.036, 0.012, 0.028), Color(0.04, 0.03, 0.02))
	_sp(head, 0.008, Vector3(0.036, 0.012, 0.028), Color(0.04, 0.03, 0.02))
	# ===== 双腿细步 / two legs with tiny steps
	for side in [-1.0, 1.0]:
		var hip := _pv(body, Vector3(side * 0.042, -0.1, 0.01))
		_sp(hip, 0.032, Vector3(0, -0.01, 0), body_col)                            # 覆羽大腿 / feathered thigh
		var shin := _pv(hip, Vector3(0, -0.045, 0))
		_cy(shin, 0.006, 0.007, 0.11, Vector3(0, -0.055, 0), Color(0.82, 0.6, 0.18), Vector3.ZERO, 0.0, 0.6, 6)
		if rooster:
			_cy(shin, 0.003, 0.006, 0.03, Vector3(side * 0.012, -0.08, -0.012), Color(0.85, 0.65, 0.2), Vector3(140, 0, 0), 0.0, 0.5, 5)  # 距 / spur
		var foot := _pv(shin, Vector3(0, -0.11, 0))
		_bx(foot, Vector3(0.042, 0.006, 0.055), Vector3(0, -0.002, 0.012), Color(0.85, 0.65, 0.2))  # 足 / foot
		_bx(foot, Vector3(0.02, 0.006, 0.018), Vector3(0, -0.002, -0.012), Color(0.85, 0.65, 0.2))
		if side < 0.0:
			rig["shin_l"] = shin
		else:
			rig["shin_r"] = shin

func _process(d: float) -> void:
	_t += d
	# 啄食节律（立方平滑下啄）/ peck rhythm with cubic-smooth dips
	var pc: float = pow(maxf(0.0, sin(_t * 1.15)), 3.0)
	rig["neck"].rotation_degrees.x = -18.0 + pc * 58.0
	rig["head"].rotation_degrees.x = -pc * 20.0
	rig["lowbeak"].rotation_degrees.x = pc * 26.0
	rig["body"].rotation_degrees.x = 6.0 + pc * 10.0
	# 不啄食时左右张望 / look around when not pecking
	rig["head"].rotation_degrees.y = sin(_t * 0.55) * 40.0 * (1.0 - pc)
	# 细碎迈步与身体轻颠 / tiny steps & body bob
	var step := _t * 2.7
	rig["shin_l"].rotation_degrees.x = maxf(0.0, sin(step)) * 24.0
	rig["shin_r"].rotation_degrees.x = maxf(0.0, sin(step + PI)) * 24.0
	rig["body"].position.y = 0.27 + absf(sin(step)) * 0.012
	rig["body"].position.x = sin(step * 0.5) * 0.008
	# 尾羽与翼微动 / tail & wing flutter
	rig["tail"].rotation_degrees.x = sin(_t * 2.0) * 6.0 + pc * 8.0
	rig["wing_l"].rotation_degrees.z = 12.0 + maxf(0.0, sin(_t * 2.6)) * 7.0
	rig["wing_r"].rotation_degrees.z = -12.0 - maxf(0.0, sin(_t * 2.6 + 0.4)) * 7.0

## ==================== 轻量网格工具 / lightweight mesh helpers ====================

func _mt(col: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.1
	return m

func _pv(p: Node, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n

func _mk(p: Node, mesh: Mesh, pos: Vector3, col: Color, rot := Vector3.ZERO,
		scl := Vector3.ONE, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.material_override = _mt(col, metal, rough)
	p.add_child(mi)
	return mi

func _bx(p: Node, sz: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	return _mk(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _sp(p: Node, r: float, pos: Vector3, col: Color, scl := Vector3.ONE, metal := 0.0, rough := 0.6) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return _mk(p, m, pos, col, Vector3.ZERO, scl, metal, rough)

func _cy(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, seg := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	return _mk(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _cp(p: Node, r: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, _seg := 12) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return _mk(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _to(p: Node, r: float, th: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.5) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r
	m.outer_radius = r + th
	return _mk(p, m, pos, col, rot, Vector3.ONE, metal, rough)
