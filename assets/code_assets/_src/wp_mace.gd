extends "res://assets/wp_base.gd"
## @id   wp_mace
## @name 狼牙骨朵 / Wolf-Fang Mace
## @category weapon
## @tags 三国,锤,狼牙棒,骨朵,刺球,兽首柄,mace
## @desc 狼牙骨朵：铁刺球锤头三环小锥刺阵列，柄底铸兽首衔环，硬木柄缠绳。/ Wolf-fang mace: spike-studded iron ball head in three latitudinal rings, a cast beast-head pommel with a bite ring, wrapped hardwood handle.
## @usage preload("res://assets/wp_mace.gd").new()

const HEAD_Y := 0.68  ## 锤头圆心高 / hammer head center height

func _ready() -> void:
	var wood := Color(0.4, 0.18, 0.1)      ## 硬木柄 / hardwood handle
	var iron := Color(0.33, 0.32, 0.36)    ## 黑铁 / dark iron
	var bronze := Color(0.68, 0.5, 0.24)   ## 兽首铜 / bronze beast head
	var spike_c := Color(0.6, 0.6, 0.66)   ## 刺尖亮铁 / bright spikes
	# ===== 柄（旋转体）/ handle
	_lathe(self, [
		[0.0, 0.0], [0.018, 0.0], [0.021, 0.35], [0.024, 0.72], [0.026, 0.78], [0.0, 0.78],
	], wood, Vector3(0, -0.4, 0), Vector3.ZERO, 10, 0.05, 0.7)
	_grip(self, 0.03, 0.32, Vector3.ZERO)
	# 颈箍 / neck collar below the head
	_torus(self, 0.028, 0.009, Vector3(0, 0.42, 0), iron, Vector3.ZERO, 0.8, 0.4)
	# ===== 锤头球 / hammer ball head
	var head_c := Vector3(0, HEAD_Y, 0)
	_sph(self, 0.115, head_c, iron, Vector3.ONE, 0.75, 0.4)
	# ===== 狼牙刺（三环+两极）/ wolf-fang spikes in three rings plus poles
	var spike_rings: Array = [[0.0, 8], [0.62, 7], [-0.62, 7], [1.18, 4], [-1.18, 4]]
	for ri: Array in spike_rings:
		var lat: float = ri[0]
		var cnt: int = ri[1]
		for k in range(cnt):
			var phi := k / float(cnt) * TAU + lat
			var dir := Vector3(cos(phi) * cos(lat), sin(lat), sin(phi) * cos(lat)).normalized()
			var sp := _cyl(self, 0.0, 0.013, 0.065, head_c + dir * 0.108, spike_c, Vector3.ZERO, 0.9, 0.3, 6)
			sp.quaternion = Quaternion(Vector3.UP, dir)
	# 上下极刺 / polar spikes
	_cyl(self, 0.0, 0.013, 0.07, head_c + Vector3(0, 0.13, 0), spike_c, Vector3.ZERO, 0.9, 0.3, 6)
	_cyl(self, 0.0, 0.013, 0.07, head_c + Vector3(0, -0.13, 0), spike_c, Vector3(180, 0, 0), 0.9, 0.3, 6)
	# ===== 柄底兽首衔环 / beast-head pommel with bite ring
	_sph(self, 0.055, Vector3(0, -0.48, 0), bronze, Vector3.ONE, 0.85, 0.35)
	_box(self, Vector3(0.05, 0.035, 0.045), Vector3(0, -0.5, 0.055), bronze, Vector3(-12, 0, 0), 0.85, 0.35)
	_sph(self, 0.01, Vector3(0, -0.49, 0.082), Color(0.15, 0.12, 0.1), Vector3.ONE, 0.0, 0.6)
	# 双眼 / eyes
	_sph(self, 0.011, Vector3(0.026, -0.44, 0.04), Color(0.75, 0.2, 0.1), Vector3.ONE, 0.2, 0.4)
	_sph(self, 0.011, Vector3(-0.026, -0.44, 0.04), Color(0.75, 0.2, 0.1), Vector3.ONE, 0.2, 0.4)
	# 双耳 / ears
	_cyl(self, 0.0, 0.014, 0.045, Vector3(0.036, -0.42, 0), bronze, Vector3(-10, 0, -14), 0.85, 0.35, 6)
	_cyl(self, 0.0, 0.014, 0.045, Vector3(-0.036, -0.42, 0), bronze, Vector3(10, 0, 14), 0.85, 0.35, 6)
	# 衔环 / bite ring
	_torus(self, 0.028, 0.008, Vector3(0, -0.555, 0.02), bronze, Vector3(90, 0, 0), 0.85, 0.35)
