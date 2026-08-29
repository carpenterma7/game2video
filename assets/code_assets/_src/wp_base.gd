extends Node3D
## @id wp_base
## @name 武器基类 / Weapon Base
## @category weapon
## @tags base,framework,武器,基类
## @desc 所有武器的基类：提供锥形刀刃（SurfaceTool）、弧形月牙刃、金属材质等高质量程序化网格工具。武器原点在握把处，+Y 指向刃尖。
## @usage 不要直接使用；由具体武器继承：extends "res://assets/wp_base.gd"

var blade_metal := 0.9   ## 刃部金属度 / blade metalness
var blade_rough := 0.22  ## 刃部粗糙度 / blade roughness

## ==================== SurfaceTool 高级造型 / advanced shaping ====================

func _taper_blade(p: Node, length: float, w_base: float, w_tip: float,
		thick: float, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	## 中文：四面锥形刀刃（带收锋），比 BoxMesh 更像真刀剑
	##      四棱从宽到窄收拢成锋，中央起脊线。
	## English: 4-sided tapered blade with central ridge — far more blade-like
	##          than a plain box.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ridge := thick * 0.62
	var h0 := -length * 0.5
	var h1 := length * 0.5
	# 四个纵向截面：底(宽) → 峰(中脊) → 锋(尖) / sections: base → ridge → tip
	var pts := []
	for lvl: float in [0.0, 0.5, 1.0]:
		var y := h0 + length * lvl
		var w := lerpf(w_base, w_tip, lvl)
		var t := lerpf(thick, thick * 0.3, lvl)
		pts.append([
			Vector3(-w * 0.5, y, -t * 0.5), Vector3(0.0, y, -t * 0.5 - ridge * (0.5 if lvl < 0.5 else 0.2)),
			Vector3(w * 0.5, y, -t * 0.5), Vector3(w * 0.5, y, t * 0.5),
			Vector3(0.0, y, t * 0.5 + ridge * (0.5 if lvl < 0.5 else 0.2)),
			Vector3(-w * 0.5, y, t * 0.5),
		])
	# 侧面四条带 / four side strips
	for i in range(6):
		var a := i
		var b := (i + 1) % 6
		for s in range(2):
			st.add_vertex(pts[s][a]); st.add_vertex(pts[s + 1][b]); st.add_vertex(pts[s][b])
			st.add_vertex(pts[s][a]); st.add_vertex(pts[s + 1][a]); st.add_vertex(pts[s + 1][b])
	# 尖端封口 / tip cap
	for i in range(6):
		var a := i
		var b := (i + 1) % 6
		st.add_vertex(pts[2][a]); st.add_vertex(pts[2][0]); st.add_vertex(pts[2][b])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = _mat(col, blade_metal, blade_rough)
	p.add_child(mi)
	return mi

func _arc_band(p: Node, radius: float, width: float, thick: float, arc_deg: float,
		col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, segs := 14) -> MeshInstance3D:
	## 中文：弧形刃带（月牙/戟枝/环首），沿圆弧拉伸矩形截面
	## English: arc-shaped band (crescents / halberd hooks / ring pommels) —
	##          a rectangular cross-section swept along a circular arc.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_deg) * 0.5
	for i in range(segs):
		var a0 := -half + (i / float(segs)) * deg_to_rad(arc_deg)
		var a1 := -half + ((i + 1) / float(segs)) * deg_to_rad(arc_deg)
		# 内外上下四点 × 两端 / inner/outer × lower/upper corners at both arc ends
		var v00 := Vector3(cos(a0) * (radius - thick * 0.5), -width * 0.5, sin(a0) * (radius - thick * 0.5))
		var v01 := Vector3(cos(a0) * (radius - thick * 0.5), width * 0.5, sin(a0) * (radius - thick * 0.5))
		var v02 := Vector3(cos(a0) * (radius + thick * 0.5), width * 0.5, sin(a0) * (radius + thick * 0.5))
		var v03 := Vector3(cos(a0) * (radius + thick * 0.5), -width * 0.5, sin(a0) * (radius + thick * 0.5))
		var v10 := Vector3(cos(a1) * (radius - thick * 0.5), -width * 0.5, sin(a1) * (radius - thick * 0.5))
		var v11 := Vector3(cos(a1) * (radius - thick * 0.5), width * 0.5, sin(a1) * (radius - thick * 0.5))
		var v12 := Vector3(cos(a1) * (radius + thick * 0.5), width * 0.5, sin(a1) * (radius + thick * 0.5))
		var v13 := Vector3(cos(a1) * (radius + thick * 0.5), -width * 0.5, sin(a1) * (radius + thick * 0.5))
		var quad := [[v00, v01, v11, v10], [v01, v02, v12, v11], [v02, v03, v13, v12], [v03, v00, v10, v13]]
		for q in quad:
			st.add_vertex(q[0]); st.add_vertex(q[1]); st.add_vertex(q[2])
			st.add_vertex(q[0]); st.add_vertex(q[2]); st.add_vertex(q[3])
		# 端面 / end caps
		if i == 0:
			st.add_vertex(v00); st.add_vertex(v01); st.add_vertex(v02)
			st.add_vertex(v00); st.add_vertex(v02); st.add_vertex(v03)
		if i == segs - 1:
			st.add_vertex(v10); st.add_vertex(v12); st.add_vertex(v11)
			st.add_vertex(v10); st.add_vertex(v13); st.add_vertex(v12)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = _mat(col, blade_metal, blade_rough)
	p.add_child(mi)
	return mi

func _lathe(p: Node, profile: Array, col: Color, pos := Vector3.ZERO,
		rot := Vector3.ZERO, segs := 12, metal := 0.4, rough := 0.6) -> MeshInstance3D:
	## 中文：旋转体（花瓶/枪杆/盔缨座），profile 为 [(半径, 高度), ...]
	## English: lathe/surface-of-revolution from a 2D profile [(radius, height), ...]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in range(segs):
		var a0 := (i / float(segs)) * TAU
		var a1 := ((i + 1) / float(segs)) * TAU
		for j in range(n - 1):
			var r00: float = profile[j][0]; var y00: float = profile[j][1]
			var r01: float = profile[j + 1][0]; var y01: float = profile[j + 1][1]
			var p00 := Vector3(cos(a0) * r00, y00, sin(a0) * r00)
			var p01 := Vector3(cos(a0) * r01, y01, sin(a0) * r01)
			var p10 := Vector3(cos(a1) * r00, y00, sin(a1) * r00)
			var p11 := Vector3(cos(a1) * r01, y01, sin(a1) * r01)
			st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p10)
	# 顶底封口 / caps
	if n > 0:
		var r_top: float = profile[n - 1][0]
		var y_top: float = profile[n - 1][1]
		var r_bot: float = profile[0][0]
		var y_bot: float = profile[0][1]
		if r_top > 0.001:
			for i in range(segs):
				var a0 := (i / float(segs)) * TAU
				var a1 := ((i + 1) / float(segs)) * TAU
				st.add_vertex(Vector3(0, y_top, 0))
				st.add_vertex(Vector3(cos(a1) * r_top, y_top, sin(a1) * r_top))
				st.add_vertex(Vector3(cos(a0) * r_top, y_top, sin(a0) * r_top))
		if r_bot > 0.001:
			for i in range(segs):
				var a0 := (i / float(segs)) * TAU
				var a1 := ((i + 1) / float(segs)) * TAU
				st.add_vertex(Vector3(0, y_bot, 0))
				st.add_vertex(Vector3(cos(a0) * r_bot, y_bot, sin(a0) * r_bot))
				st.add_vertex(Vector3(cos(a1) * r_bot, y_bot, sin(a1) * r_bot))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = _mat(col, metal, rough)
	p.add_child(mi)
	return mi

## ==================== 基础网格工具 / basic mesh helpers ====================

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

func _glow(col: Color) -> StandardMaterial3D:
	## 发光材质（特效用）/ emissive material for FX
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.2
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _grip(p: Node, r: float, h: float, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	## 中文：缠绳握把（螺旋细环）/ wrapped grip with spiral ridges
	var grip_col := Color(0.24, 0.14, 0.08)
	var g := _cyl(p, r, r, h, pos, grip_col, rot, 0.0, 0.95, 10)
	var n := int(h / (r * 0.9))
	for i in range(n):
		var yy := -h * 0.5 + (i + 0.5) * h / n
		var ring := _torus(p, r * 0.92, r * 0.16, pos + Vector3(0, 0, 0).rotated(Vector3(1, 0, 0), 0), grip_col * 0.7, rot, 0.0, 0.95)
		ring.position = pos + Vector3(0, yy, 0).rotated(Vector3(1, 0, 0), deg_to_rad(rot.x))
		ring.rotation_degrees = Vector3(90, 0, 0) + rot
	return g
