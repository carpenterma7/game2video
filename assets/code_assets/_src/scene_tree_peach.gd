extends "res://assets/scene_base.gd"
## @id   scene_tree_peach
## @name 桃夭灼灼 / Peach Tree in Bloom
## @category scene
## @tags scene,tree,peach,blossom,petal,nature,场景,树木,桃树,桃花,花瓣,自然
## @desc 虬曲三段枝干+枝头粉红花团（深浅粉小球簇+花苞）+八片飘落花瓣 _process 螺旋缓降、落地重升。
## @usage preload("res://assets/scene_tree_peach.gd").new()

## 中文：单片花瓣记录 / one falling petal record
## English: one falling petal record
class Petal:
	extends Node3D
	var phase := 0.0
	var fall := 0.32
	var sway := 0.55
	var spin := 1.6

var _t := 0.0
var _petals: Array[Petal] = []
var _respawn := 0

func _ready() -> void:
	## 中文：虬枝、花团、落瓣 / gnarled trunk, blossom clusters & drifting petals
	## English: gnarled trunk, blossom clusters & drifting petals
	var bark := Color(0.36, 0.22, 0.16)
	var pink := Color(0.95, 0.62, 0.72)
	var pink_l := Color(0.98, 0.78, 0.84)
	# 中文：三段虬曲主干 / three gnarled trunk segments
	var prev: Node3D = self
	var leans: Array[float] = [12.0, -14.0, 9.0]
	var turns: Array[float] = [18.0, -15.0, 10.0]
	for i in range(3):
		var piv := Node3D.new()
		piv.position = Vector3(0, 0.3, 0) if i == 0 else Vector3(0, 0.95, 0)
		piv.rotation_degrees = Vector3(0, turns[i], leans[i])
		prev.add_child(piv)
		var rt := 0.22 - i * 0.045
		_cyl(piv, rt, rt + 0.05, 1.0, Vector3(0, 0.5, 0), bark, Vector3.ZERO, 0.0, 0.95, 10)
		prev = piv
	# 中文：四支虬枝（不同仰角外翻）/ four twisted branches at varied angles
	for k in range(4):
		var a := k * TAU / 4.0 + 0.7
		var br := Node3D.new()
		br.position = Vector3(0, 0.7, 0)
		br.rotation_degrees = Vector3(0, rad_to_deg(a), 48.0 + k * 6.0)
		prev.add_child(br)
		_cyl(br, 0.035, 0.07, 1.3, Vector3(0, 0.65, 0), bark, Vector3.ZERO, 0.0, 0.95, 8)
		# 中文：枝梢小杈 / forked twig at the branch tip
		_cyl(br, 0.02, 0.04, 0.5, Vector3(0.12, 1.35, 0), bark, Vector3(0, 0, -30.0), 0.0, 0.95, 6)
	# 中文：六簇粉红花团——深浅粉球+深红花苞 / six blossom clusters of light/dark pink + buds
	var spots: Array[Vector3] = [
		Vector3(0.7, 2.5, 0.3), Vector3(-0.6, 2.7, -0.5), Vector3(-0.2, 2.2, 0.8),
		Vector3(0.5, 2.9, -0.7), Vector3(0.0, 3.1, 0.1), Vector3(-0.85, 2.35, 0.45),
	]
	for ci in range(6):
		var root := Node3D.new()
		var sp: Vector3 = spots[ci]
		root.position = sp
		add_child(root)
		for j in range(5):
			var off := Vector3(
				_hash_noise(ci * 31 + j, 1) * 0.22,
				_hash_noise(ci * 31 + j, 2) * 0.18,
				_hash_noise(ci * 31 + j, 3) * 0.22)
			var r := 0.13 + absf(_hash_noise(ci * 31 + j, 4)) * 0.09
			var col: Color = pink_l if (ci + j) % 2 == 0 else pink
			_sph(root, r, off, col)
		# 中文：两枚深红花苞 / two deep-pink buds
		for b in range(2):
			_sph(root, 0.07, Vector3(_hash_noise(ci * 7 + b, 5) * 0.3, 0.2 + b * 0.08,
				_hash_noise(ci * 7 + b, 6) * 0.3), Color(0.85, 0.35, 0.48))
	# 中文：八片飘落花瓣 / eight drifting petals
	for pi in range(8):
		var p := Petal.new()
		var a := pi * TAU / 8.0
		var rr := 1.2 + absf(_hash_noise(pi * 13, 1)) * 1.4
		p.position = Vector3(cos(a) * rr, 2.0 + absf(_hash_noise(pi * 17, 2)) * 1.8, sin(a) * rr)
		p.phase = _hash_noise(pi * 19, 3) * TAU
		p.fall = 0.28 + absf(_hash_noise(pi * 23, 4)) * 0.14
		p.sway = 0.45 + absf(_hash_noise(pi * 29, 5)) * 0.35
		p.spin = 1.2 + absf(_hash_noise(pi * 5, 6)) * 1.4
		_box(p, Vector3(0.09, 0.012, 0.065), Vector3.ZERO, Color(0.96, 0.72, 0.80))
		add_child(p)
		_petals.append(p)

func _process(d: float) -> void:
	## 中文：花瓣螺旋缓降，落地后从树冠重洒 / petals spiral down, respawn from the crown on landing
	## English: petals spiral down and respawn from the crown on landing
	_t += d
	for pi in range(_petals.size()):
		var p: Petal = _petals[pi]
		p.position.y -= p.fall * d
		p.position.x += cos(_t * 1.7 + p.phase) * p.sway * d
		p.position.z += sin(_t * 1.4 + p.phase) * p.sway * d
		p.rotation_degrees.y += p.spin * d * 57.3
		p.rotation_degrees.z = sin(_t * 2.2 + p.phase) * 40.0
		if p.position.y < 0.02:
			_respawn += 1
			var a := _hash_noise(_respawn * 37, 1) * TAU
			var rr := 0.8 + absf(_hash_noise(_respawn * 41, 2)) * 1.6
			p.position = Vector3(cos(a) * rr, 3.2 + absf(_hash_noise(_respawn * 43, 3)) * 0.8, sin(a) * rr)
			p.phase = _hash_noise(_respawn * 47, 4) * TAU
