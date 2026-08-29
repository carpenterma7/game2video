extends Node3D
## @id   animal_ox
## @name 黄牛 / Yellow Ox
## @category animal
## @tags 动物,牛,耕牛,弯角,鼻环
## @desc 黄牛：弯角（三段渐曲）、肩峰壮躯、缓慢步态、鼻环与垂皮，尾摆驱蝇。/ Yellow ox: curved three-segment horns, humped bulky body, slow plodding gait, nose ring and dewlap, tail swish.
## @usage preload("res://assets/animal_ox.gd").new()

var gait := "walk"   ## 步态 / gait
var _t := 0.0
var _ph := 0.0
var rig := {}

func _ready() -> void:
	var col := Color(0.6, 0.44, 0.22)         ## 黄毛 / tan coat
	var dark := col * 0.6
	var pale := Color(0.72, 0.58, 0.38)       ## 口鼻淡色 / pale muzzle
	var horn := Color(0.76, 0.69, 0.52)       ## 角 / horn
	var brass := Color(0.75, 0.58, 0.22)      ## 鼻环铜 / brass ring
	# ===== 壮躯（加肩峰）/ bulky body with shoulder hump
	var body := _pv(self, Vector3(0, 0.8, 0))
	rig["body"] = body
	var barrel := _cp(body, 0.3, 1.12, Vector3.ZERO, col, Vector3(90, 0, 0))
	barrel.scale.x = 1.02
	_sp(body, 0.17, Vector3(0, 0.24, 0.34), col, Vector3(0.95, 0.75, 1.0))    # 肩峰 / hump
	_sp(body, 0.29, Vector3(0, 0.02, -0.36), col, Vector3(1.0, 0.95, 1.0))    # 后臀 / rump
	# ===== 头颈 / head & neck
	_cp(body, 0.15, 0.3, Vector3(0, 0.1, 0.48), col, Vector3(70, 0, 0), 0.0, 0.75)  # 短颈 / short neck
	var head := _pv(body, Vector3(0, 0.16, 0.62))
	rig["head"] = head
	_bx(head, Vector3(0.24, 0.2, 0.28), Vector3(0, 0.0, 0.06), col)           # 颅 / skull
	_bx(head, Vector3(0.18, 0.13, 0.14), Vector3(0, -0.06, 0.24), pale)       # 口鼻 / muzzle
	_sp(head, 0.009, Vector3(-0.05, -0.05, 0.3), dark)                        # 鼻孔 / nostrils
	_sp(head, 0.009, Vector3(0.05, -0.05, 0.3), dark)
	_sp(head, 0.014, Vector3(-0.1, 0.05, 0.1), Color(0.05, 0.04, 0.03))       # 眼 / eyes
	_sp(head, 0.014, Vector3(0.1, 0.05, 0.1), Color(0.05, 0.04, 0.03))
	# 耳（横展）/ lateral ears
	for side in [-1.0, 1.0]:
		var ear := _pv(head, Vector3(side * 0.14, 0.1, 0.0))
		ear.rotation_degrees = Vector3(0, 0, side * 55)
		if side < 0.0:
			rig["ear_l"] = ear
		else:
			rig["ear_r"] = ear
		var e := _cp(ear, 0.035, 0.1, Vector3(0, 0.04, 0), col, Vector3.ZERO, 0.0, 0.85, 6)
		e.scale.z = 0.4
	# 弯角（三段渐曲外扬上挑）/ curved horns: three segments flaring up
	for side in [-1.0, 1.0]:
		var rot0 := Vector3(-8, 0, side * 42)
		var hbase := _pv(head, Vector3(side * 0.1, 0.13, 0.0))
		hbase.rotation_degrees = rot0
		var cur: Node3D = hbase
		var curves := [20.0, 26.0, 18.0]
		for i in range(3):
			var rr := 0.026 - i * 0.006
			_cy(cur, rr * 0.6, rr, 0.09, Vector3(0, 0.045, 0), horn, Vector3.ZERO, 0.1, 0.45, 8)
			var nxt := _pv(cur, Vector3(0, 0.09, 0))
			nxt.rotation_degrees = Vector3(-curves[i], 0, side * -curves[i] * 0.4)
			cur = nxt
		_sp(cur, 0.006, Vector3(0, 0.03, 0), horn.darkened(0.2), Vector3.ONE, 0.1, 0.4)  # 角尖 / horn tip
	# 鼻环 / nose ring
	var ring := _to(head, 0.032, 0.009, Vector3(0, -0.1, 0.28), brass, Vector3(90, 0, 0), 0.85, 0.3)
	ring.scale.x = 0.55
	# 垂皮（颈下松皮）/ dewlap under neck
	_bx(body, Vector3(0.26, 0.16, 0.06), Vector3(0, -0.18, 0.4), dark, Vector3(18, 0, 0))
	# ===== 尾（两段+毛球）/ tail with tuft
	var tail := _pv(body, Vector3(0, 0.14, -0.54))
	tail.rotation_degrees.x = -22
	rig["tail"] = tail
	var t1 := _pv(tail, Vector3(0, -0.2, 0))
	rig["tail2"] = t1
	_cp(tail, 0.022, 0.26, Vector3(0, -0.1, 0), dark, Vector3.ZERO, 0.0, 0.9, 6)
	_cp(t1, 0.016, 0.22, Vector3(0, -0.09, 0), dark, Vector3.ZERO, 0.0, 0.9, 6)
	_sp(t1, 0.035, Vector3(0, -0.22, 0), Color(0.12, 0.09, 0.07))             # 毛球 / tuft
	# ===== 四短腿 / four stout legs
	var defs := [["fl", -0.16, 0.36], ["fr", 0.16, 0.36], ["bl", -0.16, -0.34], ["br", 0.16, -0.34]]
	for d in defs:
		var hip := _pv(body, Vector3(d[1], -0.16, d[2]))
		_cp(hip, 0.072, 0.3, Vector3(0, -0.15, 0), col, Vector3.ZERO, 0.0, 0.75)
		var knee := _pv(hip, Vector3(0, -0.3, 0))
		_cp(knee, 0.052, 0.26, Vector3(0, -0.13, 0), col, Vector3.ZERO, 0.0, 0.75)
		_cy(knee, 0.058, 0.066, 0.1, Vector3(0, -0.29, 0), Color(0.1, 0.09, 0.08), Vector3.ZERO, 0.0, 0.55, 10)  # 蹄 / hoof
		rig["hip_" + d[0]] = hip
		rig["knee_" + d[0]] = knee

