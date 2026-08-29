extends Node3D
## @id   army_formation
## @name 军阵（行军方阵）/ Army Formation (Marching Block)
## @category character
## @tags character,army,formation,march,battle,角色,军阵,行军,方阵
## @desc 轻量兵偶方阵（默认8×8，每兵约10个程序化网格：躯干胶囊+头+盔+四肢摆杆+矛杆等）：_process 整阵行军（腿臂摆动+前进+扬尘），第一排中央军旗手扛 shader 飘动大旗；faction 0蜀绿/1魏黑/2吴红；提供 march(on) 与 charge() API。
## @usage var a := preload("res://assets/army_formation.gd").new(); a.faction = 1; add_child(a); a.charge()

## 中文：旗面顶点波动着色器（自由端摆幅更大，织纹+亮边）
## English: flag shader — vertex ripple growing toward the free end, weave & bright edge
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 flag_col : source_color = vec4(0.2, 0.45, 0.24, 1.0);
void vertex() {
	VERTEX.z += sin(VERTEX.x * 4.5 + TIME * 7.0) * 0.10 * UV.x;
	VERTEX.y += sin(VERTEX.x * 2.5 + TIME * 4.5) * 0.05 * UV.x;
}
void fragment() {
	vec3 col = flag_col.rgb;
	col += flag_col.rgb * 0.35 * smoothstep(0.82, 1.0, UV.x); // free-end bright edge
	col *= 0.92 + 0.08 * sin(UV.y * 30.0);                     // weave texture
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""

@export var rows := 8:
	set(v):
		rows = max(1, v)
		if is_node_ready():
			_rebuild()
@export var cols := 8:
	set(v):
		cols = max(1, v)
		if is_node_ready():
			_rebuild()
@export var faction := 0:
	set(v):
		faction = clamp(v, 0, 2)
		if is_node_ready():
			_rebuild()
@export var spacing := 1.1:
	set(v):
		spacing = max(0.5, v)
		if is_node_ready():
			_rebuild()
@export var marching := true   ## 是否行军 / marching flag
@export var speed := 1.3       ## 行军速度（米/秒）/ march speed (m/s)

var _t := 0.0
var _men: Array[Man] = []
var _march_k := 1.0     ## 行军强度插值（开停平滑）/ march intensity lerp
var _charge_k := 0.0    ## 冲锋插值 / charge lerp
var _charging := false
var _dust_acc := 0.0

## 中文：兵偶数据体（四肢枢轴+矛+步态相位）
## English: per-soldier record (limb pivots, spear, gait phase)
class Man:
	extends Node3D
	var leg_l: Node3D
	var leg_r: Node3D
	var arm_l: Node3D
	var arm_r: Node3D
	var spear: Node3D = null
	var hold := false   ## 旗手持旗少摆臂 / banner bearer sways less
	var phase := 0.0

func _ready() -> void:
	_rebuild()

func march(on: bool) -> void:
	## 中文：开/停行军（腿臂平滑收放）/ start or stop marching (smooth limb blend)
	## English: toggle marching with smooth limb blending
	marching = on

func charge() -> void:
	## 中文：冲锋——提速、前倾、矛前指 / charge — speed up, lean forward, level spears
	## English: charge — faster pace, forward lean, spears leveled
	marching = true
	_charging = true

func _rebuild() -> void:
	# 中文：清场重建（rows/cols/faction/spacing 变更时）/ clear & rebuild on config change
	for m in _men:
		m.queue_free()
	_men.clear()
	var pal := _palette()
	var flag_idx := int(cols * 0.5)
	for rsi in range(rows):
		for csi in range(cols):
			var px := (csi - (cols - 1) * 0.5) * spacing
			# 中文：第一排位于 +Z 最前端，整阵面向 +Z 行进 / front row at +Z, marching toward +Z
			var pz := (rows - 1 - rsi) * spacing * 0.92
			var m := _make_man(pal, rsi == 0 and csi == flag_idx)
			m.position = Vector3(px, 0, pz)
			m.phase = rsi * 0.62 + csi * 0.18
			add_child(m)
			_men.append(m)

func _process(d: float) -> void:
	_t += d
	_march_k = lerpf(_march_k, 1.0 if marching else 0.0, min(1.0, d * 4.0))
	_charge_k = lerpf(_charge_k, 1.0 if _charging else 0.0, min(1.0, d * 2.5))
	# 中文：整阵前进 / advance the whole block
	var spd := speed * (1.0 + _charge_k * 1.6) * _march_k
	if spd > 0.001:
		translate(Vector3(0, 0, spd * d))
	var hz := 2.1 + _charge_k * 1.5
	var amp := (0.5 + _charge_k * 0.25) * _march_k
	var lean := _charge_k * 0.2
	for m in _men:
		var ph := _t * hz + m.phase
		# 中文：腿臂摆动+身体起伏 / limb swing & body bob
		m.leg_l.rotation.x = sin(ph) * amp
		m.leg_r.rotation.x = -sin(ph) * amp
		m.arm_l.rotation.x = -sin(ph) * amp * 0.55
		m.arm_r.rotation.x = sin(ph) * amp * (0.18 if m.hold else 0.4)
		m.rotation.x = lean * (0.8 + 0.2 * sin(m.phase))
		m.position.y = abs(cos(ph)) * 0.035 * _march_k
		# 中文：冲锋时矛前指（绕手部枢轴前倾）/ level spears forward when charging
		if m.spear != null:
			m.spear.rotation.x = lerpf(m.spear.rotation.x, _charge_k * 1.22, min(1.0, d * 5.0))
	# 中文：行军扬尘 / marching dust
	if _march_k > 0.3:
		_dust_acc += d
		if _dust_acc > 0.4:
			_dust_acc = 0.0
			_puff_dust()

## ==================== 兵偶构建 / soldier doll building ====================

func _palette() -> Dictionary:
	## 中文：阵营配色 / faction palette
	match faction:
		1:
			return {"robe": Color(0.15, 0.15, 0.18), "armor": Color(0.2, 0.21, 0.25),
				"belt": Color(0.1, 0.1, 0.12), "pants": Color(0.13, 0.13, 0.16),
				"plume": Color(0.15, 0.16, 0.2), "spear": Color(0.3, 0.25, 0.15)}
		2:
			return {"robe": Color(0.56, 0.14, 0.12), "armor": Color(0.36, 0.23, 0.13),
				"belt": Color(0.32, 0.08, 0.07), "pants": Color(0.3, 0.12, 0.1),
				"plume": Color(0.7, 0.55, 0.3), "spear": Color(0.34, 0.24, 0.14)}
		_:
			return {"robe": Color(0.18, 0.4, 0.22), "armor": Color(0.26, 0.42, 0.28),
				"belt": Color(0.12, 0.28, 0.16), "pants": Color(0.12, 0.26, 0.15),
				"plume": Color(0.2, 0.5, 0.26), "spear": Color(0.36, 0.26, 0.15)}

func _flag_color() -> Color:
	## 中文：阵营旗色 / faction flag color
	match faction:
		1:
			return Color(0.12, 0.13, 0.2)
		2:
			return Color(0.6, 0.13, 0.1)
		_:
			return Color(0.17, 0.44, 0.24)

func _make_man(pal: Dictionary, flag_man: bool) -> Man:
	# 中文：单兵偶——躯干/腰带/肩甲/头/盔/四肢摆杆/武器/盾，约10-15个网格
	# English: one soldier doll — torso, belt, yoke, head, helmet, limb bars, weapon, shield
	var m := Man.new()
	var robe: Color = pal["robe"]
	var armor: Color = pal["armor"]
	var pants: Color = pal["pants"]
	var skin := Color(0.88, 0.7, 0.55)
	# 1 躯干胶囊 / torso capsule
	_cap(m, 0.1, 0.4, Vector3(0, 0.82, 0), robe)
	# 2 腰带 / belt
	_cyl(m, 0.105, 0.105, 0.06, Vector3(0, 0.62, 0), pal["belt"], Vector3.ZERO, 0.0, 0.8, 8)
	# 3 肩衣甲带 / shoulder yoke
	_box(m, Vector3(0.3, 0.05, 0.14), Vector3(0, 0.99, 0), armor)
	# 4 头 / head
	_sph(m, 0.083, Vector3(0, 1.1, 0), skin)
	# 5-7 盔+缨（吴兵为斗笠）/ helmet & plume (straw hat for Wu)
	if faction == 2:
		_cyl(m, 0.015, 0.145, 0.09, Vector3(0, 1.19, 0), Color(0.72, 0.6, 0.36),
			Vector3.ZERO, 0.0, 0.85, 10)
	else:
		_sph(m, 0.092, Vector3(0, 1.13, 0), armor, Vector3(1.0, 0.8, 1.0), 0.6, 0.45)
		_cyl(m, 0.012, 0.02, 0.07, Vector3(0, 1.22, 0), pal["plume"], Vector3.ZERO, 0.0, 0.8, 6)
		_sph(m, 0.02, Vector3(0, 1.26, 0), pal["plume"])
	# 8-9 腿摆杆（髋枢轴）/ leg swing bars at hips
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.055, 0.56, 0)
		_cap(leg, 0.032, 0.42, Vector3(0, -0.22, 0), pants)
		m.add_child(leg)
		if side < 0.0:
			m.leg_l = leg
		else:
			m.leg_r = leg
	# 10-11 臂摆杆（肩枢轴）/ arm swing bars at shoulders
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.135, 0.97, 0)
		_cap(arm, 0.026, 0.34, Vector3(0, -0.18, 0), robe)
		m.add_child(arm)
		if side < 0.0:
			m.arm_l = arm
		else:
			m.arm_r = arm
	# 12-13 武器 / weapon
	if flag_man:
		m.hold = true
		_build_flag(m)
	elif faction == 1:
		m.spear = _halberd(m)
	else:
		m.spear = _spear(m)
	# 14 蜀兵左手小盾 / small shield on Shu left arm
	if faction == 0 and not flag_man:
		_cyl(m.arm_l, 0.09, 0.09, 0.02, Vector3(0, -0.3, 0.03), Color(0.44, 0.31, 0.17),
			Vector3(90, 0, 0), 0.0, 0.6, 10)
	# 15 吴兵背挂小弓 / small bow on Wu back
	if faction == 2 and not flag_man:
		_torus(m, 0.13, 0.01, Vector3(0, 0.86, -0.11), Color(0.4, 0.26, 0.12),
			Vector3(0, 90, 90), 0.0, 0.6)
	return m

