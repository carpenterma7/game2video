extends "res://assets/scene_base.gd"
## @id scene_moon_palace
## @name 广寒宫 / Moon-Palace of Chill
## @category scene
## @tags scene,moon,cold,osmanthus,rabbit,west,场景,月宫,冷月,桂树,玉兔,西游记
## @desc 清冷月宫：蓝白雾色与冷月光、白玉宫殿、淡金叶团桂树、玉兔捣药台起落、桂花缓落、皓月当空。
## @usage var s := preload("res://assets/scene_moon_palace.gd").new(); add_child(s)

var _pestle: MeshInstance3D               ## 捣药杵 / mortar pestle
var _pestle_base_y := 0.0
var _blossoms: Array[MeshInstance3D] = []  ## 飘落桂花 / drifting osmanthus
var _blossom_ph: Array[float] = []
var _moon_mat: StandardMaterial3D         ## 月盘发光材质 / moon disc material
var _moon_t := 0.0

const MOONJADE := Color(0.92, 0.95, 0.98)   ## 白玉 / moon-white jade

func _ready() -> void:
	## 中文：组合构建广寒宫——冷雾环境、霜地、月宫、桂树、捣药台与圆月。
	## English: compose the Moon Palace — chilly fog, frosty ground, the
	##          palace, the osmanthus tree, the rabbit's mortar and the moon.
	# 冷雾蓝白环境 / cold foggy ambience
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.07, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.5, 0.7)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.68, 0.85)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon_light := DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-38.0, 25.0, 0.0)
	moon_light.light_color = Color(0.72, 0.82, 1.0)
	moon_light.light_energy = 1.0
	add_child(moon_light)
	# 霜白地面 / frosty ground
	_ground(self, 72.0, 60.0, Color(0.80, 0.84, 0.90), 0.7)
	# ===== 广寒宫殿 / the palace =====
	var palace := Node3D.new()
	palace.position = Vector3(7.0, 0.0, -9.0)
	add_child(palace)
	_box(palace, Vector3(11.0, 0.8, 8.0), Vector3(0.0, 0.4, 0.0), MOONJADE)
	_box(palace, Vector3(9.4, 0.7, 6.6), Vector3(0.0, 1.15, 0.0), Color(0.95, 0.96, 0.99))
	_box(palace, Vector3(8.2, 3.6, 5.6), Vector3(0.0, 3.3, 0.0), MOONJADE)       ## 殿身 / body
	# 门洞与窗棂 / doorways and lattice
	for i: int in range(2):
		_box(palace, Vector3(0.9, 1.9, 0.14), Vector3(-1.4 + i * 2.8, 2.4, 2.86), Color(0.16, 0.22, 0.34))
		_box(palace, Vector3(0.08, 1.9, 0.12), Vector3(-1.4 + i * 2.8, 2.4, 2.9), Color(0.6, 0.7, 0.85))
	# 淡蓝瓦顶双层 / double pale-blue roofs
	_box(palace, Vector3(10.6, 0.5, 7.4), Vector3(0.0, 5.5, 0.0), Color(0.45, 0.6, 0.78), Vector3(-5.0, 0.0, 0.0))
	_box(palace, Vector3(7.6, 0.45, 5.4), Vector3(0.0, 7.3, 0.0), Color(0.45, 0.6, 0.78), Vector3(-6.0, 0.0, 0.0))
	# 檐口白边 / white eave edges
	_box(palace, Vector3(10.4, 0.16, 0.3), Vector3(0.0, 5.2, 3.6), MOONJADE)
	_box(palace, Vector3(7.4, 0.16, 0.3), Vector3(0.0, 7.05, 2.6), MOONJADE)
	# 翘角 / upturned corners
	for c in [[-5.2, 5.7], [5.2, 5.7], [-3.7, 7.5], [3.7, 7.5]]:
		var cx: float = c[0]
		var cy: float = c[1]
		_box(palace, Vector3(1.6, 0.14, 0.8), Vector3(cx * 1.06, cy + 0.4, 1.6), Color(0.45, 0.6, 0.78),
			Vector3(0.0, 0.0, 24.0 if cx < 0.0 else -24.0))
	# 正脊 / ridge
	_box(palace, Vector3(7.8, 0.35, 0.4), Vector3(0.0, 8.0, 0.0), MOONJADE)
	# ===== 月宫桂树 / the great osmanthus tree =====
	var tree := Node3D.new()
	tree.position = Vector3(-6.0, 0.0, 1.0)
	add_child(tree)
	var p0 := Vector3(0.0, 0.0, 0.0)
	var p1 := Vector3(0.5, 2.4, 0.2)
	var p2 := Vector3(0.2, 4.2, -0.5)
	var p3 := Vector3(0.7, 5.6, 0.1)
	_limb(tree, p0, p1, 0.42, Color(0.34, 0.29, 0.23))
	_limb(tree, p1, p2, 0.32, Color(0.34, 0.29, 0.23))
	_limb(tree, p2, p3, 0.24, Color(0.36, 0.31, 0.24))
	# 树干纹理深沟 / dark bark grooves
	for i: int in range(4):
		_box(tree, Vector3(0.05, 3.6, 0.06),
			Vector3(0.28 + 0.12 * sin(i * 2.1), 1.8 + 0.5 * i, 0.18 + 0.1 * cos(i * 1.7)), Color(0.24, 0.2, 0.16))
	# 主枝 / main branches
	var tips := [
		[Vector3(0.5, 2.4, 0.2), Vector3(1.9, 4.0, 1.2), 0.14],
		[Vector3(0.2, 4.2, -0.5), Vector3(-1.5, 5.2, 0.4), 0.13],
		[Vector3(0.7, 5.6, 0.1), Vector3(0.2, 6.4, -1.1), 0.11],
		[Vector3(0.5, 2.4, 0.2), Vector3(-0.8, 3.6, -1.4), 0.1],
	]
	for t in tips:
		_limb(tree, t[0], t[1], t[2], Color(0.37, 0.32, 0.25))
	# 淡金叶冠：外深内亮两层 / pale-gold canopy in two tones
	for i: int in range(8):
		var a := (i / 8.0) * TAU
		var cr := 1.25 + 0.35 * sin(i * 2.3)
		_sph(tree, cr, Vector3(0.4 + cos(a) * 1.6, 5.4 + 0.9 * sin(i * 1.9), 0.2 + sin(a) * 1.5),
			Color(0.85, 0.75, 0.48))
	for i: int in range(4):
		var a := (i / 4.0) * TAU + 0.6
		_sph(tree, 0.85, Vector3(0.4 + cos(a) * 0.9, 5.9, 0.2 + sin(a) * 0.9), Color(0.96, 0.88, 0.6))
	# 根部月岩 / moon rocks at the roots
	for i: int in range(3):
		_sph(tree, 0.35, Vector3(0.5 * cos(i * 2.2), 0.1, 0.5 * sin(i * 2.2) - 0.2),
			Color(0.7, 0.74, 0.8), Vector3(1.0, 0.7, 0.9))
	# ===== 玉兔捣药台 / jade rabbit's mortar stand =====
	var stand := Node3D.new()
	stand.position = Vector3(2.5, 0.0, 5.0)
	add_child(stand)
	_box(stand, Vector3(1.7, 0.2, 1.3), Vector3(0.0, 0.1, 0.0), Color(0.75, 0.78, 0.82))  ## 捣药台 / stand
	_cyl(stand, 0.42, 0.48, 0.6, Vector3(0.0, 0.5, 0.0), Color(0.72, 0.75, 0.78))          ## 石臼 / mortar
	_cyl(stand, 0.32, 0.34, 0.1, Vector3(0.0, 0.78, 0.0), Color(0.2, 0.22, 0.26))           ## 臼口 / mortar mouth
	for s: int in range(2):                                                                 ## 臼耳 / mortar ears
		var side := 1.0 if s == 0 else -1.0
		_cyl(stand, 0.06, 0.08, 0.18, Vector3(side * 0.46, 0.5, 0.0), Color(0.72, 0.75, 0.78))
	# 药末 / powder dots
	for i: int in range(3):
		_sph(stand, 0.04, Vector3(-0.1 + i * 0.1, 0.82, 0.05 * sin(i * 2.6)), Color(0.92, 0.92, 0.95))
	# 木杵（起落动画）/ wooden pestle (animated)
	_pestle = _cyl(stand, 0.06, 0.075, 1.15, Vector3(0.0, 1.15, 0.0), Color(0.5, 0.38, 0.26))
	_pestle.rotation_degrees = Vector3(16.0, 0.0, 10.0)
	_pestle_base_y = 1.15
	_sph(stand, 0.1, Vector3(-0.16, 1.68, 0.3), Color(0.55, 0.42, 0.28))                    ## 杵柄头 / handle knob
	# ===== 皓月与月晕 / the bright moon with halo =====
	var disc := _cyl(self, 6.0, 6.0, 0.35, Vector3(-8.0, 20.0, -55.0), Color(1.0, 0.98, 0.92))
	disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_moon_mat = _glow(Color(0.95, 0.97, 1.0), 2.2)
	_moon_mat.albedo_color = Color(1.0, 0.99, 0.95, 0.95)
	disc.material_override = _moon_mat
	var halo_disc := _cyl(self, 7.6, 7.6, 0.1, Vector3(-8.0, 20.0, -54.5), Color(0.8, 0.88, 1.0))
	halo_disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var hm := _glow(Color(0.7, 0.82, 1.0), 1.0)
	hm.albedo_color = Color(0.8, 0.9, 1.0, 0.22)
	halo_disc.material_override = hm
	# 玉阶小径 / jade-stepped path
	for i: int in range(4):
		_box(self, Vector3(1.4, 0.12, 0.9), Vector3(2.5 - i * 0.7, 0.06, 7.5 + i * 0.9), MOONJADE)
	# 月岩散布 / scattered moon rocks
	for i: int in range(3):
		_sph(self, 0.5 + 0.2 * sin(i * 2.8), Vector3(-14.0 + i * 4.5, 0.2, 8.0 + 2.0 * sin(i * 1.9)),
			Color(0.72, 0.76, 0.82), Vector3(1.0, 0.7, 0.9))
	# 飘落桂花 / drifting osmanthus blossoms
	var b_mat := _glow(Color(0.95, 0.88, 0.55), 1.6)
	b_mat.albedo_color = Color(0.96, 0.9, 0.6, 0.95)
	for i: int in range(12):
		var ph := (i / 12.0) * TAU
		var bl := _box(self, Vector3(0.055, 0.055, 0.02),
			Vector3(-8.0 + fposmod(ph * 6.7, 12.0), 2.0 + fposmod(ph * 4.3, 5.0), -2.0 + fposmod(ph * 5.9, 10.0)),
			Color(0.96, 0.9, 0.6))
		bl.material_override = b_mat
		_blossoms.append(bl)
		_blossom_ph.append(ph)

