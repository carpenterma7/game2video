extends "res://assets/scene_base.gd"
## @id scene_dragon_palace
## @name 东海水晶宫 / Dragon Crystal Palace
## @category scene
## @tags scene,underwater,coral,throne,west,场景,龙宫,海底,珊瑚,宝座,西游记
## @desc 东海龙王水晶宫：蓝绿环境光、白沙地面、彩色珊瑚丛、夜明珠柱列、龙纹宝座、气泡与摇曳海草。
## @usage var s := preload("res://assets/scene_dragon_palace.gd").new(); add_child(s)

var _bubbles: Array[MeshInstance3D] = []   ## 上浮气泡 / rising bubbles
var _bubble_ph: Array[float] = []
var _weeds: Array[MeshInstance3D] = []     ## 海草 / sea weeds
var _weed_ph: Array[float] = []
var _pearls: Array[StandardMaterial3D] = []  ## 夜明珠材质 / pearl materials
var _aq_t := 0.0

const JADE_W := Color(0.88, 0.94, 0.96)   ## 白玉 / white jade
const GOLD := Color(0.88, 0.70, 0.25)     ## 金 / gold

func _ready() -> void:
	## 中文：组合构建水晶宫——青碧水光、白沙波纹、珊瑚、珠柱、宝座、珍珠与游气。
	## English: compose the Crystal Palace — aquamarine light, rippled white
	##          sand, corals, pearl columns, the throne, pearls and bubbles.
	# 蓝绿环境光 / aquamarine lighting
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60.0, 30.0, 0.0)
	sun.light_color = Color(0.35, 0.7, 0.85)
	sun.light_energy = 1.0
	add_child(sun)
	var core := OmniLight3D.new()
	core.position = Vector3(0.0, 6.0, -2.0)
	core.light_color = Color(0.5, 0.85, 0.95)
	core.light_energy = 1.8
	core.omni_range = 30.0
	add_child(core)
	# 白沙地面 / white-sand floor
	_ground(self, 68.0, 58.0, Color(0.88, 0.87, 0.80), 0.5)
	# 沙纹 / sand ripples
	for i: int in range(7):
		var rz := 8.0 + i * 3.2
		_box(self, Vector3(30.0 + 6.0 * sin(i * 1.8), 0.03, 0.3),
			Vector3(2.0 * sin(i * 2.4), 0.03, rz - 16.0), Color(0.82, 0.81, 0.73))
	# 珊瑚丛：彩色分叉 / branching corals in assorted hues
	var coral_spots := [
		[Vector3(-16.0, 0.0, 6.0), Color(0.92, 0.30, 0.24)],
		[Vector3(-11.0, 0.0, 12.0), Color(0.95, 0.55, 0.18)],
		[Vector3(13.0, 0.0, 9.0), Color(0.94, 0.50, 0.58)],
		[Vector3(18.0, 0.0, 3.0), Color(0.72, 0.30, 0.55)],
		[Vector3(-20.0, 0.0, -4.0), Color(0.90, 0.42, 0.30)],
		[Vector3(20.0, 0.0, -6.0), Color(0.85, 0.35, 0.45)],
	]
	for c in coral_spots:
		_coral(c[0], c[1], 1.5 + 0.5 * absf(sin(c[0].x)))
	# 夜明珠柱列：后侧扇形 / pearl-topped column colonnade in a fan
	for i: int in range(8):
		var side := -1.0 if i < 4 else 1.0
		var k := i % 4
		var px := side * (5.5 + k * 3.4)
		var pz := -8.5 - k * 1.9
		_cyl(self, 0.34, 0.42, 5.2, Vector3(px, 2.6, pz), JADE_W, Vector3(0.0, side * 4.0, 0.0))
		_cyl(self, 0.52, 0.55, 0.22, Vector3(px, 5.3, pz), JADE_W)      ## 柱头托盘 / capital
		var pearl := _sph(self, 0.5, Vector3(px, 5.9, pz), Color(0.85, 0.97, 1.0))
		var pm := _glow(Color(0.6, 0.92, 1.0), 2.3)
		pm.albedo_color = Color(0.9, 0.98, 1.0, 0.95)
		pearl.material_override = pm
		_pearls.append(pm)
	# 龙纹宝座 / dragon throne
	var throne := Node3D.new()
	throne.position = Vector3(0.0, 0.0, -13.5)
	add_child(throne)
	_box(throne, Vector3(4.4, 0.45, 3.1), Vector3(0.0, 0.22, 0.0), JADE_W)
	_box(throne, Vector3(3.8, 0.45, 2.6), Vector3(0.0, 0.67, 0.0), Color(0.92, 0.95, 0.97))
	_box(throne, Vector3(3.1, 0.5, 2.0), Vector3(0.0, 1.15, 0.0), JADE_W)
	_box(throne, Vector3(2.7, 0.75, 2.0), Vector3(0.0, 1.78, 0.0), GOLD)          ## 座身 / seat
	_box(throne, Vector3(2.4, 0.22, 1.5), Vector3(0.0, 2.25, 0.1), Color(0.45, 0.2, 0.5))  ## 紫垫 / cushion
	_box(throne, Vector3(2.9, 3.6, 0.5), Vector3(0.0, 3.8, -0.75), GOLD)          ## 高背 / tall back
	# 背板蟠龙：S 形金柱 + 鳞点 / coiling dragon in S-curves with scale dots
	var drag_segs := [
		[Vector3(-1.0, 2.9, -0.45), Vector3(-0.35, 3.5, -0.45)],
		[Vector3(-0.35, 3.5, -0.45), Vector3(0.45, 3.2, -0.45)],
		[Vector3(0.45, 3.2, -0.45), Vector3(1.0, 4.1, -0.45)],
		[Vector3(1.0, 4.1, -0.45), Vector3(0.3, 4.7, -0.45)],
	]
	for s in drag_segs:
		_limb(throne, s[0], s[1], 0.09, Color(0.95, 0.82, 0.4))
	for i: int in range(5):
		_sph(throne, 0.07, Vector3(-0.8 + i * 0.45, 3.3 + 0.5 * sin(i * 1.9), -0.38),
			Color(0.98, 0.88, 0.5))
	# 龙头扶手球 / dragon-head armrest knobs
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		_cyl(throne, 0.1, 0.12, 1.0, Vector3(side * 1.35, 2.2, 0.35), GOLD)
		_sph(throne, 0.3, Vector3(side * 1.35, 2.75, 0.35), Color(0.95, 0.8, 0.4))
		_cyl(throne, 0.02, 0.06, 0.3, Vector3(side * 1.35, 3.05, 0.2), GOLD, Vector3(20.0, 0.0, side * 20.0))
		_cyl(throne, 0.02, 0.06, 0.3, Vector3(side * 1.15, 3.0, 0.35), GOLD, Vector3(20.0, 0.0, side * -20.0))
		_sph(throne, 0.05, Vector3(side * 1.25, 2.82, 0.55), Color(0.1, 0.1, 0.1))  ## 龙眼 / eye
	# 珍珠堆与贝壳 / pearl pile on a clam shell
	var clam := Node3D.new()
	clam.position = Vector3(9.5, 0.0, 2.0)
	add_child(clam)
	_sph(clam, 1.0, Vector3(0.0, 0.1, 0.0), Color(0.93, 0.86, 0.84), Vector3(1.15, 0.3, 1.0))
	for i: int in range(6):
		var ra := i * 0.5
		_box(clam, Vector3(0.12, 0.5, 0.4), Vector3(cos(ra) * 0.7, 0.25, sin(ra) * 0.6),
			Color(0.88, 0.78, 0.76), Vector3(0.0, ra * 40.0, 12.0))
	for i: int in range(5):
		var pearl := _sph(clam, 0.13 + 0.05 * sin(i * 2.4), Vector3(-0.3 + i * 0.16, 0.42, 0.1 * sin(i * 3.1)),
			Color(0.95, 0.97, 1.0))
		var pm := _glow(Color(0.8, 0.95, 1.0), 1.4)
		pearl.material_override = pm
	# 海草丛 / swaying weed clusters
	for i: int in range(5):
		var wx := -14.0 + i * 6.5
		var wz := 16.0 - 3.5 * absf(sin(i * 1.7))
		for j: int in range(3):
			var weed := _box(self, Vector3(0.1, 1.6 + 0.5 * j, 0.05),
				Vector3(wx + 0.22 * j, 0.8 + 0.25 * j, wz - 0.18 * j), Color(0.16, 0.5, 0.3))
			_weeds.append(weed)
			_weed_ph.append(i * 1.3 + j * 0.9)
	# 上浮气泡 / rising bubbles
	for i: int in range(9):
		var ph := (i / 9.0) * TAU
		var b := _sph(self, 0.1 + 0.06 * sin(i * 2.7),
			Vector3(-10.0 + fposmod(ph * 8.3, 24.0), 0.4 + fposmod(ph * 5.1, 5.0), -6.0 + fposmod(ph * 4.7, 14.0)),
			Color(0.75, 0.92, 0.98))
		var bm: StandardMaterial3D = b.material_override
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.8, 0.95, 1.0, 0.38)
		bm.rim_enabled = true
		bm.rim = 0.6
		_bubbles.append(b)
		_bubble_ph.append(ph)

