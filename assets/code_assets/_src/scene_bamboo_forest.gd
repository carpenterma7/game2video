extends "res://assets/scene_base.gd"
## @id   scene_bamboo_forest
## @name 竹林 / Bamboo Forest
## @category scene
## @tags scene,bamboo,forest,mist,nature,场景,竹林,竹子,雾
## @desc 竹竿阵列（高节圆柱+节点环+高处叶层）、地面落竹叶、林间薄雾，竹梢随风轻摇。/ Bamboo stand of tall segmented poles with node rings and high leaf canopies, fallen leaves on the floor, drifting mist, gently swaying tops.
## @usage preload("res://assets/scene_bamboo_forest.gd").new()

var _t := 0.0
var _poles: Array[Node3D] = []
var _pole_phase: Array[float] = []

func _ready() -> void:
	## 中文：地面、竹阵、落叶与林间雾 / floor, bamboo stand, fallen leaves & mist
	## English: floor, bamboo stand, fallen leaves & mist
	_ground(self, 70.0, 60.0, Color(0.25, 0.3, 0.16))
	# 竹阵（避开中部小路）/ bamboo stand avoiding a center path
	for bi in range(16):
		var bx := -28.0 + (bi / 4.0) * 7.4 + _hash_noise(bi * 13, 1) * 5.0
		var bz := -24.0 + (bi % 4) * 12.5 + _hash_noise(bi * 17, 2) * 6.0
		if absf(bz) < 3.5:
			bz += 7.0 if bz >= 0.0 else -7.0
		_bamboo(Vector3(bx, 0, bz), bi)
	# 落竹叶 / fallen leaves
	for li in range(14):
		var lx := _hash_noise(li * 19, 3) * 26.0
		var lz := _hash_noise(li * 23, 4) * 22.0
		_box(self, Vector3(0.16, 0.008, 0.05), Vector3(lx, 0.01, lz),
			Color(0.55, 0.6, 0.24) if li % 3 != 0 else Color(0.7, 0.6, 0.28),
			Vector3(0, _hash_noise(li * 7, 5) * 180.0, 0))
	# 林间雾 / forest mist
	for mi in range(3):
		var mp := Vector3(_hash_noise(mi * 11, 1) * 18.0, 0.8, _hash_noise(mi * 11, 2) * 14.0)
		var mist := _sph(self, 9.0, mp, Color(0.92, 0.96, 0.92), Vector3(1.8, 0.1, 1.1))
		var mm := _mat(Color(0.92, 0.96, 0.92, 0.16), 0.0, 1.0)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.material_override = mm

func _bamboo(at: Vector3, sd: int) -> void:
	## 中文：一竿竹——高节圆柱+节点环+顶部叶层 / one bamboo — segmented pole, node rings, canopy
	## English: one bamboo — segmented pole, node rings, canopy
	var piv := Node3D.new()
	piv.position = at
	add_child(piv)
	var h := 7.5 + absf(_hash_noise(sd, 3)) * 3.0
	var r := 0.04 + absf(_hash_noise(sd, 4)) * 0.02
	_cyl(piv, r * 0.8, r, h, Vector3(0, h * 0.5, 0), Color(0.52, 0.6, 0.26), Vector3.ZERO, 0.0, 0.6, 8)
	# 节点环 / node rings
	var nodes := int(h / 1.3)
	for k in range(1, nodes + 1):
		var yy := k * h / float(nodes + 1)
		_torus(piv, r * 0.95, 0.006, Vector3(0, yy, 0), Color(0.72, 0.74, 0.4), Vector3.ZERO, 0.0, 0.7)
	# 高处竹叶层 / canopy layers
	for ci in range(3):
		var cy := h - 0.6 - ci * 0.9
		var cs := 0.9 - ci * 0.18
		_sph(piv, cs, Vector3(_hash_noise(sd + ci, 5) * 0.3, cy, _hash_noise(sd + ci, 6) * 0.3),
			Color(0.3, 0.44, 0.2), Vector3(1.9, 0.22, 1.4))
	# 低处一枝旁叶 / one low side frond
	_sph(piv, 0.45, Vector3(_hash_noise(sd, 7) * 0.5, h * 0.55, _hash_noise(sd, 8) * 0.5),
		Color(0.33, 0.47, 0.21), Vector3(1.6, 0.18, 1.1))
	_poles.append(piv)
	_pole_phase.append(_hash_noise(sd, 9) * TAU)

func _process(d: float) -> void:
	## 中文：竹梢随风轻摇 / bamboo tops sway in the wind
	## English: bamboo tops sway in the wind
	_t += d
	for i in range(_poles.size()):
		var p: Node3D = _poles[i]
		p.rotation_degrees.z = sin(_t * 0.9 + _pole_phase[i]) * 1.4
		p.rotation_degrees.x = cos(_t * 0.7 + _pole_phase[i] * 0.8) * 1.0
