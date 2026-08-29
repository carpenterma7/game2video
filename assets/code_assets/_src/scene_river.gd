extends "res://assets/scene_base.gd"
## @id   scene_river
## @name 大江东去 / Great River
## @category scene
## @tags scene,river,water,nature,reeds,场景,大江,河流,水面,芦苇
## @desc 90m×40m 动态水面（顶点波浪着色器）+两岸沙洲卵石+江心沙洲+岸边芦苇丛（细长胶囊，_process 迎风轻摆）。
## @usage preload("res://assets/scene_river.gd").new()

var _t := 0.0
var _reeds: Array[Node3D] = []
var _reed_tilt: Array[float] = []
var _reed_phase: Array[float] = []

func _ready() -> void:
	## 中文：江面、两岸、沙洲、卵石与芦苇 / water, banks, shoals, pebbles & reeds
	## English: water, banks, shoals, pebbles & reeds
	# 中文：主水面（波浪+波光着色器）/ main water sheet (vertex waves + shimmer)
	_water(self, 90.0, 40.0, Color(0.07, 0.22, 0.38, 0.86), 0.05)
	# 中文：两岸沙洲带 / sandy shoal strips on both banks
	for side in [-1.0, 1.0]:
		_box(self, Vector3(92.0, 0.35, 4.5), Vector3(0, 0.16, side * 19.6),
			Color(0.68, 0.60, 0.44), Vector3(-side * 4.0, 0, 0))
		# 中文：草坡堤岸 / grassy embankment
		_box(self, Vector3(92.0, 0.9, 15.0), Vector3(0, 0.55, side * 27.2),
			Color(0.33, 0.42, 0.22), Vector3(side * 5.0, 0, 0))
	# 中文：卵石滩——沿岸散布扁平卵石 / pebble strand along the water line
	var peb_cols: Array[Color] = [Color(0.50, 0.48, 0.44), Color(0.42, 0.38, 0.32), Color(0.55, 0.52, 0.46)]
	for i in range(16):
		var side := -1.0 if i % 2 == 0 else 1.0
		var px := -42.0 + (i / 2.0) * 11.2 + _hash_noise(i * 13, 1) * 2.2
		var pz := side * (18.5 + absf(_hash_noise(i * 17, 2)) * 1.8)
		var r := 0.14 + absf(_hash_noise(i * 19, 3)) * 0.17
		_sph(self, r, Vector3(px, 0.2, pz), peb_cols[i % 3], Vector3(1.0, 0.55, 0.85))
	# 中文：江心沙洲（扁椭沙丘+几粒卵石）/ mid-river shoal with pebbles
	var bar := _sph(self, 4.0, Vector3(12, 0.06, -3), Color(0.70, 0.63, 0.47), Vector3(2.0, 0.16, 0.8))
	bar.rotation_degrees.y = 8.0
	for k in range(3):
		_sph(self, 0.16 + k * 0.05, Vector3(12.0 - 3.5 + k * 3.0, 0.22, -3.0 + _hash_noise(k * 7, 1) * 1.4),
			Color(0.52, 0.48, 0.42), Vector3(1.0, 0.5, 0.9))
	# 中文：芦苇丛（迎岸而立）/ reed clusters along the banks
	_reed_cluster(Vector3(-32, 0, 18.8))
	_reed_cluster(Vector3(-6, 0, 18.2))
	_reed_cluster(Vector3(26, 0, -18.6))
	_reed_cluster(Vector3(44, 0, -18.2))
	_reed_cluster(Vector3(15.5, 0, -2.0), true)

func _process(d: float) -> void:
	## 中文：芦苇迎风轻摆（各株相位错开）/ reeds sway in the wind with per-stalk phase
	## English: reeds sway in the wind with per-stalk phase
	_t += d
	for ri in range(_reeds.size()):
		var p: Node3D = _reeds[ri]
		var base: float = _reed_tilt[ri]
		p.rotation_degrees.z = base + sin(_t * 1.5 + _reed_phase[ri]) * 3.4
		p.rotation_degrees.x = sin(_t * 1.1 + _reed_phase[ri] * 0.7) * 1.6

func _reed_cluster(at: Vector3, dry := false) -> void:
	## 中文：一丛芦苇——5 株细长胶囊+棕色穗尖，单株枢轴可摆
	## English: one reed cluster — five slim capsules with brown tips on swaying pivots
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var sd := int(at.x * 3.0 + at.z * 7.0) + 11
	for j in range(5):
		var piv := Node3D.new()
		var h := 1.6 + absf(_hash_noise(sd + j, 1)) * 0.9
		var ox := _hash_noise(sd + j, 2) * 0.7
		var oz := _hash_noise(sd + j, 3) * 0.5
		piv.position = Vector3(ox, 0, oz)
		var tilt := _hash_noise(sd + j, 4) * 6.0
		piv.rotation_degrees.z = tilt
		root.add_child(piv)
		# 中文：茎秆——绿色或枯黄 / stalk — green or dry yellow
		var col := Color(0.30, 0.44, 0.20) if (j % 3 != 0 and not dry) else Color(0.60, 0.55, 0.30)
		_cap(piv, 0.028, h, Vector3(0, h * 0.5, 0), col)
		# 中文：隔株加穗尖 / tassel tip on every other stalk
		if j % 2 == 0:
			_cap(piv, 0.05, 0.3, Vector3(0, h + 0.12, 0), Color(0.45, 0.35, 0.18))
		_reeds.append(piv)
		_reed_tilt.append(tilt)
		_reed_phase.append(_hash_noise(sd + j, 5) * TAU)
