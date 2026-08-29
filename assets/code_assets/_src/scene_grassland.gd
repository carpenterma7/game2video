extends "res://assets/scene_base.gd"
## @id   scene_grassland
## @name 草坪草原 / Grassland
## @category scene
## @tags scene,nature,grassland,grass,flowers,wind,场景,草原,草地,野花
## @desc 起伏草原：绿茵地面与草丘、细长草丛迎风轻摆、野花点缀、远处孤树与缓丘剪影。/ Rolling grassland: green floor and hillocks, slim grass tufts swaying in the breeze, wildflowers, lone trees and soft hills on the horizon.
## @usage preload("res://assets/scene_grassland.gd").new()

var _t := 0.0
var _tufts: Array[Node3D] = []
var _tuft_phase: Array[float] = []

func _ready() -> void:
	## 中文：地面、草丘、草丛、野花与孤树 / ground, hillocks, tufts, flowers & lone trees
	## English: ground, hillocks, tufts, flowers & lone trees
	_ground(self, 120.0, 80.0, Color(0.42, 0.54, 0.26))
	# 远处缓丘 / distant soft hills
	_sph(self, 26.0, Vector3(-30, -23.5, -36), Color(0.4, 0.5, 0.3), Vector3(1.8, 0.16, 1.0))
	_sph(self, 20.0, Vector3(34, -18.5, -33), Color(0.43, 0.53, 0.3), Vector3(1.6, 0.14, 1.0))
	# 草丘 / grass hillocks
	for hi in range(5):
		var hx := -40.0 + hi * 19.0 + _hash_noise(hi * 7, 1) * 6.0
		var hz := -26.0 + _hash_noise(hi * 11, 2) * 46.0
		var hr := 4.5 + absf(_hash_noise(hi * 13, 3)) * 5.5
		_sph(self, hr, Vector3(hx, -hr * 0.82, hz), Color(0.46, 0.58, 0.28), Vector3(1.6, 0.5, 1.2))
	# 孤树 ×2 / lone trees
	_tree(Vector3(-34, 0, -18))
	_tree(Vector3(38, 0, 12))
	# 草丛 / grass tufts
	for gi in range(12):
		var gx := -50.0 + (gi / 2.0) * 9.0 + _hash_noise(gi * 17, 1) * 7.0
		var gz := -14.0 + (gi % 2) * 24.0 + _hash_noise(gi * 19, 2) * 14.0
		_tuft(Vector3(gx, 0, gz))
	# 野花 / wildflowers
	var petal_cols: Array[Color] = [
		Color(0.98, 0.92, 0.35), Color(0.95, 0.55, 0.65),
		Color(0.92, 0.92, 0.96), Color(0.72, 0.55, 0.92),
	]
	for fi in range(14):
		var fx := _hash_noise(fi * 23, 3) * 44.0
		var fz := _hash_noise(fi * 29, 4) * 30.0
		var fcol: Color = petal_cols[fi % 4]
		_cap(self, 0.008, 0.22, Vector3(fx, 0.11, fz), Color(0.3, 0.45, 0.2))
		_sph(self, 0.035, Vector3(fx, 0.24, fz), fcol)
		_sph(self, 0.012, Vector3(fx, 0.265, fz), Color(0.95, 0.75, 0.2))

func _tuft(at: Vector3) -> void:
	## 中文：一丛草——6 株细长胶囊，单株枢轴可摆 / one tuft — six slim blades on swayable pivots
	## English: one tuft — six slim blades on swayable pivots
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var sd := int(at.x * 5.0 + at.z * 3.0) + 7
	for j in range(6):
		var piv := Node3D.new()
		var h := 0.3 + absf(_hash_noise(sd + j, 5)) * 0.35
		piv.position = Vector3(_hash_noise(sd + j, 1) * 0.16, 0, _hash_noise(sd + j, 2) * 0.14)
		piv.rotation_degrees.z = _hash_noise(sd + j, 3) * 8.0
		root.add_child(piv)
		# 叶色相间 / alternating blade greens
		var gcol := Color(0.33, 0.5, 0.2) if j % 3 != 0 else Color(0.55, 0.58, 0.24)
		_cap(piv, 0.016, h, Vector3(0, h * 0.5, 0), gcol)
		if j % 2 == 0:
			_cap(piv, 0.01, 0.14, Vector3(0.03, h + 0.05, 0), gcol * 1.1, Vector3(0, 0, -18))
		_tufts.append(piv)
		_tuft_phase.append(_hash_noise(sd + j, 6) * TAU)

func _tree(at: Vector3) -> void:
	## 中文：孤树剪影 / lone tree silhouette
	## English: lone tree silhouette
	_cyl(self, 0.16, 0.24, 2.2, at + Vector3(0, 1.1, 0), Color(0.35, 0.25, 0.16))
	_sph(self, 1.5, at + Vector3(0, 2.7, 0), Color(0.32, 0.45, 0.22), Vector3(1.3, 0.9, 1.1))
	_sph(self, 1.0, at + Vector3(0.9, 3.2, 0.3), Color(0.3, 0.43, 0.21))
	_sph(self, 0.8, at + Vector3(-0.8, 3.0, -0.3), Color(0.34, 0.47, 0.23))

func _process(d: float) -> void:
	## 中文：微风吹草（各丛相位错开）/ breeze sways the tufts with per-cluster phase
	## English: breeze sways the tufts with per-cluster phase
	_t += d
	for i in range(_tufts.size()):
		var p: Node3D = _tufts[i]
		p.rotation_degrees.z = sin(_t * 1.7 + _tuft_phase[i]) * 6.0
		p.rotation_degrees.x = sin(_t * 1.2 + _tuft_phase[i] * 0.6) * 2.5
