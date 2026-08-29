extends Node3D
## @id scene_base
## @name 场景基类（山体/水面/地面工具）/ Scene Base (mountain/water/ground tools)
## @category scene
## @tags base,framework,场景,基类,山体,水面
## @desc 所有场景素材的基类：程序化山体（带雪顶与嶙峋噪声位移）、动态水面（顶点波浪着色器）、地面、发光材质等工具。子类在 _ready() 中调用工具组合出场景。
## @usage 不要直接使用；由具体场景继承：extends "res://assets/scene_base.gd"

## ==================== 山体工具 / mountain tools ====================

func _mountain(p: Node, radius: float, height: float, col: Color,
		snow := true, jag := 0.22, segs := 18, rings := 9) -> MeshInstance3D:
	## 中文：程序化山体——圆锥体逐环加确定性噪声位移，形成嶙峋山脊；
	##      底部在 y=0，峰顶在 y=height；snow 为真时顶部 28% 覆雪。
	## English: procedural mountain — cone rings displaced by deterministic
	##          hash noise for jagged ridges; base at y=0, peak at y=height;
	##          top 28% snow-capped when snow is true.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings + 1):
		# 每环半径/高度 + 岭脊噪声 / per-ring radius/height + ridge noise
		var k := r / float(rings)
		var rr := radius * (1.0 - k) * (1.0 + _hash_noise(r * 7, 3) * jag * k)
		var yy := height * k
		for i in range(segs):
			var a0 := (i / float(segs)) * TAU
			var a1 := ((i + 1) / float(segs)) * TAU
			# 环向噪声让山脊不等厚 / angular noise varies ridge thickness
			var n0 := 1.0 + _hash_noise(i * 13 + r, 5) * jag * 0.6
			var n1 := 1.0 + _hash_noise((i + 1) * 13 + r, 5) * jag * 0.6
			var v00 := Vector3(cos(a0) * rr * n0, yy, sin(a0) * rr * n0)
			var v01 := Vector3(cos(a1) * rr * n1, yy, sin(a1) * rr * n1)
			if r < rings:
				var kk := (r + 1) / float(rings)
				var rr2 := radius * (1.0 - kk) * (1.0 + _hash_noise((r + 1) * 7, 3) * jag * kk)
				var yy2 := height * kk
				var v10 := Vector3(cos(a0) * rr2 * n0, yy2, sin(a0) * rr2 * n0)
				var v11 := Vector3(cos(a1) * rr2 * n1, yy2, sin(a1) * rr2 * n1)
				st.add_vertex(v00); st.add_vertex(v10); st.add_vertex(v11)
				st.add_vertex(v00); st.add_vertex(v11); st.add_vertex(v01)
	# 底盘封口 / bottom cap
	for i in range(segs):
		var a0 := (i / float(segs)) * TAU
		var a1 := ((i + 1) / float(segs)) * TAU
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a0) * radius, 0, sin(a0) * radius))
		st.add_vertex(Vector3(cos(a1) * radius, 0, sin(a1) * radius))
	# 岩石材质 / rock material
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.96
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	p.add_child(mi)
	# 雪顶 / snow cap
	if snow:
		var snow_st := SurfaceTool.new()
		snow_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cap_rings := int(rings * 0.72)
		for r in range(cap_rings, rings + 1):
			var k := r / float(rings)
			var rr := radius * (1.0 - k) * (1.0 + _hash_noise(r * 7, 3) * jag * k)
			var yy := height * k
			for i in range(segs):
				var a0 := (i / float(segs)) * TAU
				var a1 := ((i + 1) / float(segs)) * TAU
				var n0 := 1.0 + _hash_noise(i * 13 + r, 5) * jag * 0.6
				var n1 := 1.0 + _hash_noise((i + 1) * 13 + r, 5) * jag * 0.6
				var v00 := Vector3(cos(a0) * rr * n0, yy + 0.02, sin(a0) * rr * n0)
				var v01 := Vector3(cos(a1) * rr * n1, yy + 0.02, sin(a1) * rr * n1)
				if r < rings:
					var kk := (r + 1) / float(rings)
					var rr2 := radius * (1.0 - kk) * (1.0 + _hash_noise((r + 1) * 7, 3) * jag * kk)
					var yy2 := height * kk
					var v10 := Vector3(cos(a0) * rr2 * n0, yy2 + 0.02, sin(a0) * rr2 * n0)
					var v11 := Vector3(cos(a1) * rr2 * n1, yy2 + 0.02, sin(a1) * rr2 * n1)
					snow_st.add_vertex(v00); snow_st.add_vertex(v10); snow_st.add_vertex(v11)
					snow_st.add_vertex(v00); snow_st.add_vertex(v11); snow_st.add_vertex(v01)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.93, 0.95, 0.98)
		smat.roughness = 0.85
		var smi := MeshInstance3D.new()
		smi.mesh = snow_st.commit()
		smi.material_override = smat
		p.add_child(smi)
	return mi

