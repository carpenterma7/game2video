extends Node3D
## @id   animal_horse
## @name 战马 / War Horse
## @category animal
## @tags 动物,坐骑,马,赤兔,骑战
## @desc 战马：四腿枢轴蹄行（walk 小跑/gallop 飞驰两步态）、鬃毛马尾多段摆动、马鞍辔头、rider_anchor 骑手挂点；red_hare 赤兔形态火红高大。/ War horse: four pivoted legs (walk trot & gallop gaits), swaying segmented mane & tail, saddle & bridle, rider_anchor on the back; red_hare gives a taller fire-red Chibi mare.
## @usage preload("res://assets/animal_horse.gd").new()

@export var fur_color := Color(0.45, 0.3, 0.18)   ## 毛色 / coat color
@export var red_hare := false                     ## 赤兔形态 / Red Hare mode

var rider_anchor: Node3D   ## 骑手挂点（马背）/ rider mount point on the back
var gait := "walk"         ## 当前步态 / current gait
var _t := 0.0
var _ph := 0.0
var rig := {}

func _ready() -> void:
	var col := fur_color
	var mane_col := Color(0.14, 0.1, 0.08)
	if red_hare:
		col = Color(0.8, 0.2, 0.05)          ## 赤兔火红 / fire red
		mane_col = Color(0.45, 0.08, 0.03)
		scale = Vector3.ONE * 1.14           ## 更高大 / taller
	var dark := col * 0.55
	var leather := Color(0.5, 0.14, 0.1)
	# ===== 躯干 / trunk
	var body := _pv(self, Vector3(0, 1.02, 0))
	rig["body"] = body
	var barrel := _cp(body, 0.27, 1.0, Vector3.ZERO, col, Vector3(90, 0, 0))
	barrel.scale.x = 0.92
	_sp(body, 0.29, Vector3(0, 0.02, 0.42), col, Vector3(0.95, 0.92, 1.0))    # 前胸 / chest
	_sp(body, 0.28, Vector3(0, 0.04, -0.38), col, Vector3(0.95, 0.92, 1.0))   # 后臀 / rump
	# ===== 颈与头 / neck & head
	var neck := _pv(body, Vector3(0, 0.2, 0.5))
	neck.rotation_degrees.x = 45
	rig["neck"] = neck
	_cp(neck, 0.12, 0.5, Vector3(0, 0.24, 0), col, Vector3.ZERO, 0.0, 0.7)
	_cp(neck, 0.14, 0.3, Vector3(0, 0.42, 0.06), col, Vector3.ZERO, 0.0, 0.7)  # 颈根粗壮 / thick neck base
	var head := _pv(neck, Vector3(0, 0.54, 0.1))
	rig["head"] = head
	_sp(head, 0.095, Vector3(0, 0.05, -0.02), col, Vector3(0.82, 1.0, 1.05))
	var muzzle := _cp(head, 0.055, 0.17, Vector3(0, 0.01, 0.15), col, Vector3(90, 0, 0), 0.0, 0.7)
	muzzle.scale.x = 0.8
	_sp(head, 0.01, Vector3(-0.026, 0.025, 0.21), dark)   # 鼻孔 / nostrils
	_sp(head, 0.01, Vector3(0.026, 0.025, 0.21), dark)
	_sp(head, 0.014, Vector3(-0.066, 0.075, 0.045), Color(0.04, 0.03, 0.03))  # 眼 / eyes
	_sp(head, 0.014, Vector3(0.066, 0.075, 0.045), Color(0.04, 0.03, 0.03))
	if red_hare:
		_sp(head, 0.02, Vector3(0, 0.06, 0.075), Color(0.93, 0.9, 0.86), Vector3(0.9, 4.0, 0.5))  # 白面部条纹 / white blaze
	# 耳（枢轴可颤动）/ ears on pivots
	for side in [-1.0, 1.0]:
		var ear := _pv(head, Vector3(side * 0.045, 0.14, -0.04))
		ear.rotation_degrees = Vector3(-12, 0, side * 18)
		if side < 0.0:
			rig["ear_l"] = ear
		else:
			rig["ear_r"] = ear
		_cy(ear, 0.006, 0.017, 0.075, Vector3(0, 0.035, 0), col, Vector3.ZERO, 0.0, 0.7, 8)
	# ===== 鬃毛（颈上多段）/ segmented mane along neck crest
	for i in range(5):
		var mp := _pv(neck, Vector3(0, 0.1 + i * 0.105, -0.105))
		mp.rotation_degrees.x = 22
		rig["mane_" + str(i)] = mp
		var seg := _cp(mp, 0.023, 0.15, Vector3(0, 0.055, 0), mane_col, Vector3.ZERO, 0.0, 0.95, 6)
		seg.scale.z = 0.55
	_cp(head, 0.02, 0.09, Vector3(0, 0.15, 0.02), mane_col, Vector3(30, 0, 0), 0.0, 0.95, 6)  # 额发 / forelock
	# ===== 马尾（多段链）/ segmented tail chain
	var tail := _pv(body, Vector3(0, 0.16, -0.5))
	tail.rotation_degrees.x = -32
	var prev: Node3D = tail
	for i in range(4):
		var seg := _pv(prev, Vector3(0, -0.15, 0))
		var rr := 0.045 - i * 0.008
		var m := _cp(seg, rr, 0.19, Vector3(0, -0.08, 0), mane_col, Vector3.ZERO, 0.0, 0.95, 6)
		m.scale.z = 0.6
		rig["tail_" + str(i)] = seg
		prev = seg
	# ===== 鞍辔 / saddle & bridle
	_bx(body, Vector3(0.2, 0.05, 0.3), Vector3(0, 0.3, 0.0), leather)                # 鞍座 / seat
	_bx(body, Vector3(0.22, 0.1, 0.05), Vector3(0, 0.34, -0.16), leather)            # 后桥 / cantle
	_bx(body, Vector3(0.2, 0.08, 0.05), Vector3(0, 0.33, 0.14), leather)             # 前桥 / pommel
	_bx(body, Vector3(0.02, 0.16, 0.26), Vector3(-0.12, 0.19, 0.0), leather)         # 鞍翼×2 / skirts
	_bx(body, Vector3(0.02, 0.16, 0.26), Vector3(0.12, 0.19, 0.0), leather)
	var girth := _to(body, 0.3, 0.026, Vector3(0, 0, 0), Color(0.36, 0.2, 0.1), Vector3(90, 0, 0), 0.0, 0.9)  # 肚带 / girth
	girth.scale.z = 0.92
	_to(head, 0.062, 0.012, Vector3(0, 0.02, 0.13), leather, Vector3(90, 0, 0), 0.0, 0.9)   # 鼻勒 / noseband
	_bx(head, Vector3(0.014, 0.16, 0.02), Vector3(-0.075, 0.07, 0.05), leather, Vector3(10, 0, 6))  # 颊勒×2 / cheek straps
	_bx(head, Vector3(0.014, 0.16, 0.02), Vector3(0.075, 0.07, 0.05), leather, Vector3(10, 0, -6))
	# 缰绳（垂向鞍前）/ reins toward saddle
	_bx(body, Vector3(0.012, 0.008, 0.5), Vector3(-0.06, 0.36, 0.28), leather, Vector3(16, 0, 2))
	_bx(body, Vector3(0.012, 0.008, 0.5), Vector3(0.06, 0.36, 0.28), leather, Vector3(16, 0, -2))
	# ===== 骑手挂点 / rider anchor on the saddle
	rider_anchor = _pv(body, Vector3(0, 0.42, 0.0))
	rider_anchor.name = "RiderAnchor"
	# ===== 四腿（髋-膝-蹄三段枢轴）/ four legs: hip-knee-hoof pivots
	var leg_x := 0.15
	var leg_zf := 0.44
	var leg_zb := -0.4
	var defs := [["fl", -leg_x, leg_zf], ["fr", leg_x, leg_zf], ["bl", -leg_x - 0.01, leg_zb], ["br", leg_x + 0.01, leg_zb]]
	for d in defs:
		var hip := _pv(body, Vector3(d[1], -0.08, d[2]))
		_cp(hip, 0.072, 0.42, Vector3(0, -0.21, 0), col, Vector3.ZERO, 0.0, 0.7)
		var knee := _pv(hip, Vector3(0, -0.42, 0))
		_cp(knee, 0.048, 0.4, Vector3(0, -0.2, 0), dark, Vector3.ZERO, 0.0, 0.7)
		var hoof := _pv(knee, Vector3(0, -0.4, 0))
		_cy(hoof, 0.058, 0.066, 0.13, Vector3(0, -0.06, 0), Color(0.09, 0.08, 0.07), Vector3.ZERO, 0.0, 0.55, 10)
		rig["hip_" + d[0]] = hip
		rig["knee_" + d[0]] = knee