func _coral(pos: Vector3, col: Color, h: float) -> void:
	## 中文：一丛珊瑚——弯主干 + 三分支 + 枝端亮球 + 底裙石。
	## English: a coral cluster — curved trunk, three branches, bright tips
	##          and a rocky skirt at the base.
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_limb(root, Vector3(0.0, 0.0, 0.0), Vector3(0.25, h * 0.55, 0.15), 0.16, col)
	_limb(root, Vector3(0.25, h * 0.55, 0.15), Vector3(0.1, h, -0.1), 0.1, col)
	var tips := [
		[Vector3(0.25, h * 0.55, 0.15), Vector3(0.75, h * 0.8, 0.5), 0.055],
		[Vector3(0.25, h * 0.55, 0.15), Vector3(-0.4, h * 0.75, 0.35), 0.05],
		[Vector3(0.1, h, -0.1), Vector3(0.35, h * 1.25, -0.4), 0.045],
	]
	for t in tips:
		_limb(root, t[0], t[1], t[2], col)
		var tip_col := Color(col.r * 1.15 + 0.08, col.g * 1.15 + 0.08, col.b * 1.15 + 0.08)
		_sph(root, 0.09, t[1], tip_col)
	# 底部裙石 / rocky skirt
	_sph(root, 0.5, Vector3(0.1, 0.12, 0.1), Color(0.6, 0.58, 0.55), Vector3(1.0, 0.45, 1.0), 0.0, 0.95)

