extends "res://assets/fx_base.gd"
## @id   fx_slash_arc
## @name 刀光剑气 / Sword Slash Arc
## @category fx
## @tags fx,battle,slash,arc,特效,打斗,刀光,剑气
## @desc 弧形弯月光刃从右下向左上扫掠（_process 旋转+淡出），带三层残影拖尾与出鞘微闪；new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_slash_arc.gd").new(); fx.position = slash_origin; add_child(fx)

@export var blade_col := Color(0.82, 0.93, 1.0)  ## 光刃颜色 / blade color
@export var sweep := 0.26                         ## 扫掠时长（秒）/ sweep duration (s)
@export var radius := 1.0                          ## 光刃离轴半径 / arc radius from pivot

var _pivot := Node3D.new()
var _main: MeshInstance3D = null
var _mat_main: StandardMaterial3D = null
var _ghosts: Array[MeshInstance3D] = []
var _ghost_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	life = sweep + 0.55
	# 中文：主光刃 / main crescent blade
	_main = _moon_blade(_pivot, radius, radius * 1.28, 118.0, blade_col, 1.0)
	_mat_main = _main.material_override
	# 中文：三层残影——角度落后、透明度递减 / three trailing ghosts, lagged & fading
	for i in range(3):
		var a := 0.5 - i * 0.14
		var g := _moon_blade(_pivot, radius * (0.94 - i * 0.05), radius * (1.24 - i * 0.05),
			104.0 - i * 8.0, blade_col, a)
		g.rotation_degrees.z = -14.0 * (i + 1)
		_ghosts.append(g)
		_ghost_mats.append(g.material_override)
	add_child(_pivot)
	# 中文：出鞘中心微闪 / small flash at the origin
	_flash(self, Vector3.ZERO, 0.22, blade_col, 0.16)

func _process(d: float) -> void:
	super._process(d)
	# 中文：扫掠——右下(-46°)向左上(+58°)，先快后慢 / sweep lower-right to upper-left, ease-out
	# clamp 返回 Variant，显式标注 float / clamp() returns Variant; annotate float
	var k: float = clamp(_t / sweep, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 2.4)
	_pivot.rotation_degrees.z = lerpf(-46.0, 58.0, e)
	# 中文：主刃淡出并轻微前倾 / fade main blade with slight forward tilt
	if _mat_main != null:
		_mat_main.albedo_color.a = 1.0 - k
	if _main != null:
		_main.rotation_degrees.x = -8.0 * k
	# 中文：残影随时间消散 / ghosts dissolve over time
	for i in range(_ghost_mats.size()):
		# clamp 返回 Variant，显式标注 float / clamp() returns Variant; annotate float
		var kk: float = clamp((_t - 0.06 * (i + 1)) / sweep, 0.0, 1.0)
		var a0 := 0.5 - i * 0.14
		_ghost_mats[i].albedo_color.a = a0 * (1.0 - kk)

func _moon_blade(p: Node, r_in: float, r_out: float, arc_deg: float, col: Color, alpha: float) -> MeshInstance3D:
	## 中文：弯月光刃网格——XY 平面弧带、两端收尖、双面发光体积
	## English: crescent blade mesh — arc band on XY plane, tapered tips, double-sided
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var half := deg_to_rad(arc_deg) * 0.5
	var mid := (r_in + r_out) * 0.5
	for i in range(segs):
		var a0 := -half + (i / float(segs)) * deg_to_rad(arc_deg)
		var a1 := -half + ((i + 1) / float(segs)) * deg_to_rad(arc_deg)
		# 中文：端部收窄系数（0端→1中段→0端）/ taper factor (0 at tips, 1 mid-span)
		var t0 := sin((i / float(segs)) * PI)
		var t1 := sin(((i + 1) / float(segs)) * PI)
		var ri0 := lerpf(mid, r_in, t0)
		var ro0 := lerpf(mid, r_out, t0)
		var ri1 := lerpf(mid, r_in, t1)
		var ro1 := lerpf(mid, r_out, t1)
		var v0i := Vector3(cos(a0) * ri0, sin(a0) * ri0, 0.018)
		var v0o := Vector3(cos(a0) * ro0, sin(a0) * ro0, 0.018)
		var v1i := Vector3(cos(a1) * ri1, sin(a1) * ri1, 0.018)
		var v1o := Vector3(cos(a1) * ro1, sin(a1) * ro1, 0.018)
		var b0i := v0i - Vector3(0, 0, 0.036)
		var b0o := v0o - Vector3(0, 0, 0.036)
		var b1i := v1i - Vector3(0, 0, 0.036)
		var b1o := v1o - Vector3(0, 0, 0.036)
		# 中文：正反两面 / front & back faces
		for f in [[v0i, v0o, v1o, v1i], [b0i, b0o, b1o, b1i]]:
			st.add_vertex(f[0]); st.add_vertex(f[1]); st.add_vertex(f[2])
			st.add_vertex(f[0]); st.add_vertex(f[2]); st.add_vertex(f[3])
		# 中文：外缘桥接面 / outer edge bridge
		st.add_vertex(v0o); st.add_vertex(v1o); st.add_vertex(b1o)
		st.add_vertex(v0o); st.add_vertex(b1o); st.add_vertex(b0o)
		# 中文：内缘桥接面 / inner edge bridge
		st.add_vertex(v0i); st.add_vertex(b1i); st.add_vertex(v1i)
		st.add_vertex(v0i); st.add_vertex(b0i); st.add_vertex(b1i)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _glow(col, 2.6)
	mat.albedo_color.a = alpha
	mi.material_override = mat
	p.add_child(mi)
	return mi