## 切换步态 / switch gait: "walk"(小跑) or "gallop"(飞驰)
func play_gait(g := "walk") -> void:
	gait = g

func _process(d: float) -> void:
	_t += d
	var rate := 2.3
	var amp := 30.0
	var bounce := 0.015
	var rock := 1.5
	match gait:
		"gallop":
			rate = 4.6
			amp = 44.0
			bounce = 0.055
			rock = 5.0
	_ph += d * rate
	# 相位：walk 对角步 / trot diagonal phases；gallop 前后肢成对 / gallop paired phases
	var o_fl := 0.0
	var o_fr := PI
	var o_bl := PI
	var o_br := 0.0
	if gait == "gallop":
		o_fr = 0.4
		o_bl = PI
		o_br = PI + 0.4
	var offs := {"fl": o_fl, "fr": o_fr, "bl": o_bl, "br": o_br}
	for key in offs:
		var o: float = offs[key]
		rig["hip_" + key].rotation_degrees.x = sin(_ph + o) * amp
		# 前膝后弯、后膝前弯（摆动相屈膝）/ knees flex during swing phase
		var bend: float = max(0.0, sin(_ph + o + 0.85)) * amp * 1.25
		var front: float = -1.0 if key.length() == 2 and key.begins_with("f") else 1.0
		rig["knee_" + key].rotation_degrees.x = bend * front
	# 躯干起伏与摇摆 / body bounce & rock
	rig["body"].position.y = 1.02 + absf(sin(_ph)) * bounce
	rig["body"].rotation_degrees.x = sin(_ph) * rock
	# 头颈随步点 / head nod with gait
	var nod: float = sin(_ph * 2.0) * (2.5 if gait == "walk" else 6.0)
	rig["neck"].rotation_degrees.x = 45.0 + nod
	rig["head"].rotation_degrees.x = -40.0 - nod * 0.5
	# 鬃毛与马尾摆动 / mane & tail sway
	for i in range(5):
		rig["mane_" + str(i)].rotation_degrees.z = sin(_t * 2.4 + i * 0.8) * 7.0
	for i in range(4):
		rig["tail_" + str(i)].rotation_degrees.z = sin(_t * 1.7 + i * 0.7) * 6.0
	# 耳朵偶尔后贴 / ears pin back occasionally
	var flick: float = max(0.0, sin(_t * 0.9) - 0.86) * 60.0
	rig["ear_l"].rotation_degrees.x = -12.0 + flick
	rig["ear_r"].rotation_degrees.x = -12.0 + flick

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