func _limb(p: Node, a: Vector3, b: Vector3, r: float, col: Color) -> MeshInstance3D:
	## 中文：连接两点的圆柱（四元数对齐）/ cylinder between two points (quaternion-aligned)
	var mid := (a + b) * 0.5
	var len := a.distance_to(b) + r * 0.2
	var mi := _cyl(p, r * 0.7, r, len, mid, col)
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
	## 中文：气泡上浮摆动、海草摇曳、夜明珠呼吸。
	## English: bubbles wobble upward, weeds sway, pearls breathe.
	_aq_t += d
	for i: int in range(_bubbles.size()):
		var b := _bubbles[i]
		var ph := _bubble_ph[i]
		b.position.y += (0.5 + 0.18 * sin(ph)) * d
		b.position.x += sin(_aq_t * 1.6 + ph) * 0.3 * d
		if b.position.y > 7.5:
			b.position.y = 0.35
			b.position.x = -10.0 + fposmod(ph * 8.3, 24.0)
			b.position.z = -6.0 + fposmod(ph * 4.7, 14.0)
	for i: int in range(_weeds.size()):
		var w := _weeds[i]
		w.rotation_degrees.z = 10.0 * sin(_aq_t * 1.4 + _weed_ph[i])
		w.rotation_degrees.x = 5.0 * sin(_aq_t * 1.1 + _weed_ph[i] * 1.7)
	for pm: StandardMaterial3D in _pearls:
		pm.emission_energy_multiplier = 2.3 + 0.5 * sin(_aq_t * 2.0)