func _spear(m: Man) -> Node3D:
	# 中文：长矛——手部枢轴+长杆+锥头 / spear — hand pivot, long shaft, cone tip
	var piv := Node3D.new()
	piv.position = Vector3(0.16, 0.6, 0.06)
	_cyl(piv, 0.014, 0.016, 1.7, Vector3(0, 0.75, 0), Color(0.36, 0.26, 0.15), Vector3.ZERO, 0.0, 0.8, 6)
	_cyl(piv, 0.001, 0.026, 0.15, Vector3(0, 1.68, 0), Color(0.6, 0.62, 0.66),
		Vector3(180, 0, 0), 0.85, 0.3, 6)
	m.add_child(piv)
	return piv

func _halberd(m: Man) -> Node3D:
	# 中文：魏戟——长杆+锥头+横刃 / Wei halberd — shaft, tip, cross blade
	var piv := Node3D.new()
	piv.position = Vector3(0.16, 0.6, 0.06)
	_cyl(piv, 0.014, 0.016, 1.8, Vector3(0, 0.8, 0), Color(0.3, 0.25, 0.15), Vector3.ZERO, 0.0, 0.8, 6)
	_cyl(piv, 0.001, 0.026, 0.16, Vector3(0, 1.78, 0), Color(0.55, 0.57, 0.62),
		Vector3(180, 0, 0), 0.85, 0.3, 6)
	_box(piv, Vector3(0.24, 0.026, 0.026), Vector3(0.05, 1.5, 0), Color(0.55, 0.57, 0.62),
		Vector3(0, 0, -6), 0.85, 0.3)
	m.add_child(piv)
	return piv

