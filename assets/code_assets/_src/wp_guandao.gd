extends "res://assets/wp_base.gd"
## @id   wp_guandao
## @name 青龙偃月刀 / Green Dragon Crescent Blade
## @category weapon
## @tags 三国,长柄,大刀,关羽,红缨,月牙刃
## @desc 关羽青龙偃月刀：三米漆木长杆、约300°弧宽大月牙刃、刀背铜钉纹、杆末铜錞与一圈红缨。/ Guan Yu's Green Dragon Crescent Blade: 3m lacquered shaft, wide ~300-degree crescent ring, brass studs on the spine, bronze butt ferrule and a ring of red tassels.
## @usage preload("res://assets/wp_guandao.gd").new()

const POLE_TOP := 1.66      ## 杆顶（刃座）/ shaft top at blade socket
const POLE_BOT := -1.42     ## 杆底（錞座）/ shaft bottom at ferrule
const HUB_Y := 1.96         ## 月牙刃圆心高度 / crescent ring center height

func _ready() -> void:
	var wood := Color(0.42, 0.16, 0.10)       ## 漆杆 / lacquered wood
	var brass := Color(0.72, 0.52, 0.18)      ## 铜件 / brass
	var steel := Color(0.78, 0.80, 0.84)      ## 刃钢 / blade steel
	# ===== 长杆（旋转体：微锥+两道竹节箍）/ long shaft with subtle taper
	_lathe(self, [
		[0.0, 0.0], [0.018, 0.0], [0.022, 0.5], [0.023, 1.5], [0.02, 2.98], [0.0, 3.0],
	], wood, Vector3(0, POLE_BOT, 0), Vector3.ZERO, 10, 0.05, 0.7)
	# 上段杆（伸出刃座承尖）/ upper pole stub above socket
	_cyl(self, 0.014, 0.017, 0.44, Vector3(0, HUB_Y + 0.12, 0), wood, Vector3.ZERO, 0.05, 0.7, 10)
	# ===== 握把缠绳 / wrapped grip at origin
	_grip(self, 0.03, 0.36, Vector3.ZERO)
	# 杆中部铜箍 ×2 / mid-shaft brass collars
	_torus(self, 0.024, 0.008, Vector3(0, 0.62, 0), brass, Vector3.ZERO, 0.85, 0.35)
	_torus(self, 0.024, 0.008, Vector3(0, -0.62, 0), brass, Vector3.ZERO, 0.85, 0.35)
	# ===== 刃座铜套（杆与月牙连接）/ brass blade socket
	_cyl(self, 0.03, 0.036, 0.3, Vector3(0, POLE_TOP + 0.04, 0), brass, Vector3.ZERO, 0.85, 0.35, 10)
	_torus(self, 0.035, 0.012, Vector3(0, POLE_TOP + 0.18, 0), brass, Vector3.ZERO, 0.85, 0.35)
	_torus(self, 0.035, 0.012, Vector3(0, POLE_TOP - 0.1, 0), brass, Vector3.ZERO, 0.85, 0.35)
	# 前撑臂：铜套接月牙内缘 / front strut from socket to crescent inner edge
	_box(self, Vector3(0.05, 0.28, 0.045), Vector3(0.1, POLE_TOP + 0.16, 0), brass, Vector3(0, 0, 52), 0.85, 0.35)
	# ===== 宽大月牙刃（约300°弧，立刃面，开口朝后）/ wide crescent ring ~300 deg
	_arc_band(self, 0.30, 0.035, 0.26, 300.0, steel, Vector3(0, HUB_Y, 0), Vector3(90, 0, 0), 30)
	# 刃口开锋环（外缘亮色细带）/ sharpened outer edge highlight
	_arc_band(self, 0.425, 0.028, 0.02, 300.0, Color(0.88, 0.9, 0.93), Vector3(0, HUB_Y, 0), Vector3(90, 0, 0), 30)
	# ===== 刀背铜钉纹（内缘 9 颗）/ 9 brass studs along inner spine
	for i in range(9):
		var a := deg_to_rad(-140.0 + i * 35.0)
		_sph(self, 0.013, Vector3(cos(a) * 0.158, HUB_Y - sin(a) * 0.158, 0), brass, Vector3.ONE, 0.9, 0.3)
	# ===== 杆顶尖锋（穿出月牙中心的枪锋）/ small spear finial above ring center
	_taper_blade(self, 0.24, 0.045, 0.003, 0.02, steel, Vector3(0, HUB_Y + 0.44, 0))
	_cyl(self, 0.016, 0.016, 0.05, Vector3(0, HUB_Y + 0.32, 0), brass, Vector3.ZERO, 0.85, 0.35, 8)
	# ===== 杆末錞（铜镦）/ bronze butt ferrule
	_lathe(self, [
		[0.0, -0.16], [0.02, -0.15], [0.03, -0.06], [0.024, -0.01], [0.0, -0.01],
	], brass, Vector3(0, POLE_BOT + 0.16, 0), Vector3.ZERO, 10, 0.85, 0.35)
	# ===== 红缨（刃座下一圈垂缨）/ red tassel ring below socket
	var red := Color(0.78, 0.1, 0.08)
	_torus(self, 0.032, 0.012, Vector3(0, POLE_TOP - 0.16, 0), red, Vector3.ZERO, 0.0, 0.95)
	for i in range(10):
		var ang := i / 10.0 * TAU
		var tp := _cap(self, 0.007, 0.2, Vector3(cos(ang) * 0.036, POLE_TOP - 0.28, sin(ang) * 0.036), red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(16))