## 切换步态 / switch gait: "walk" or "idle"
func play_gait(g := "walk") -> void:
	gait = g

func _process(d: float) -> void:
	_t += d
	var rate := 1.1          ## 慢步 / plodding
	var amp := 16.0
	if gait == "idle":
		rate = 0.0
		amp = 0.0
	_ph += d * rate
	var offs := {"fl": 0.0, "br": 0.0, "fr": PI, "bl": PI}   ## 对角步 / diagonal pairs
	for key in offs:
		var o: float = offs[key]
		rig["hip_" + key].rotation_degrees.x = sin(_ph + o) * amp
		var bend: float = max(0.0, sin(_ph + o + 0.8)) * amp * 1.2
		var front: float = -1.0 if key.begins_with("f") else 1.0
		rig["knee_" + key].rotation_degrees.x = bend * front
	# 躯干缓慢起伏 / slow body sway
	rig["body"].position.y = 0.8 + absf(sin(_ph)) * 0.012
	rig["body"].rotation_degrees.x = sin(_ph) * 0.8
	# 头部低伸摆动 / head low sway
	rig["head"].rotation_degrees.x = sin(_ph * 0.5) * 4.0 - 6.0
	rig["head"].rotation_degrees.y = sin(_t * 0.4) * 5.0
	# 尾巴甩动驱蝇 / tail swish
	var swish: float = sin(_t * 2.2) * (18.0 if sin(_t * 0.5) > 0.2 else 5.0)
	rig["tail"].rotation_degrees.z = swish
	rig["tail2"].rotation_degrees.z = swish * 0.6
	# 耳朵偶尔抖动 / occasional ear flick
	var flick: float = max(0.0, sin(_t * 1.3) - 0.9) * 40.0
	rig["ear_l"].rotation_degrees.z = -55.0 - flick
	rig["ear_r"].rotation_degrees.z = 55.0 + flick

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
