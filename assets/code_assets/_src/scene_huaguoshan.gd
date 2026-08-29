extends "res://assets/scene_base.gd"
## @id scene_huaguoshan
## @name 花果山 / Flower-Fruit Mountain
## @category scene
## @tags scene,mountain,waterfall,peach,west,场景,山,瀑布,桃树,西游记
## @desc 美猴王故乡花果山：三重青峰、飞瀑垂潭、虬枝桃林粉花团簇、落英缤纷的洞天福地。
## @usage var s := preload("res://assets/scene_huaguoshan.gd").new(); add_child(s)

var _petals: Array[MeshInstance3D] = []   ## 飘落花瓣 / falling petals
var _petal_ph: Array[float] = []          ## 花瓣相位种子 / per-petal phase seeds
var _pet_t := 0.0

func _ready() -> void:
	## 中文：组合构建花果山——暖阳、草地、三峰、瀑布水潭、桃林与山石。
	## English: compose Flower-Fruit Mountain — warm sun, meadow, triple
	##          peaks, waterfall pool, peach grove and boulders.
	# 暖阳 / warm sunlight
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.8)
	sun.light_energy = 1.35
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 12.0, 14.0)
	fill.light_color = Color(0.9, 0.95, 1.0)
	fill.light_energy = 0.55
	fill.omni_range = 60.0
	add_child(fill)
	# 草地 / grassy meadow
	_ground(self, 110.0, 110.0, Color(0.22, 0.42, 0.20), 0.95)
	# 三重青山：主峰居中偏后，左右辅弼 / three green peaks
	var main_peak := _mountain(self, 27.0, 58.0, Color(0.20, 0.44, 0.25), false, 0.27, 20, 10)
	main_peak.position = Vector3(0.0, 0.0, -26.0)
	var left_peak := _mountain(self, 17.0, 34.0, Color(0.27, 0.51, 0.30), false, 0.22)
	left_peak.position = Vector3(-35.0, 0.0, -48.0)
	var right_peak := _mountain(self, 13.0, 25.0, Color(0.32, 0.56, 0.32), false, 0.20)
	right_peak.position = Vector3(29.0, 0.0, -55.0)
	# 次级翠岗 / secondary green knolls
	var knoll_a := _mountain(self, 7.0, 9.0, Color(0.36, 0.60, 0.34), false, 0.18, 12, 6)
	knoll_a.position = Vector3(-18.0, 0.0, -8.0)
	var knoll_b := _mountain(self, 5.5, 7.0, Color(0.38, 0.62, 0.35), false, 0.16, 12, 6)
	knoll_b.position = Vector3(14.0, 0.0, -6.0)
	# 主峰飞瀑：从山腰垂落到水潭 / waterfall from mid-peak into the pool
	var falls := _waterfall(self, 5.2, 30.0, 0.5, Color(0.78, 0.90, 0.97, 0.72))
	falls.position = Vector3(2.0, 30.5, -9.5)
	# 山脚水潭承接 / pool at the falls foot
	var pool := _water(self, 16.0, 11.0, Color(0.12, 0.34, 0.44, 0.85), 0.05)
	pool.position = Vector3(2.0, 0.25, 1.0)
	# 潭边卵石 / pebbles by the pool
	for i: int in range(6):
		var a := 0.6 + i * 0.5
		var pr := 0.18 + 0.1 * sin(i * 2.7)
		var st := _sph(self, pr, Vector3(2.0 + cos(a) * 8.2, pr * 0.7, 1.0 + sin(a) * 5.4),
			Color(0.52, 0.50, 0.47), Vector3(1.0, 0.65, 1.0))
		st.rotation_degrees.y = i * 37.0
	# 桃林错落 / scattered peach grove
	_peach_tree(Vector3(-14.0, 0.0, 6.0), 3.4, 1.0)
	_peach_tree(Vector3(-8.5, 0.0, 13.5), 2.7, 0.8)
	_peach_tree(Vector3(10.5, 0.0, 10.0), 3.8, 1.15)
	_peach_tree(Vector3(17.0, 0.0, 2.0), 3.0, 0.9)
	_peach_tree(Vector3(5.0, 0.0, 18.5), 2.4, 0.7)
	_peach_tree(Vector3(-21.0, 0.0, -2.0), 2.9, 0.85)
	# 山石点缀 / boulders
	_boulder(Vector3(-25.0, 0.0, 12.0), 1.4)
	_boulder(Vector3(22.0, 0.0, 14.0), 1.0)
	_boulder(Vector3(-6.0, 0.0, 26.0), 0.7)
	# 飘落花瓣 / drifting petals
	for i: int in range(14):
		var ph := (i / 14.0) * TAU
		var pet := _box(self, Vector3(0.09, 0.02, 0.06),
			Vector3(-14.0 + fposmod(ph * 9.1, 30.0), 4.5 + fposmod(ph * 5.3, 4.0),
				-2.0 + fposmod(ph * 7.7, 18.0)), Color(0.98, 0.75, 0.80))
		var pm: StandardMaterial3D = pet.material_override
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pet.rotation_degrees = Vector3(ph * 31.0, ph * 57.0, ph * 17.0)
		_petals.append(pet)
		_petal_ph.append(ph)

