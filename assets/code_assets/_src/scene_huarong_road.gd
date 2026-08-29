extends "res://assets/scene_base.gd"
## @id   scene_huarong_road
## @name 华容道 / Huarong Trail
## @category scene
## @tags scene,trail,mud,cliff,road,场景,华容道,泥泞,山道
## @desc 泥泞窄道：深色车辙路带蜿蜒、两侧峭壁夹峙、歪脖枯树、积水泥洼与半埋残轮。/ Muddy narrow trail: dark rutted path winding between steep cliffs, crooked dead trees, puddles and a half-buried broken wheel.
## @usage preload("res://assets/scene_huarong_road.gd").new()

func _ready() -> void:
	## 中文：泥地、路带、峭壁、枯树、水洼与残轮 / mud, trail, cliffs, dead trees, puddles & wheel
	## English: mud, trail, cliffs, dead trees, puddles & wheel
	_ground(self, 84.0, 48.0, Color(0.3, 0.26, 0.18))
	# ===== 泥泞路带（三段微折）/ muddy trail in three bent segments
	for s in range(3):
		var seg_x := -26.0 + s * 26.0
		var ry := -6.0 + s * 6.0
		_box(self, Vector3(27.0, 0.07, 6.5), Vector3(seg_x, 0.04, 0), Color(0.2, 0.15, 0.1), Vector3(0, ry, 0))
		# 两道车辙 / wheel ruts on both sides
		for rz: float in [-1.6, 1.6]:
			_box(self, Vector3(26.0, 0.03, 0.4), Vector3(seg_x, 0.09, rz), Color(0.13, 0.1, 0.07), Vector3(0, ry, 0))
	# 积水泥洼 ×3 / muddy puddles
	for pi in range(3):
		var pz := -1.2 + pi * 1.2
		var px := -18.0 + pi * 16.0
		_cyl(self, 0.5 + pi * 0.15, 0.62 + pi * 0.15, 0.03, Vector3(px, 0.11, pz),
			Color(0.16, 0.13, 0.1), Vector3.ZERO, 0.45, 0.12, 14)
	# ===== 两侧峭壁 / cliffs on both sides
	for side: float in [-1.0, 1.0]:
		for w in range(3):
			var wx := -26.0 + w * 26.0
			var ww := 9.0 + absf(_hash_noise(w * 7 + int(side), 1)) * 5.0
			var wh := 9.5 + absf(_hash_noise(w * 11 + int(side), 2)) * 4.5
			_box(self, Vector3(ww, wh, 7.0), Vector3(wx, wh * 0.42, side * 12.5),
				Color(0.42, 0.37, 0.3) if w % 2 == 0 else Color(0.36, 0.31, 0.26),
				Vector3(side * -5.0, _hash_noise(w * 13, 3) * 4.0, side * 3.0))
		# 壁后山体 / rock masses behind the walls
		var mc := _mountain(self, 16.0, 20.0, Color(0.38, 0.34, 0.28), false, 0.32, 12, 6)
		mc.position = Vector3(-18.0, 0, side * 30.0)
		var mc2 := _mountain(self, 13.0, 15.0, Color(0.4, 0.36, 0.3), false, 0.3, 10, 5)
		mc2.position = Vector3(20.0, 0, side * 28.0)
		# 散石 / scattered rocks
		for k in range(3):
			var rs := 0.5 + absf(_hash_noise(k * 17 + int(side), 4)) * 0.9
			_box(self, Vector3(rs, rs * 0.7, rs * 0.8), Vector3(-20.0 + k * 18.0, rs * 0.3, side * 8.2),
				Color(0.44, 0.4, 0.34), Vector3(_hash_noise(k * 7, 5) * 20.0, _hash_noise(k * 7, 6) * 90.0, 0))
	# ===== 歪脖枯树 ×2 / crooked dead trees on the cliff tops
	_dead_tree(Vector3(-12.0, 10.2, -9.5))
	_dead_tree(Vector3(16.0, 11.0, 9.8))
	# ===== 半埋残轮 / half-buried broken wheel
	var wp := Node3D.new()
	wp.position = Vector3(6.0, 0.1, 2.6)
	wp.rotation_degrees = Vector3(-70.0, 20.0, 0)
	add_child(wp)
	_torus(wp, 0.55, 0.07, Vector3.ZERO, Color(0.35, 0.24, 0.13), Vector3(90, 0, 0), 0.0, 0.9)
	for k in range(4):
		var sa := k / 4.0 * 180.0
		_box(wp, Vector3(0.05, 0.5, 0.05), Vector3(0, cos(deg_to_rad(sa)) * 0.28, sin(deg_to_rad(sa)) * 0.28),
			Color(0.4, 0.28, 0.15), Vector3(sa, 0, 0))
	_cyl(wp, 0.04, 0.04, 1.3, Vector3.ZERO, Color(0.4, 0.28, 0.15), Vector3(0, 0, 90), 0.0, 0.9, 8)
	# 薄雾 / thin mist
	for mi in range(2):
		var mist := _sph(self, 7.0, Vector3(-14.0 + mi * 26.0, 1.0, 4.0 - mi * 8.0), Color(0.85, 0.87, 0.9), Vector3(2.0, 0.1, 1.0))
		var mm := _mat(Color(0.85, 0.87, 0.9, 0.12), 0.0, 1.0)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.material_override = mm

func _dead_tree(at: Vector3) -> void:
	## 中文：歪脖枯树——弯干两折+秃枝 / crooked dead tree — bent trunk in two kinks & bare twigs
	## English: crooked dead tree — bent trunk in two kinks & bare twigs
	var bark := Color(0.26, 0.21, 0.16)
	_cyl(self, 0.08, 0.15, 2.4, at + Vector3(0, 1.2, 0), bark, Vector3(0, 0, 10))
	_cyl(self, 0.05, 0.08, 1.9, at + Vector3(0.45, 3.1, 0), bark, Vector3(0, 0, 26))
	var dirs: Array[Vector3] = [Vector3(0.8, 0.6, 0.1), Vector3(-0.3, 0.9, 0.5), Vector3(0.1, 1.0, -0.7)]
	for dvec: Vector3 in dirs:
		var dn := dvec.normalized()
		var bl := 0.9 + dn.x * 0.3
		var br := _cyl(self, 0.015, 0.035, bl, at + Vector3(0.5, 3.7, 0) + dn * (bl * 0.5), bark)
		br.quaternion = Quaternion(Vector3.UP, dn)
