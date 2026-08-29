extends "res://assets/scene_base.gd"
## @id scene_demon_cave
## @name 妖洞 / Demon Cave
## @category scene
## @tags scene,cave,bones,dark,web,west,场景,妖洞,兽骨,蛛网,幽绿,西游记
## @desc 妖怪巢穴：黑岩叠涩拱门、柱顶骷髅、兽骨排插、幽绿火把明灭、交叉蛛网与尖刺陷阱。
## @usage var s := preload("res://assets/demon_cave.gd").new(); add_child(s)

var _flames: Array[Node3D] = []          ## 幽绿火焰容器 / green flame pivots
var _flame_ph: Array[float] = []
var _flame_mats: Array[StandardMaterial3D] = []
var _fire_lights: Array[OmniLight3D] = []  ## 火把点光 / torch lights
var _cave_t := 0.0

const DARKROCK := Color(0.15, 0.14, 0.14)   ## 黑岩 / black rock
const BONE := Color(0.90, 0.87, 0.80)       ## 兽骨白 / bone white

func _ready() -> void:
	## 中文：组合构建妖洞——黑岩拱门、兽骨、蛛网、幽绿火把、妖王座与尖刺。
	## English: compose the demon lair — black arch, bones, cobwebs, green
	##          torches, the demon throne and spike traps.
	# 暗冷环境 + 洞内幽绿 / dim cold ambience plus inner green glow
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-65.0, -30.0, 0.0)
	sun.light_color = Color(0.35, 0.38, 0.42)
	sun.light_energy = 0.55
	add_child(sun)
	# 暗土地面 / dark earth floor
	_ground(self, 58.0, 48.0, Color(0.15, 0.12, 0.11), 0.96)
	# ===== 洞口黑岩拱门 / black-rock gate arch =====
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		_box(self, Vector3(2.3, 7.0, 2.3), Vector3(side * 3.7, 3.5, -1.0), DARKROCK,
			Vector3(0.0, 4.0 * side, 2.5 * side))
		# 柱顶骷髅 / skull atop the pillar
		var skull := _sph(self, 0.42, Vector3(side * 3.7, 7.5, -1.0), BONE)
		skull.scale = Vector3(0.9, 1.0, 1.05)
		_sph(self, 0.09, Vector3(side * 3.7 - 0.15, 7.55, 0.28), Color(0.05, 0.05, 0.05))
		_sph(self, 0.09, Vector3(side * 3.7 + 0.15, 7.55, 0.28), Color(0.05, 0.05, 0.05))
		_box(self, Vector3(0.4, 0.2, 0.3), Vector3(side * 3.7, 7.05, 0.25), BONE)  ## 下颌 / jaw
	# 叠涩尖拱：横梁渐短上收 / corbelled pointed arch of shortening beams
	var beams := [
		[9.4, 7.1], [8.2, 8.0], [6.8, 8.9], [5.2, 9.8], [3.4, 10.6],
	]
	for i: int in range(beams.size()):
		var wdt: float = beams[i][0]
		var yy: float = beams[i][1]
		_box(self, Vector3(wdt, 0.85, 2.4), Vector3(0.0, yy, -1.2), DARKROCK,
			Vector3(1.2 * (i % 2), 2.5 * i, 0.0))
	# 压顶獠牙石 / fanged capstone
	_box(self, Vector3(4.2, 1.5, 3.0), Vector3(0.0, 11.6, -1.2), DARKROCK, Vector3(2.0, 5.0, 2.0))
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		_cyl(self, 0.03, 0.22, 0.8, Vector3(side * 1.6, 10.9, 0.1), DARKROCK)  ## 拱缘獠牙 / fangs
	# 洞内深黑 / pitch-dark depth
	_box(self, Vector3(7.4, 7.0, 0.5), Vector3(0.0, 3.5, -6.0), Color(0.02, 0.02, 0.03))
	# ===== 兽骨排 / bone picket rows =====
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		for i: int in range(4):
			var bx := side * (5.8 + i * 0.9)
			var bz := 2.2 + 0.4 * i
			# 弯骨两段 / curved bone in 2 segments
			_limb(Vector3(bx, 0.0, bz), Vector3(bx - side * 0.4, 1.6, bz + 0.2), 0.09, BONE)
			_limb(Vector3(bx - side * 0.4, 1.6, bz + 0.2), Vector3(bx - side * 0.9, 2.1, bz + 0.45), 0.07, BONE)
			_sph(self, 0.12, Vector3(bx - side * 0.9, 2.15, bz + 0.45), BONE)  ## 骨端 / bone knob
	# 散落碎骨 / scattered bones
	for i: int in range(4):
		_sph(self, 0.1 + 0.04 * sin(i * 2.2), Vector3(-4.0 + i * 2.4, 0.1, 5.5 + 0.7 * sin(i * 3.1)), BONE)
		_box(self, Vector3(0.5, 0.07, 0.09), Vector3(-4.5 + i * 2.2, 0.06, 4.4 + 0.5 * i), BONE,
			Vector3(0.0, i * 47.0, 0.0))
	# ===== 幽绿火把 / eerie green torches =====
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		var torch := Node3D.new()
		torch.position = Vector3(side * 2.4, 0.0, -3.5)
		add_child(torch)
		_cyl(torch, 0.05, 0.07, 1.7, Vector3(0.0, 0.85, 0.0), Color(0.32, 0.22, 0.14))  ## 木柄 / handle
		_cyl(torch, 0.11, 0.09, 0.18, Vector3(0.0, 1.75, 0.0), Color(0.45, 0.35, 0.25))  ## 托架 / sconce
		var flame := Node3D.new()
		flame.position = Vector3(0.0, 1.9, 0.0)
		torch.add_child(flame)
		var green_mat := _glow(Color(0.35, 1.0, 0.45), 2.6)
		green_mat.albedo_color = Color(0.45, 1.0, 0.5, 0.85)
		var cone := _cyl(flame, 0.02, 0.24, 0.75, Vector3(0.0, 0.38, 0.0), Color(0.45, 1.0, 0.5))
		cone.material_override = green_mat
		var core := _sph(flame, 0.09, Vector3(0.0, 0.18, 0.0), Color(0.9, 1.0, 0.85))
		var corem := _glow(Color(0.85, 1.0, 0.8), 3.2)
		core.material_override = corem
		_flames.append(flame)
		_flame_ph.append(s * 1.9)
		_flame_mats.append(green_mat)
		var tl := OmniLight3D.new()
		tl.position = Vector3(side * 2.4, 2.2, -3.5)
		tl.light_color = Color(0.35, 0.95, 0.4)
		tl.light_energy = 1.3
		tl.omni_range = 9.0
		add_child(tl)
		_fire_lights.append(tl)
	# ===== 蛛网 / cobweb in the inner corner =====
	var web := Node3D.new()
	web.position = Vector3(2.6, 4.4, -4.2)
	add_child(web)
	var web_col := Color(0.72, 0.72, 0.75)
	for i: int in range(8):   ## 放射丝 / radial threads
		var wa := i * 0.785 + 0.3
		var wl := 0.9 + 0.5 * sin(i * 2.3)
		var strand := _box(web, Vector3(wl, 0.012, 0.012),
			Vector3(cos(wa) * wl * 0.5, sin(wa) * wl * 0.5, 0.0), web_col,
			Vector3(0.0, 0.0, rad_to_deg(wa)))
		var sm: StandardMaterial3D = strand.material_override
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(0.72, 0.72, 0.75, 0.65)
	for r: int in range(2):   ## 环丝（折线近似）/ ring threads
		var rr := 0.45 + r * 0.34
		for i: int in range(8):
			var a0 := i * 0.785 + 0.3
			var a1 := a0 + 0.785
			var m0 := Vector3(cos(a0) * rr, sin(a0) * rr, 0.0)
			var m1 := Vector3(cos(a1) * rr, sin(a1) * rr, 0.0)
			var seg := _box(web, Vector3(m0.distance_to(m1), 0.01, 0.01), (m0 + m1) * 0.5, web_col,
				Vector3(0.0, 0.0, rad_to_deg(atan2(m1.y - m0.y, m1.x - m0.x))))
			var sm: StandardMaterial3D = seg.material_override
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.albedo_color = Color(0.72, 0.72, 0.75, 0.55)
	# 网心蜘蛛 / spider at the hub
	var spider := _sph(web, 0.11, Vector3(0.0, 0.0, 0.05), Color(0.08, 0.06, 0.06))
	spider.scale = Vector3(1.0, 0.8, 1.3)
	for i: int in range(6):
		var la := i * 1.05 + 0.4
		_box(web, Vector3(0.3, 0.01, 0.01), Vector3(cos(la) * 0.25, sin(la) * 0.25, 0.05),
			Color(0.08, 0.06, 0.06), Vector3(0.0, 0.0, rad_to_deg(-la)))
	# ===== 尖刺陷阱圈 / spike trap ring =====
	for i: int in range(12):
		var a := (i / 12.0) * TAU + 0.13
		var sh := 0.7 + 0.3 * sin(i * 2.7)
		_cyl(self, 0.01, 0.15, sh, Vector3(cos(a) * 6.2, sh * 0.5, 3.5 + sin(a) * 5.5), DARKROCK)
	# 妖王黑座 / demon throne silhouette
	var throne := Node3D.new()
	throne.position = Vector3(0.0, 0.0, -7.5)
	add_child(throne)
	_box(throne, Vector3(2.2, 0.6, 1.8), Vector3(0.0, 0.3, 0.0), Color(0.08, 0.07, 0.07))
	_box(throne, Vector3(1.8, 0.7, 1.5), Vector3(0.0, 0.95, 0.0), Color(0.06, 0.05, 0.05))
	_box(throne, Vector3(2.0, 3.2, 0.45), Vector3(0.0, 2.8, -0.65), Color(0.05, 0.04, 0.04))
	# 背板幽绿轮廓光 / green rim glow on the backrest
	var rim_mat := _glow(Color(0.3, 0.9, 0.4), 1.8)
	rim_mat.albedo_color = Color(0.3, 0.9, 0.4, 0.8)
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		var rim := _box(throne, Vector3(0.08, 3.0, 0.08), Vector3(side * 1.0, 2.8, -0.42), Color(0.3, 0.9, 0.4))
		rim.material_override = rim_mat
	# 洞顶黑钟乳 / dark stalactites
	for i: int in range(4):
		var sx := -2.0 + i * 1.4
		var sh := 0.9 + 0.5 * sin(i * 2.9)
		_cyl(self, 0.02, 0.26, sh, Vector3(sx, 6.6 - sh * 0.5, -3.4), DARKROCK)

func _limb(a: Vector3, b: Vector3, r: float, col: Color) -> MeshInstance3D:
	## 中文：连接两点的圆柱（四元数对齐）/ cylinder between two points (quaternion-aligned)
	var mid := (a + b) * 0.5
	var len := a.distance_to(b) + r * 0.2
	var mi := _cyl(self, r * 0.7, r, len, mid, col)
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
	## 中文：幽绿火苗跳动、火光明灭 / green flames flicker and lights waver
	_cave_t += d
	for i: int in range(_flames.size()):
		var flame := _flames[i]
		var ph := _flame_ph[i]
		var fl := 1.0 + 0.2 * sin(_cave_t * 13.0 + ph) + 0.1 * sin(_cave_t * 29.0 + ph * 2.0)
		flame.scale = Vector3(1.0 + 0.06 * sin(_cave_t * 9.0 + ph), fl, 1.0 + 0.06 * cos(_cave_t * 8.0 + ph))
		_flame_mats[i].emission_energy_multiplier = 2.6 * (0.75 + 0.25 * sin(_cave_t * 15.0 + ph))
		_fire_lights[i].light_energy = 1.3 * (0.8 + 0.2 * sin(_cave_t * 12.0 + ph))
