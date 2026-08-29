extends "res://assets/scene_base.gd"
## @id   scene_mountain_range
## @name 群山连绵 / Mountain Range
## @category scene
## @tags scene,mountain,nature,landscape,snow,场景,山川,群山,雪峰,风景
## @desc 六座错落山峰（远峰高峻带雪顶、近峰浑圆覆碎石），山脚碎石滩散布，谷地雾霭与山腰流云 _process 缓移。
## @usage preload("res://assets/scene_mountain_range.gd").new()

## 中文：山峰表 [x, z, 底半径, 高, 颜色档] / peak table [x, z, base radius, height, color tier]
## English: peak table [x, z, base radius, height, color tier]
const PEAKS := [
	[-62, -95, 55, 108, 0],
	[28, -118, 72, 128, 0],
	[-14, -78, 38, 74, 1],
	[52, -52, 26, 48, 1],
	[-46, -28, 21, 36, 2],
	[16, -14, 14, 25, 2],
]

var _t := 0.0
var _drifters: Array[Node3D] = []
var _drift_spd: Array[float] = []

func _ready() -> void:
	## 中文：谷地+群峰+碎石+云雾 / valley floor, peaks, scree, mist & drifting clouds
	## English: valley floor, peaks, scree, mist & drifting clouds
	# 中文：谷地底板下沉 0.35m——本素材常与草原/城墙等主场景地面叠加，
	#      共面会 Z-fighting 闪烁 / sunk 0.35 m: often layered over grassland
	#      or city-wall floors — coplanar planes z-fight and flicker
	var valley := _ground(self, 280.0, 190.0, Color(0.36, 0.40, 0.29))
	valley.position.y = -0.35
	var cols: Array[Color] = [
		Color(0.40, 0.45, 0.56),   # 远：青灰 / far: blue-gray
		Color(0.45, 0.43, 0.39),   # 中：棕灰 / mid: brown-gray
		Color(0.39, 0.36, 0.31),   # 近：土褐 / near: earthy brown
	]
	for i in range(PEAKS.size()):
		var px: float = PEAKS[i][0]
		var pz: float = PEAKS[i][1]
		var pr: float = PEAKS[i][2]
		var ph: float = PEAKS[i][3]
		var pc: Color = cols[PEAKS[i][4]]
		var m := _mountain(self, pr, ph, pc, ph > 45.0, 0.24, 16, 8)
		m.position = Vector3(px, 0, pz)
		# 中文：近峰脚下撒碎石带 / scree apron at the feet of near peaks
		if PEAKS[i][4] >= 1:
			_scree(px, pz, pr)
	# 中文：谷地雾霭 / valley mist
	for mi in range(3):
		var mp := Vector3(_hash_noise(mi * 11 + 3, 1) * 70.0, 1.1, _hash_noise(mi * 11 + 6, 2) * 40.0 - 10.0)
		var mist := _sph(self, 16.0, mp, Color(0.93, 0.96, 1.0), Vector3(1.7, 0.12, 1.0))
		var mm := _mat(Color(0.93, 0.96, 1.0, 0.18), 0.0, 1.0)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.material_override = mm
	# 中文：两缕山腰流云 / two drifting clouds near the ridges
	for ci in range(2):
		var sd := ci * 53 + 21
		var cloud := Node3D.new()
		cloud.position = Vector3(_hash_noise(sd, 1) * 60.0, 46.0 + ci * 14.0, -60.0 - ci * 25.0)
		for j in range(3):
			var off := Vector3((j - 1.0) * 5.5, _hash_noise(sd + j, 2) * 1.2, _hash_noise(sd + j, 3) * 3.0)
			var puff := _sph(cloud, 3.6 + absf(_hash_noise(sd + j, 4)) * 2.2, off, Color(0.96, 0.97, 1.0), Vector3(1.7, 0.55, 1.0))
			var pm := _mat(Color(0.96, 0.97, 1.0, 0.55), 0.0, 1.0)
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			puff.material_override = pm
		add_child(cloud)
		_drifters.append(cloud)
		_drift_spd.append(1.2 + _hash_noise(sd, 5) * 0.6)

func _process(d: float) -> void:
	## 中文：流云顺风缓移 / drifting clouds move downwind
	## English: drifting clouds move downwind
	_t += d
	for ci in range(_drifters.size()):
		var c: Node3D = _drifters[ci]
		c.position.x += d * _drift_spd[ci]
		if c.position.x > 110.0:
			c.position.x = -110.0

func _scree(px: float, pz: float, pr: float) -> void:
	## 中文：山脚碎石——环形散布的乱石块 / scree apron of scattered rocks around a peak base
	## English: scree apron of scattered rocks around a peak base
	for k in range(9):
		var a := _hash_noise(k * 17 + int(px), 3) * TAU
		var dist := pr * (1.05 + absf(_hash_noise(k * 29 + int(pz), 5)) * 0.35)
		var rs := 0.5 + absf(_hash_noise(k * 31 + int(px), 7)) * 1.0
		var rock := _box(self, Vector3(rs, rs * 0.62, rs * 0.85),
			Vector3(px + cos(a) * dist, rs * 0.28, pz + sin(a) * dist),
			Color(0.44, 0.42, 0.38),
			Vector3(_hash_noise(k * 13, 1) * 18.0, _hash_noise(k * 13, 2) * 180.0, _hash_noise(k * 13, 3) * 18.0))
		rock.scale = Vector3(1.0, 0.75 + absf(_hash_noise(k * 7, 9)) * 0.5, 1.0)
