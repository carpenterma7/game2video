extends "res://assets/scene_base.gd"
## @id   scene_city_wall
## @name 城墙城门 / City Wall & Gate
## @category scene
## @tags scene,city,wall,gate,architecture,battle,flag,场景,城墙,城门,门楼,垛口,旗帜,建筑
## @desc 12m 高包砖城墙（30m 段）+拱门洞（券石+木门半启）+两层门楼瓦顶+垛口阵列+箭窗+城旗 _process 飘动。
## @usage preload("res://assets/scene_city_wall.gd").new()

## 中文：旗面顶点波动着色器（自由端摆幅更大）/ flag shader — cloth ripple growing toward the free end
## English: flag shader — cloth ripple growing toward the free end
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 flag_col : source_color = vec4(0.68, 0.14, 0.10, 1.0);
void vertex() {
	VERTEX.z += sin(VERTEX.x * 4.5 + TIME * 7.0) * 0.10 * UV.x;
	VERTEX.y += sin(VERTEX.x * 2.5 + TIME * 4.5) * 0.05 * UV.x;
}
void fragment() {
	vec3 col = flag_col.rgb;
	col += flag_col.rgb * 0.35 * smoothstep(0.82, 1.0, UV.x);
	col *= 0.92 + 0.08 * sin(UV.y * 30.0);
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""

const BRICK := Color(0.50, 0.46, 0.42)
const BRICK_D := Color(0.42, 0.38, 0.35)
const STONE_L := Color(0.60, 0.57, 0.53)
const WOOD := Color(0.45, 0.31, 0.19)
const WOOD_D := Color(0.35, 0.23, 0.13)
const TILE := Color(0.20, 0.23, 0.28)
const GOLD := Color(0.82, 0.65, 0.20)

var _t := 0.0
var _flag_pivots: Array[Node3D] = []
var _flag_phase: Array[float] = []

func _ready() -> void:
	## 中文：地基、墙体、门洞、门楼、垛口与旗 / ground, walls, gate, gatehouse, merlons & flags
	## English: ground, walls, gate, gatehouse, merlons & flags
	_ground(self, 72.0, 50.0, Color(0.42, 0.40, 0.33))
	# 中文：贯穿城门的官道 / road running through the gate
	_box(self, Vector3(5.0, 0.05, 60.0), Vector3(0, 0.03, 0), Color(0.35, 0.32, 0.26))
	_build_wall()
	_build_gate()
	_build_gatehouse()
	_build_battlements()
	_build_flags()

func _process(d: float) -> void:
	## 中文：旗帜绕杆摆动（配合旗面着色器波动）/ flags swing on their poles, cloth ripples via shader
	## English: flags swing on their poles, cloth ripples via shader
	_t += d
	for fi in range(_flag_pivots.size()):
		var piv: Node3D = _flag_pivots[fi]
		var ph: float = _flag_phase[fi]
		piv.rotation_degrees.y = sin(_t * 1.1 + ph) * 16.0
		piv.rotation_degrees.z = sin(_t * 0.7 + ph) * 3.0

func _build_wall() -> void:
	## 中文：左右墙段+门楣+砖缝 / flanking wall segments, lintel block & brick courses
	## English: flanking wall segments, lintel block & brick courses
	for side in [-1.0, 1.0]:
		_box(self, Vector3(12.6, 12.0, 4.0), Vector3(side * 8.7, 6.0, 0), BRICK)
	_box(self, Vector3(4.8, 4.6, 4.0), Vector3(0, 9.7, 0), BRICK)
	# 中文：墙面砖缝水平砌线 / horizontal brick course lines
	for yi in range(4):
		_box(self, Vector3(30.0, 0.07, 0.04), Vector3(0, 2.6 + yi * 2.7, 2.02), BRICK_D)
	# 中文：箭窗（暗龛直棂）/ arrow-slit recesses
	for si in range(6):
		var sx := (2.75 + (si % 3) * 3.0) * (1.0 if si < 3 else -1.0)
		_box(self, Vector3(0.2, 0.75, 0.06), Vector3(sx, 6.5, 2.01), Color(0.08, 0.06, 0.05))

func _build_gate() -> void:
	## 中文：拱门洞——券石+拱心石+门龛+半启木门 / arched opening — voussoirs, keystone, recess & half-open doors
	## English: arched opening — voussoirs, keystone, recess & half-open doors
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.8, 4.6, 4.2), Vector3(side * 2.0, 2.3, 0), STONE_L)
	_box(self, Vector3(3.2, 4.7, 1.6), Vector3(0, 2.35, -1.2), Color(0.04, 0.03, 0.03))
	# 中文：半圆券环（拱心石加大）/ semicircular arch ring with an oversized keystone
	for k in range(11):
		var th_deg := 8.0 + k * 16.4
		var th := deg_to_rad(th_deg)
		var sz := Vector3(0.85, 0.55, 4.1)
		var col := STONE_L.lerp(BRICK, 0.25)
		if k == 5:
			sz = Vector3(0.95, 0.8, 4.3)
			col = STONE_L
		_box(self, sz, Vector3(cos(th) * 2.0, 4.6 + sin(th) * 2.0, 0), col,
			Vector3(0, 0, th_deg))
	# 中文：两扇木门（外掩半启，门闩条）/ twin wooden leaves, half open with batten strips
	for side in [-1.0, 1.0]:
		var hp := Node3D.new()
		hp.position = Vector3(side * 1.55, 0, 1.35)
		hp.rotation_degrees.y = side * -34.0
		add_child(hp)
		_box(hp, Vector3(1.45, 4.4, 0.16), Vector3(-side * 0.72, 2.2, 0), WOOD)
		_box(hp, Vector3(1.35, 0.18, 0.06), Vector3(-side * 0.72, 3.1, 0.1), WOOD_D)
		_box(hp, Vector3(1.35, 0.18, 0.06), Vector3(-side * 0.72, 1.2, 0.1), WOOD_D)
		# 中文：铜门环 / bronze pull ring
		_torus(hp, 0.09, 0.02, Vector3(-side * 1.1, 2.4, 0.11), GOLD, Vector3(90, 0, 0), 0.7, 0.35)