func _peach_tree(pos: Vector3, h: float, scl: float) -> void:
	## 中文：单棵桃树——三段虬曲树干 + 斜出枯枝 + 粉花团簇 + 根部落瓣。
	## English: one peach tree — 3-segment gnarled trunk, slanted branches,
	##          clustered pink blossoms and fallen petals at the root.
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scl
	add_child(root)
	# 虬曲主干三段 / gnarled trunk in 3 segments
	var p0 := Vector3(0.0, 0.0, 0.0)
	var p1 := Vector3(0.3 * h * 0.2, h * 0.45, 0.1)
	var p2 := Vector3(0.12 * h * 0.2, h * 0.78, -0.18)
	var p3 := Vector3(0.42 * h * 0.2, h, -0.05)
	_limb(root, p0, p1, 0.16 * h * 0.4, Color(0.34, 0.26, 0.20))
	_limb(root, p1, p2, 0.13 * h * 0.4, Color(0.34, 0.26, 0.20))
	_limb(root, p2, p3, 0.10 * h * 0.4, Color(0.36, 0.28, 0.22))
	# 斜出虬枝 / slanted branches
	var tips := [
		Vector3(0.85, h * 0.72, 0.55), Vector3(-0.75, h * 0.85, 0.15),
		Vector3(0.1, h * 1.05, -0.65), Vector3(-0.35, h * 0.6, 0.75),
	]
	for i: int in range(tips.size()):
		var from := p1.lerp(p3, 0.4 + 0.2 * i)
		_limb(root, from, tips[i], 0.06 * h * 0.4, Color(0.38, 0.30, 0.23))
		# 枝端粉花团 / blossom clusters at branch tips
		for j: int in range(3):
			var off := Vector3(0.16 * cos(j * 2.4 + i), 0.1 * j, 0.16 * sin(j * 2.1 + i))
			var cr := (0.22 + 0.06 * j) * h * 0.4
			var pink := Color(0.95, 0.60, 0.66) if (i + j) % 2 == 0 else Color(1.0, 0.78, 0.80)
			var fl := _sph(root, cr, tips[i] + off + Vector3(0.0, 0.1, 0.0), pink)
			var fm: StandardMaterial3D = fl.material_override
			fm.roughness = 0.9
	# 冠心加密花团 / denser clusters at the crown
	for i: int in range(4):
		var ca := i * 1.9
		_sph(root, 0.2 * h * 0.4, p3 + Vector3(0.3 * cos(ca), 0.15, 0.3 * sin(ca)), Color(1.0, 0.72, 0.76))
	# 根部落瓣 / fallen petals at the root
	for i: int in range(3):
		var fp := _box(root, Vector3(0.1, 0.015, 0.07),
			Vector3(0.4 - 0.35 * i, 0.02, 0.3 + 0.25 * i), Color(0.97, 0.72, 0.78))
		fp.rotation_degrees.y = 43.0 * i
	# 隆起树根 / raised roots
	for i: int in range(3):
		var ra := i * 2.2 + 0.5
		_sph(root, 0.1 * h * 0.5, Vector3(0.3 * cos(ra), 0.03, 0.3 * sin(ra)), Color(0.32, 0.24, 0.18))

func _limb(p: Node, a: Vector3, b: Vector3, r: float, col: Color) -> MeshInstance3D:
	## 中文：连接两点的枝干圆柱（四元数对齐，兼容任意父级变换）。
	## English: branch cylinder between two points (quaternion-aligned,
	##          safe under any parent transform).
	var mid := (a + b) * 0.5
	var len := a.distance_to(b) + r * 0.2
	var mi := _cyl(p, r * 0.75, r, len, mid, col)
	mi.position = mid
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() < 0.001:
		if dir.y < 0.0:
			mi.quaternion = Quaternion(Vector3(1.0, 0.0, 0.0), PI)
	else:
		mi.quaternion = Quaternion(axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	return mi

func _boulder(pos: Vector3, r: float) -> void:
	## 中文：山石——主石球 + 错位副石 / boulder — main rock plus offset chunks
	_sph(self, r, pos, Color(0.5, 0.48, 0.45), Vector3(1.0, 0.8, 0.9), 0.0, 0.95)
	_sph(self, r * 0.55, pos + Vector3(r * 0.7, r * 0.25, r * 0.3), Color(0.45, 0.43, 0.4), Vector3(1.0, 0.85, 1.0), 0.0, 0.95)
	_sph(self, r * 0.35, pos + Vector3(-r * 0.6, r * 0.1, -r * 0.4), Color(0.55, 0.53, 0.5), Vector3.ONE, 0.0, 0.95)

func _process(d: float) -> void:
	## 中文：花瓣飘落——下落 + 侧漂 + 自旋，落地后重置到高处随机位。
	## English: petals drift down with side sway and spin, resetting high
	##          at a pseudo-random spot upon landing.
	_pet_t += d
	for i: int in range(_petals.size()):
		var mi := _petals[i]
		var ph := _petal_ph[i]
		mi.position.y -= (0.55 + 0.2 * sin(ph * 2.3)) * d
		mi.position.x += sin(_pet_t * 1.1 + ph) * 0.55 * d
		mi.rotation_degrees.y += (25.0 + ph * 14.0) * d
		mi.rotation_degrees.x += 11.0 * d
		if mi.position.y < 0.06:
			mi.position.y = 4.5 + fposmod(ph * 5.3, 4.0)
			mi.position.x = -14.0 + fposmod(ph * 9.1, 30.0)
			mi.position.z = -2.0 + fposmod(ph * 7.7, 18.0)
