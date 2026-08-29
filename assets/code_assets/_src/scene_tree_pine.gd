extends "res://assets/scene_base.gd"
## @id   scene_tree_pine
## @name 千年古松 / Ancient Pine
## @category scene
## @tags scene,tree,pine,nature,场景,树木,古松,松树,自然
## @desc 粗干多段歪扭成虬龙之姿+分层针叶冠（四层扁圆锥）+横出侧枝+盘露树根，_process 冠层随风轻摇。
## @usage preload("res://assets/scene_tree_pine.gd").new()

var _t := 0.0
var _crown := Node3D.new()

func _ready() -> void:
	## 中文：根、干、枝、冠四段构建 / build roots, trunk, branches & crown
	## English: build roots, trunk, branches & crown
	var bark := Color(0.38, 0.26, 0.18)
	# 中文：盘露树根——五条放射粗根 / exposed buttress roots radiating outward
	for k in range(5):
		var a := k * TAU / 5.0 + 0.35
		_cap(self, 0.15, 1.05, Vector3(cos(a) * 0.6, 0.16, sin(a) * 0.6), bark,
			Vector3(0, rad_to_deg(-a), -65.0))
	# 中文：根颈收分 / root flare collar
	_cyl(self, 0.52, 0.68, 0.4, Vector3(0, 0.18, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
	# 中文：主干——四段歪扭圆柱链（枢轴级联）/ trunk — four twisted segments chained on pivots
	var pivots: Array[Node3D] = []
	var prev: Node3D = self
	var leans: Array[float] = [7.0, -9.0, 6.0, -4.0]
	var turns: Array[float] = [12.0, -10.0, 8.0, -6.0]
	for i in range(4):
		var piv := Node3D.new()
		piv.position = Vector3(0, 0.35, 0) if i == 0 else Vector3(0, 1.32, 0)
		piv.rotation_degrees = Vector3(0, turns[i], leans[i])
		prev.add_child(piv)
		var rt := 0.36 - i * 0.055
		_cyl(piv, rt, rt + 0.06, 1.34, Vector3(0, 0.67, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
		# 中文：树皮瘤脊 / bark burl ridge
		_box(piv, Vector3(0.06, 1.1, 0.09), Vector3(rt + 0.01, 0.6, 0), bark * 0.8, Vector3(0, 0, 4.0))
		pivots.append(piv)
		prev = piv
	# 中文：横出侧枝两支（挂于第二段，世界高约 2.5m）/ side branches on the 2nd segment (~2.5m up)
	for side in [-1.0, 1.0]:
		var bp := Node3D.new()
		bp.position = Vector3(0, 0.8, side * 0.15)
		bp.rotation_degrees = Vector3(0, 40.0 * side, side * 58.0)
		pivots[1].add_child(bp)
		_cyl(bp, 0.06, 0.11, 1.6, Vector3(0, 0.8, 0), bark, Vector3.ZERO, 0.0, 0.95, 8)
		_cyl(bp, 0.04, 0.1, 0.55, Vector3(1.15, 1.35, 0), Color(0.10, 0.26, 0.13),
			Vector3(0, 0, 55.0), 0.0, 0.95, 8)
	# 中文：针叶冠——四层扁圆锥层层收分，随干势偏移 / crown — four tapering flat cones offset along the lean
	_crown.name = "Crown"
	_crown.position = Vector3(0.45, 1.0, 0.1)
	pivots[3].add_child(_crown)
	var radii: Array[float] = [1.55, 1.2, 0.9, 0.58]
	var hts: Array[float] = [0.75, 0.62, 0.52, 0.42]
	var ylv: Array[float] = [0.0, 0.72, 1.36, 1.9]
	var xoff: Array[float] = [0.1, 0.25, 0.42, 0.55]
	var greens: Array[Color] = [
		Color(0.08, 0.22, 0.12), Color(0.10, 0.26, 0.14),
		Color(0.09, 0.24, 0.13), Color(0.11, 0.28, 0.15),
	]
	for i in range(4):
		_cyl(_crown, 0.1, radii[i], hts[i], Vector3(xoff[i], ylv[i], xoff[i] * 0.4),
			greens[i], Vector3.ZERO, 0.0, 0.95, 10)

func _process(d: float) -> void:
	## 中文：冠层风摆（低频摇摆）/ crown sways in the breeze
	## English: crown sways in the breeze
	_t += d
	_crown.rotation_degrees.z = sin(_t * 0.8) * 1.4
	_crown.rotation_degrees.x = sin(_t * 0.6 + 1.0) * 0.9
