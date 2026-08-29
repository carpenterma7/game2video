extends "res://assets/wp_base.gd"
## @id   wp_iron_chain
## @name 铁索链 / Iron Chain
## @category weapon
## @tags 三国,软兵,铁链,铁环,短刺棒,iron chain
## @desc 铁索链：十二枚铁环交替垂直扣成长链，两端各接带刺短棒，中段缠皮握把。/ Iron chain: twelve rings interlinked in alternating planes, spiked short batons at both ends, leather-wrapped center grip.
## @usage preload("res://assets/wp_iron_chain.gd").new()

const LINKS := 12  ## 链环数 / link count

func _ready() -> void:
	var iron := Color(0.36, 0.35, 0.39)    ## 铁环 / iron rings
	var hi := Color(0.55, 0.55, 0.6)       ## 亮铁 / bright iron
	var leather := Color(0.3, 0.18, 0.1)   ## 皮缠 / leather wrap
	# ===== 链环（交替垂直排列成链）/ interlocked rings in alternating planes
	for i in range(LINKS):
		var yy := -0.5 + i * (1.0 / (LINKS - 1.0))
		_torus(self, 0.05, 0.013, Vector3(0, yy, 0), iron,
			Vector3(90, 0, 0) if i % 2 == 0 else Vector3(0, 0, 90), 0.85, 0.35)
	# ===== 中段皮握把 / leather grip over the middle links
	_cyl(self, 0.038, 0.038, 0.2, Vector3.ZERO, leather, Vector3.ZERO, 0.0, 0.95, 10)
	_torus(self, 0.036, 0.009, Vector3(0, 0.11, 0), leather, Vector3.ZERO, 0.0, 0.95)
	_torus(self, 0.036, 0.009, Vector3(0, -0.11, 0), leather, Vector3.ZERO, 0.0, 0.95)
	# ===== 两端带刺短棒 / spiked batons at both ends
	for side: float in [-1.0, 1.0]:
		var ey := side * 0.62
		_cyl(self, 0.018, 0.022, 0.24, Vector3(0, ey, 0), hi, Vector3(180, 0, 0) if side < 0.0 else Vector3.ZERO, 0.85, 0.35, 8)
		_sph(self, 0.032, Vector3(0, ey + side * 0.13, 0), hi, Vector3.ONE, 0.85, 0.35)
		# 棒端三刺 / three spikes around each baton head
		for k in range(3):
			var ang := k / 3.0 * TAU
			var dir := Vector3(cos(ang), side * 0.55, sin(ang)).normalized()
			var sp := _cyl(self, 0.0, 0.011, 0.07, Vector3(0, ey + side * 0.13, 0) + dir * 0.05, hi, Vector3.ZERO, 0.9, 0.3, 6)
			sp.quaternion = Quaternion(Vector3.UP, dir)
		# 端帽 / end cap
		_sph(self, 0.016, Vector3(0, ey + side * 0.165, 0), iron, Vector3.ONE, 0.85, 0.35)