func _build_flag(m: Man) -> void:
	# 中文：大旗——高杆+顶缨+shader 飘动旗面 / banner — tall pole, top tassel, waving flag
	_cyl(m, 0.018, 0.022, 2.9, Vector3(0.16, 1.45, 0.06), Color(0.36, 0.26, 0.14), Vector3.ZERO, 0.0, 0.8, 8)
	_sph(m, 0.035, Vector3(0.16, 2.92, 0.06), Color(0.75, 0.2, 0.15))
	var fm := PlaneMesh.new()
	fm.size = Vector2(1.15, 0.72)
	fm.subdivide_width = 10
	fm.subdivide_depth = 6
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLAG_SHADER
	mat.shader = sh
	mat.set_shader_parameter("flag_col", _flag_color())
	var fmi := MeshInstance3D.new()
	fmi.mesh = fm
	fmi.rotation_degrees.x = -90.0
	fmi.position = Vector3(0.75, 2.55, 0.06)
	fmi.material_override = mat
	m.add_child(fmi)

func _puff_dust() -> void:
	# 中文：阵前一缕扬尘（上飘膨胀淡出）/ a dust wisp at the van, rising & fading
	var z := (rows - 1) * spacing * 0.92 + 0.6
	var col := Color(0.6, 0.52, 0.38)
	var mi := _sph(self, 0.14,
		Vector3(randf_range(-cols * spacing * 0.4, cols * spacing * 0.4), 0.12, z), col)
	var mat := _glow(col, 0.25)
	mat.albedo_color.a = 0.5
	mi.material_override = mat
	var tw := create_tween()
	tw.set_parallel(true)
	var _d1 := tw.tween_property(mi, "position:y", 0.5, 0.9)
	var _d2 := tw.tween_property(mi, "scale", Vector3(2.2, 1.4, 2.2), 0.9)
	var _d3 := tw.tween_property(mat, "albedo_color:a", 0.0, 0.9)
	var _d4 := tw.chain().tween_callback(mi.queue_free)

## ==================== 网格工具 / mesh helpers ====================

func _mat(col: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.1
	return m

func _glow(col: Color, energy := 2.2) -> StandardMaterial3D:
	# 中文：发光材质 / emissive material
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _part(p: Node, mesh: Mesh, pos: Vector3, col: Color, rot := Vector3.ZERO,
		scl := Vector3.ONE, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.material_override = _mat(col, metal, rough)
	p.add_child(mi)
	return mi

func _box(p: Node, sz: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _sph(p: Node, r: float, pos: Vector3, col: Color, scl := Vector3.ONE, metal := 0.0, rough := 0.55) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return _part(p, m, pos, col, Vector3.ZERO, scl, metal, rough)

func _cyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color,
		rot := Vector3.ZERO, metal := 0.0, rough := 0.8, seg := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _cap(p: Node, r: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _torus(p: Node, r: float, thick: float, pos: Vector3, col: Color,
		rot := Vector3.ZERO, metal := 0.0, rough := 0.5) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r
	m.outer_radius = r + thick
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)
