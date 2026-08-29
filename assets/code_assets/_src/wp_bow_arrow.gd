extends "res://assets/wp_base.gd"
## @id   wp_bow_arrow
## @name 铁胎弓 / Iron-Cored Bow
## @category weapon
## @tags 三国,弓箭,远程,黄忠,张弓
## @desc 铁胎弓：弧形铁臂（_arc_band）+弦+搭一支雕翎箭；drawn=true 平滑过渡到张弓满弦姿态。/ Iron-cored bow: curved arc-band limbs, string, one eagle-feather arrow; set drawn=true to smoothly pull to full draw.
## @usage preload("res://assets/wp_bow_arrow.gd").new()

@export var drawn := false   ## 张弓姿态开关 / full-draw pose toggle

const R := 0.62             ## 弓臂曲率半径 / limb arc radius
const ARC := 96.0           ## 弓臂弧角 / limb arc degrees
const TIP_Y := 0.457        ## 弓梢高度 / limb tip height
const REST_Z := -0.2        ## 弦静止深度 / string rest depth
const DRAW_Z := -0.6        ## 满弦深度 / full-draw depth

var _k := 0.0               ## 张弓插值 0~1 / draw interpolation 0..1
var _str_up: MeshInstance3D
var _str_lo: MeshInstance3D
var _arrow: Node3D

func _ready() -> void:
	var iron := Color(0.27, 0.26, 0.29)       ## 铁胎 / dark iron
	var horn := Color(0.82, 0.76, 0.6)        ## 角片 / horn nocks
	# ===== 弧形弓臂（弧带立于前后向平面）/ curved limbs via arc band
	_arc_band(self, R, 0.03, 0.045, ARC, iron, Vector3(0, 0, -R), Vector3(90, -90, 0), 20)
	# 弓臂木芯贴片（腹面木色条）/ wooden belly overlay strip
	_box(self, Vector3(0.024, 0.5, 0.02), Vector3(0, 0, -0.035), Color(0.5, 0.34, 0.18), Vector3.ZERO, 0.0, 0.7)
	# ===== 弓梢角片 / horn nocks at limb tips
	for side in [-1.0, 1.0]:
		_cyl(self, 0.009, 0.012, 0.06, Vector3(0, side * (TIP_Y + 0.01), REST_Z), horn, Vector3.ZERO, 0.1, 0.4, 8)
	# 铁箍 ×2（弓臂上下加固环）/ iron reinforcing clamps
	_torus(self, 0.042, 0.011, Vector3(0, 0.2, -0.034), iron, Vector3.ZERO, 0.85, 0.35)
	_torus(self, 0.042, 0.011, Vector3(0, -0.2, -0.034), iron, Vector3.ZERO, 0.85, 0.35)
	# ===== 握把缠皮 / leather-wrapped grip at origin
	_grip(self, 0.029, 0.28, Vector3.ZERO)
	# ===== 弦（上下两段细盒，_process 内摆位）/ string: two segments placed each frame
	var str_col := Color(0.88, 0.85, 0.74)
	var sb := BoxMesh.new()
	sb.size = Vector3(0.006, 1.0, 0.006)
	var sb2 := BoxMesh.new()
	sb2.size = Vector3(0.006, 1.0, 0.006)
	_str_up = MeshInstance3D.new()
	_str_up.mesh = sb
	_str_up.material_override = _mat(str_col, 0.0, 0.8)
	add_child(_str_up)
	_str_lo = MeshInstance3D.new()
	_str_lo.mesh = sb2
	_str_lo.material_override = _mat(str_col, 0.0, 0.8)
	add_child(_str_lo)
	# ===== 雕翎箭（杆+镞+三羽+箭尾扣）/ eagle-feather arrow
	_arrow = Node3D.new()
	add_child(_arrow)
	var shaft := Color(0.55, 0.4, 0.24)
	var feather := Color(0.91, 0.89, 0.85)
	_cyl(_arrow, 0.007, 0.007, 0.78, Vector3(0, 0.012, 0.39), shaft, Vector3(90, 0, 0), 0.0, 0.7, 8)
	_cyl(_arrow, 0.002, 0.015, 0.09, Vector3(0, 0.012, 0.82), Color(0.7, 0.72, 0.78), Vector3(90, 0, 0), 0.9, 0.3, 8)
	_cyl(_arrow, 0.009, 0.009, 0.03, Vector3(0, 0.012, 0.0), Color(0.3, 0.2, 0.12), Vector3(90, 0, 0), 0.0, 0.8, 8)
	for i in range(3):
		var ang := i / 3.0 * TAU
		var fin := _box(_arrow, Vector3(0.003, 0.05, 0.12), Vector3(-sin(ang) * 0.024, 0.012 + cos(ang) * 0.024, 0.1), feather, Vector3(0, 0, rad_to_deg(ang)))
		fin.scale.z = 1.0

func _process(d: float) -> void:
	# 中文：drawn 平滑插值张弓；弦分段摆位、箭随弦后移
	# English: ease toward drawn pose; reposition string segments and arrow
	var target := 1.0 if drawn else 0.0
	_k = lerpf(_k, target, min(1.0, d * 7.0))
	var tip_up := Vector3(0, TIP_Y + 0.01, REST_Z)
	var tip_lo := Vector3(0, -TIP_Y - 0.01, REST_Z)
	var nock := Vector3(0, 0, lerpf(REST_Z, DRAW_Z, _k))
	_stretch(_str_up, tip_up, nock)
	_stretch(_str_lo, tip_lo, nock)
	_arrow.position = Vector3(0, 0, lerpf(REST_Z, DRAW_Z, _k))

## 细盒两端张紧 / stretch a thin box between two points
func _stretch(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	mi.position = (a + b) * 0.5
	mi.scale = Vector3(1.0, a.distance_to(b), 1.0)
	var dir := (b - a).normalized()
	if absf(dir.x) < 0.001:
		mi.rotation_degrees = Vector3(rad_to_deg(atan2(dir.z, dir.y)), 0, 0)