func _build_gatehouse() -> void:
	## 中文：两层木楼+瓦顶（城楼）/ two-story timber gatehouse with tiled roof
	## English: two-story timber gatehouse with tiled roof
	_box(self, Vector3(9.0, 0.6, 6.5), Vector3(0, 12.35, 0), STONE_L)
	# 中文：一层——四角柱+木壁板+箭窗 / story 1 — corner posts, timber panels & arrow slits
	for px in [-3.4, 3.4]:
		for pz in [-2.2, 2.2]:
			_box(self, Vector3(0.28, 2.5, 0.28), Vector3(px, 13.85, pz), WOOD_D)
	_box(self, Vector3(6.9, 2.2, 0.15), Vector3(0, 13.8, 2.2), WOOD)
	_box(self, Vector3(6.9, 2.2, 0.15), Vector3(0, 13.8, -2.2), WOOD)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.15, 2.2, 4.3), Vector3(side * 3.4, 13.8, 0), WOOD)
	for si in range(4):
		_box(self, Vector3(0.16, 0.5, 0.06), Vector3(-2.1 + si * 1.4, 13.8, 2.3), Color(0.07, 0.05, 0.04))
	# 中文：匾额 / hanging plaque
	_box(self, Vector3(2.4, 0.8, 0.12), Vector3(0, 12.95, 3.28), Color(0.10, 0.08, 0.16))
	_box(self, Vector3(2.6, 0.1, 0.14), Vector3(0, 13.4, 3.28), GOLD, Vector3.ZERO, 0.7, 0.3)
	_box(self, Vector3(2.6, 0.1, 0.14), Vector3(0, 12.5, 3.28), GOLD, Vector3.ZERO, 0.7, 0.3)
	for gi in range(2):
		_box(self, Vector3(0.5, 0.6, 0.05), Vector3(-0.42 + gi * 0.84, 12.95, 3.36), GOLD, Vector3.ZERO, 0.7, 0.3)
	# 中文：平座楼层 / mid-floor slab
	_box(self, Vector3(7.8, 0.2, 5.6), Vector3(0, 15.2, 0), WOOD_D)
	# 中文：二层——四柱+栏杆+扶手 / story 2 — posts, balusters & top rails
	for px in [-2.8, 2.8]:
		for pz in [-1.8, 1.8]:
			_box(self, Vector3(0.22, 2.1, 0.22), Vector3(px, 16.25, pz), WOOD_D)
	_box(self, Vector3(5.8, 0.14, 0.14), Vector3(0, 17.15, 1.8), WOOD)
	_box(self, Vector3(5.8, 0.14, 0.14), Vector3(0, 17.15, -1.8), WOOD)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.14, 0.14, 3.7), Vector3(side * 2.8, 17.15, 0), WOOD)
	for bi in range(4):
		for pz in [-1.8, 1.8]:
			_box(self, Vector3(0.08, 0.7, 0.08), Vector3(-2.1 + bi * 1.4, 16.6, pz), WOOD)
	# 中文：瓦顶两坡+正脊+脊端吻兽+翘角 / twin tiled slopes, ridge, finials & upswept corners
	for side in [-1.0, 1.0]:
		_box(self, Vector3(10.2, 0.22, 4.6), Vector3(0, 18.35, side * 2.0), TILE,
			Vector3(side * 22.0, 0, 0))
	_box(self, Vector3(10.4, 0.35, 0.55), Vector3(0, 19.05, 0), TILE)
	for side in [-1.0, 1.0]:
		_sph(self, 0.22, Vector3(side * 5.2, 19.25, 0), GOLD, Vector3(0.8, 0.9, 0.8), 0.7, 0.3)
	for ex in [-4.9, 4.9]:
		for ez in [-2.3, 2.3]:
			_box(self, Vector3(0.65, 0.09, 0.42), Vector3(ex, 18.55, ez), TILE,
				Vector3(35.0 if ez > 0 else -35.0, 45.0, 0))

