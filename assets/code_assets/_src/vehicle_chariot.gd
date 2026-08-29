extends Node3D
## @id   vehicle_chariot
## @name 战车 / War Chariot
## @category vehicle
## @tags 车辆,战车,双轮,辐条轮,伞盖
## @desc 战车：双辐条轮随速度滚转、车厢围栏、红伞盖、双辕衡木；行进时车身轻微颠簸摇摆。/ War chariot: two spoked wheels rolling with speed, fenced carriage, red umbrella canopy, double shafts with yoke; slight bump & sway while moving.
## @usage preload("res://assets/vehicle_chariot.gd").new()

@export var speed := 0.0   ## 行进速度（米/秒），驱动轮转与颠簸 / travel speed (m/s) driving wheel spin & bump

const WHEEL_R := 0.42      ## 轮半径 / wheel radius

var _t := 0.0
var rig := {}

func _ready() -> void:
	var wood := Color(0.44, 0.3, 0.16)        ## 车木 / carriage wood
	var wood_d := Color(0.32, 0.21, 0.11)     ## 深木 / dark wood
	var iron := Color(0.28, 0.27, 0.3)        ## 铁件 / iron
	var silk := Color(0.75, 0.18, 0.13)       ## 红绸 / red silk
	var gold := Color(0.82, 0.64, 0.2)        ## 铜饰 / bronze
	# ===== 车轴 / axle
	_cy(self, 0.028, 0.028, 1.64, Vector3(0, 0.42, 0), wood_d, Vector3(0, 0, 90), 0.0, 0.75, 10)
	# ===== 双轮（辐条轮枢轴）/ two spoked wheel pivots
	for side in [-1.0, 1.0]:
		var wheel := _pv(self, Vector3(side * 0.79, 0.42, 0))
		if side < 0.0:
			rig["wheel_l"] = wheel
		else:
			rig["wheel_r"] = wheel
		_to(wheel, WHEEL_R - 0.02, 0.035, Vector3.ZERO, wood, Vector3(90, 0, 0), 0.0, 0.75)   # 轮辋 / rim
		_to(wheel, WHEEL_R - 0.005, 0.014, Vector3.ZERO, iron, Vector3(90, 0, 0), 0.85, 0.4)  # 铁瓦胎 / iron tire
		var hub := _cy(wheel, 0.045, 0.058, 0.12, Vector3.ZERO, wood_d, Vector3(0, 0, 90), 0.0, 0.7, 10)  # 毂 / hub
		hub.scale.x = 0.8
		_sp(wheel, 0.03, Vector3(0, 0, side * 0.06), gold, Vector3.ONE, 0.85, 0.35)            # 毂帽 / hub cap
		# 八辐 / eight spokes
		for i in range(8):
			var sp := _pv(wheel, Vector3.ZERO)
			sp.rotation_degrees.x = i * 45.0
			_cy(sp, 0.009, 0.012, (WHEEL_R - 0.03) * 2.0, Vector3(0, 0, 0), wood_d, Vector3(180, 0, 0), 0.0, 0.75, 8)
	# ===== 车厢（枢轴做颠簸）/ carriage body pivot for bumping
	var cabin := _pv(self, Vector3.ZERO)
	rig["cabin"] = cabin
	_bx(cabin, Vector3(0.92, 0.05, 0.7), Vector3(0, 0.62, -0.06), wood)                     # 车地板 / floor
	_bx(cabin, Vector3(0.98, 0.04, 0.06), Vector3(0, 0.585, 0.27), wood_d)                  # 地板边框 / floor frame
	_bx(cabin, Vector3(0.98, 0.04, 0.06), Vector3(0, 0.585, -0.38), wood_d)
	_bx(cabin, Vector3(0.06, 0.04, 0.7), Vector3(-0.46, 0.585, -0.06), wood_d)
	_bx(cabin, Vector3(0.06, 0.04, 0.7), Vector3(0.46, 0.585, -0.06), wood_d)
	# 围栏（四柱双层横杆）/ fence: four posts & double rails
	for d in [[-0.43, 0.26], [0.43, 0.26], [-0.43, -0.37], [0.43, -0.37]]:
		_cy(cabin, 0.018, 0.018, 0.44, Vector3(d[0], 0.85, d[1]), wood_d, Vector3.ZERO, 0.0, 0.75, 8)
	for yy in [0.98, 1.06]:
		_bx(cabin, Vector3(0.9, 0.03, 0.03), Vector3(0, yy, 0.26), wood)
		_bx(cabin, Vector3(0.9, 0.03, 0.03), Vector3(0, yy, -0.37), wood)
		_bx(cabin, Vector3(0.03, 0.03, 0.66), Vector3(-0.43, yy, -0.055), wood)
		_bx(cabin, Vector3(0.03, 0.03, 0.66), Vector3(0.43, yy, -0.055), wood)
	# 前轼（高栏 + 编席板）/ front screen board
	_bx(cabin, Vector3(0.88, 0.3, 0.025), Vector3(0, 0.9, 0.29), Color(0.55, 0.44, 0.24))
	_bx(cabin, Vector3(0.9, 0.035, 0.035), Vector3(0, 1.13, 0.29), wood_d)
	# ===== 红伞盖 / red umbrella canopy
	var pole := _cy(cabin, 0.016, 0.02, 1.12, Vector3(0, 1.16, -0.2), wood_d, Vector3.ZERO, 0.0, 0.7, 8)
	pole.scale.x = 0.9
	var canopy_p := _pv(cabin, Vector3(0, 1.72, -0.2))
	rig["canopy"] = canopy_p
	_cy(canopy_p, 0.03, 0.62, 0.17, Vector3.ZERO, silk, Vector3.ZERO, 0.0, 0.6, 16)         # 伞面 / canopy cone
	_cy(canopy_p, 0.008, 0.03, 0.07, Vector3(0, 0.11, 0), gold, Vector3.ZERO, 0.85, 0.3, 8) # 伞顶 / finial
	for i in range(4):
		var rib := _bx(canopy_p, Vector3(0.012, 0.018, 0.56), Vector3.ZERO, wood_d, Vector3(-8, i * 90, 0))
		rib.position = Vector3(0, -0.02, 0).rotated(Vector3.UP, deg_to_rad(i * 90.0))
	# 伞沿垂穗 / hanging tassels on canopy rim
	for i in range(4):
		var ang := i / 4.0 * TAU
		_cp(canopy_p, 0.01, 0.13, Vector3(cos(ang) * 0.56, -0.1, sin(ang) * 0.56), gold, Vector3.ZERO, 0.0, 0.9, 4)
	# ===== 车辕（双杆前伸上翘）/ double shafts curving forward
	for side in [-1.0, 1.0]:
		_cy(cabin, 0.02, 0.024, 1.0, Vector3(side * 0.24, 0.56, 0.72), wood, Vector3(7, 0, 0), 0.0, 0.75, 8)
		_cy(cabin, 0.017, 0.02, 0.36, Vector3(side * 0.25, 0.6, 1.34), wood, Vector3(-16, 0, 0), 0.0, 0.75, 8)
		_sp(cabin, 0.024, Vector3(side * 0.25, 0.685, 1.5), wood_d)                          # 辕首铜包 / shaft tip
	# 衡木与轙环 / yoke crossbar & harness rings
	_cy(cabin, 0.018, 0.018, 0.92, Vector3(0, 0.7, 1.48), wood_d, Vector3(0, 0, 90), 0.0, 0.7, 8)
	for side in [-1.0, 1.0]:
		var ring := _to(cabin, 0.03, 0.009, Vector3(side * 0.36, 0.66, 1.48), iron, Vector3(0, 0, 90), 0.8, 0.4)
		ring.scale.x = 0.5
		_cp(cabin, 0.008, 0.1, Vector3(side * 0.36, 0.58, 1.48), silk, Vector3.ZERO, 0.0, 0.9, 4)  # 衡上红缨 / yoke tassels
	# ===== 轴臂斜撑 / diagonal braces from axle to floor
	_bx(self, Vector3(0.04, 0.04, 0.4), Vector3(-0.35, 0.52, 0.08), wood_d, Vector3(-28, 0, 0))
	_bx(self, Vector3(0.04, 0.04, 0.4), Vector3(0.35, 0.52, 0.08), wood_d, Vector3(-28, 0, 0))

## 开拔 / start rolling at given speed
func march(s := 2.0) -> void:
	speed = s

## 停车 / halt
func halt() -> void:
	speed = 0.0

func _process(d: float) -> void:
	_t += d
	# 轮转（角速度=线速度/半径）/ wheel spin = v / r
	var spin := d * speed / WHEEL_R
	rig["wheel_l"].rotate_x(spin)
	rig["wheel_r"].rotate_x(spin)
	# 行进颠簸与摇摆 / bump & sway while moving
	var k := clampf(speed / 3.0, 0.0, 1.0)
	rig["cabin"].position.y = sin(_t * 9.0) * 0.014 * k
	rig["cabin"].rotation_degrees.z = sin(_t * 6.3) * 0.9 * k
	rig["cabin"].rotation_degrees.x = sin(_t * 7.7) * 0.6 * k
	# 伞盖随风微摆 / canopy gentle sway
	rig["canopy"].rotation_degrees.z = sin(_t * 5.1) * 1.4 * (0.3 + k)
	rig["canopy"].rotation_degrees.x = sin(_t * 4.3) * 1.0 * (0.3 + k)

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