func _limb(p: Node, a: Vector3, b: Vector3, r: float, col: Color) -> MeshInstance3D:
	## 中文：连接两点的圆柱（四元数对齐）/ cylinder between two points (quaternion-aligned)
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

func _process(d: float) -> void:
	## 中文：玉杵捣药起落、桂花飘落、月盘微呼吸。
	## English: the pestle pounds, blossoms drift down, the moon breathes.
	_moon_t += d
	# 捣药：提起-落下的节奏 / pounding rhythm: raise then strike
	var pound := absf(sin(_moon_t * 2.6))
	_pestle.position.y = _pestle_base_y + 0.22 * pound
	_pestle.rotation_degrees.x = 16.0 - 10.0 * pound
	# 桂花飘落 / blossoms fall
	for i: int in range(_blossoms.size()):
		var bl := _blossoms[i]
		var ph := _blossom_ph[i]
		bl.position.y -= (0.45 + 0.15 * sin(ph * 2.7)) * d
		bl.position.x += sin(_moon_t * 0.9 + ph) * 0.4 * d
		bl.rotation_degrees.y += (40.0 + ph * 12.0) * d
		if bl.position.y < 0.04:
			bl.position.y = 6.5 + fposmod(ph * 4.3, 4.0)
			bl.position.x = -8.0 + fposmod(ph * 6.7, 12.0)
			bl.position.z = -2.0 + fposmod(ph * 5.9, 10.0)
	# 月光呼吸 / moonlight breathes
	_moon_mat.emission_energy_multiplier = 2.2 + 0.3 * sin(_moon_t * 0.8)