func _build_battlements() -> void:
	## 中文：垛口——低女墙+锯齿墩阵列（门楼区留空）/ merlons over a low parapet, skipping the gatehouse zone
	## English: merlons over a low parapet, skipping the gatehouse zone
	for side in [-1.0, 1.0]:
		_box(self, Vector3(30.0, 0.5, 0.4), Vector3(0, 12.25, side * 2.0), BRICK_D)
		for mi in range(13):
			var mx := -15.0 + 1.15 + mi * 2.2
			if absf(mx) < 5.0:
				continue
			_box(self, Vector3(0.85, 1.05, 0.5), Vector3(mx, 13.0, side * 2.05), BRICK)

func _build_flags() -> void:
	## 中文：一大两小三面城旗 / one large and two small banner flags
	## English: one large and two small banner flags
	_flag(4.6, 19.4, 1.5, 5.0, 2.5, 1.4, Color(0.68, 0.14, 0.10))
	_flag(-5.8, 13.05, 1.9, 2.6, 1.1, 0.65, Color(0.60, 0.12, 0.09))
	_flag(5.8, 13.05, 1.9, 2.6, 1.1, 0.65, Color(0.60, 0.12, 0.09))

func _flag(px: float, py: float, pz: float, pole_h: float,
		fw: float, fh: float, col: Color) -> void:
	## 中文：一杆旗——旗杆+杆顶+着色器旗面（挂于可摆枢轴）/ one banner — pole, finial & shader cloth on a swiveling pivot
	## English: one banner — pole, finial & shader cloth on a swiveling pivot
	_cyl(self, 0.05, 0.06, pole_h, Vector3(px, py + pole_h * 0.5, pz), WOOD_D,
		Vector3.ZERO, 0.0, 0.8, 8)
	_sph(self, 0.12, Vector3(px, py + pole_h + 0.1, pz), GOLD, Vector3.ONE, 0.7, 0.3)
	var piv := Node3D.new()
	piv.position = Vector3(px, py + pole_h - fh * 0.5 - 0.15, pz)
	add_child(piv)
	var fm := PlaneMesh.new()
	fm.size = Vector2(fw, fh)
	fm.subdivide_width = 12
	fm.subdivide_depth = 8
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLAG_SHADER
	mat.shader = sh
	mat.set_shader_parameter("flag_col", col)
	var fmi := MeshInstance3D.new()
	fmi.mesh = fm
	fmi.rotation_degrees.x = -90.0
	fmi.position = Vector3(fw * 0.5 + 0.08, 0, 0)
	fmi.material_override = mat
	piv.add_child(fmi)
	_flag_pivots.append(piv)
	_flag_phase.append(_hash_noise(int(px * 7.0), 3) * TAU)