func _hash_noise(a: int, b: int) -> float:
	## 中文：确定性哈希噪声（-1.0~1.0），保证每帧渲染一致 / deterministic hash noise
	## English: deterministic hash noise in [-1.0, 1.0], stable across frames
	var h := (a * 374761393 + b * 668265263) % 2147483647
	h = (h ^ (h >> 13)) % 2147483647
	return float(h) / 1073741823.5 - 1.0

## ==================== 水面工具 / water tools ====================

const WATER_SHADER := """
shader_type spatial;
render_mode cull_back, depth_draw_always;
uniform vec4 albedo : source_color = vec4(0.10, 0.28, 0.46, 0.82);
uniform float wave_amp = 0.06;
uniform float wave_freq = 2.2;
uniform float flow_speed = 0.35;
uniform float foam_line = 0.15;
void vertex() {
	VERTEX.y += sin(VERTEX.x * wave_freq + TIME * flow_speed * 3.0) * wave_amp
		+ cos(VERTEX.z * wave_freq * 1.4 + TIME * flow_speed * 2.2) * wave_amp * 0.7;
}
void fragment() {
	float shimmer = sin(UV.x * 40.0 + TIME * flow_speed * 4.0)
		* cos(UV.y * 34.0 - TIME * flow_speed * 3.0);
	vec3 col = albedo.rgb + vec3(0.05, 0.08, 0.10) * shimmer * foam_line;
	ALBEDO = col;
	METALLIC = 0.35;
	ROUGHNESS = 0.12;
	ALPHA = albedo.a;
}
"""

func _water(p: Node, width: float, depth: float,
		col := Color(0.10, 0.28, 0.46, 0.82), amp := 0.06) -> MeshInstance3D:
	## 中文：动态水面——顶点波浪 + 波光粼粼着色器；平面铺在 XZ 面（y=0）。
	## English: animated water plane — vertex waves + shimmer shader; laid on XZ (y=0).
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, depth)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = WATER_SHADER
	mat.shader = sh
	mat.set_shader_parameter("albedo", col)
	mat.set_shader_parameter("wave_amp", amp)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	p.add_child(mi)
	return mi

func _waterfall(p: Node, width: float, height: float, thick := 0.4,
		col := Color(0.75, 0.88, 0.96, 0.75)) -> MeshInstance3D:
	## 中文：瀑布——竖直流动水面（水帘洞/山涧用），顶部在 y=0 向下延伸 height。
	## English: vertical falling water sheet (for Water Curtain Cave etc.),
	##          top at y=0, extending down by height.
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("albedo", col)
	mat.set_shader_parameter("wave_amp", 0.03)
	mat.set_shader_parameter("wave_freq", 6.0)
	mat.set_shader_parameter("flow_speed", 2.2)
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, height)
	pm.subdivide_width = 12
	pm.subdivide_depth = 20
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.rotation_degrees.x = 90.0   # 立起来，面朝 +Z / stand upright facing +Z
	mi.position = Vector3(0, -height * 0.5, 0)
	mi.material_override = mat
	p.add_child(mi)
	return mi

## ==================== 地面与基础网格 / ground & basic meshes ====================

func _ground(p: Node, w: float, d: float, col: Color, rough := 0.95) -> MeshInstance3D:
	## 中文：地面平板（XZ 面，y=0）/ flat ground plate on XZ plane
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	return _part(p, pm, Vector3.ZERO, col, Vector3.ZERO, Vector3.ONE, 0.0, rough)

func _mat(col: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.1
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

func _cyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, seg := 12) -> MeshInstance3D:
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

func _torus(p: Node, r: float, thick: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.5) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r
	m.outer_radius = r + thick
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _glow(col: Color, energy := 2.2) -> StandardMaterial3D:
	## 中文：发光材质（灯笼/火光/法术用）/ emissive material (lanterns/fires/magic)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
