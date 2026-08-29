extends "res://assets/scene_base.gd"
## @id   scene_tree_willow
## @name 堤上垂柳 / Weeping Willow
## @category scene
## @tags scene,tree,willow,nature,场景,树木,垂柳,柳树,自然
## @desc 主干微倾+四向撑枝+淡绿伞状叶团+十二条下垂柳丝（细长胶囊），_process 柳丝迎风轻摆。
## @usage preload("res://assets/scene_tree_willow.gd").new()

var _t := 0.0
var _strands: Array[Node3D] = []
var _strand_phase: Array[float] = []

func _ready() -> void:
	## 中文：干、枝、叶团、柳丝 / trunk, branches, leaf masses & hanging strands
	## English: trunk, branches, leaf masses & hanging strands
	var bark := Color(0.45, 0.38, 0.30)
	var leaf := Color(0.42, 0.58, 0.26)
	var leaf_l := Color(0.52, 0.66, 0.32)
	# 中文：根颈+两段主干（微倾）/ root collar & two leaning trunk segments
	_cyl(self, 0.4, 0.5, 0.5, Vector3(0, 0.22, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
	var t1 := Node3D.new()
	t1.position = Vector3(0, 0.45, 0)
	t1.rotation_degrees = Vector3(0, 10.0, 6.0)
	add_child(t1)
	_cyl(t1, 0.26, 0.36, 1.5, Vector3(0, 0.75, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
	var t2 := Node3D.new()
	t2.position = Vector3(0, 1.5, 0)
	t2.rotation_degrees = Vector3(0, -14.0, -5.0)
	t1.add_child(t2)
	_cyl(t2, 0.18, 0.26, 1.4, Vector3(0, 0.7, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
	# 中文：四向撑枝 / four radiating branch arms
	for k in range(4):
		var a := k * TAU / 4.0 + 0.5
		var br := Node3D.new()
		br.position = Vector3(0, 1.25, 0)
		br.rotation_degrees = Vector3(0, rad_to_deg(a), 52.0)
		t2.add_child(br)
		_cyl(br, 0.05, 0.1, 1.7, Vector3(0, 0.85, 0), bark, Vector3.ZERO, 0.0, 0.95, 8)
	# 中文：淡绿伞状叶团（四簇扁球）/ umbrella of pale-green flattened leaf masses
	var leaf_offs: Array[Vector3] = [
		Vector3(0.9, 3.05, 0.4), Vector3(-0.7, 3.15, -0.8),
		Vector3(-0.3, 3.0, 0.9), Vector3(0.5, 3.2, -0.4), Vector3(0.0, 3.35, 0.0),
	]
	for k in range(5):
		var lc: Color = leaf_l if k % 2 == 0 else leaf
		_sph(self, 1.15, leaf_offs[k], lc, Vector3(1.5, 0.6, 1.3))
	# 中文：十二条下垂柳丝——伞缘垂挂细长胶囊 / twelve hanging strands from the umbrella rim
	for k in range(12):
		var a := k * TAU / 12.0 + _hash_noise(k * 7, 1) * 0.25
		var rim := 1.9 + _hash_noise(k * 11, 2) * 0.6
		var piv := Node3D.new()
		piv.position = Vector3(cos(a) * rim, 3.15 + _hash_noise(k * 5, 3) * 0.2, sin(a) * rim)
		add_child(piv)
		var h := 1.7 + absf(_hash_noise(k * 13, 4)) * 1.1
		var sc: Color = leaf if k % 3 != 0 else leaf_l
		_cap(piv, 0.024, h, Vector3(0, -h * 0.5, 0), sc)
		# 中文：丝端小叶点 / tiny leaf bead at the strand tip
		_sph(piv, 0.05, Vector3(0, -h - 0.05, 0), leaf_l, Vector3(1.3, 0.8, 1.0))
		_strands.append(piv)
		_strand_phase.append(_hash_noise(k * 17, 5) * TAU)

func _process(d: float) -> void:
	## 中文：柳丝风摆——各丝相位错开、摆幅上小下大 / strands sway with staggered phase
	## English: strands sway with staggered phase
	_t += d
	for si in range(_strands.size()):
		var piv: Node3D = _strands[si]
		var ph: float = _strand_phase[si]
		piv.rotation_degrees.z = sin(_t * 1.3 + ph) * 4.5
		piv.rotation_degrees.x = cos(_t * 1.0 + ph * 0.8) * 3.0
