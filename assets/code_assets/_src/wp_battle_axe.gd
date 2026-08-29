extends "res://assets/wp_base.gd"
## @id   wp_battle_axe
## @name 开山大斧 / Mountain-Splitting Battle Axe
## @category weapon
## @tags 三国,长柄,斧,重兵器,红缨,月牙刃,battle axe
## @desc 开山大斧：硬木长杆上约120°月牙宽斧刃、外缘衬亮锋带、斧背反装锤面，铜箍红缨俱全。/ Mountain-splitting battle axe: hardwood shaft with a wide ~120-degree crescent blade and bright edge lining, a hammer poll on the spine, brass collars and red tassels.
## @usage preload("res://assets/wp_battle_axe.gd").new()

const POLE_TOP := 1.30   ## 杆顶刃座 / shaft top at head socket
const POLE_BOT := -1.02  ## 杆底镦座 / shaft bottom
const HUB_Y := 1.52      ## 斧刃圆心高 / axe blade center height

func _ready() -> void:
	var wood := Color(0.45, 0.20, 0.11)    ## 漆木杆 / lacquered wood
	var brass := Color(0.74, 0.55, 0.20)   ## 铜件 / brass
	var steel := Color(0.76, 0.78, 0.82)   ## 斧钢 / axe steel
	# ===== 长杆（旋转体微锥）/ long shaft with slight taper
	_lathe(self, [
		[0.0, 0.0], [0.02, 0.0], [0.024, 0.6], [0.026, 1.9], [0.02, 2.32], [0.0, 2.32],
	], wood, Vector3(0, POLE_BOT, 0), Vector3.ZERO, 10, 0.05, 0.7)
	# 上段杆穿出斧头 / upper stub through the head
	_cyl(self, 0.016, 0.02, 0.5, Vector3(0, HUB_Y + 0.1, 0), wood, Vector3.ZERO, 0.05, 0.7, 10)
	# ===== 握把缠绳 / wrapped grip at origin
	_grip(self, 0.031, 0.4, Vector3.ZERO)
	# 杆中铜箍 ×2 / mid-shaft brass collars
	_torus(self, 0.026, 0.008, Vector3(0, 0.66, 0), brass, Vector3.ZERO, 0.85, 0.35)
	_torus(self, 0.026, 0.008, Vector3(0, -0.66, 0), brass, Vector3.ZERO, 0.85, 0.35)
	# ===== 刃座铜套 / brass head socket
	_cyl(self, 0.032, 0.04, 0.26, Vector3(0, HUB_Y - 0.16, 0), brass, Vector3.ZERO, 0.85, 0.35, 10)
	_torus(self, 0.038, 0.012, Vector3(0, HUB_Y - 0.02, 0), brass, Vector3.ZERO, 0.85, 0.35)
	_torus(self, 0.038, 0.012, Vector3(0, HUB_Y - 0.3, 0), brass, Vector3.ZERO, 0.85, 0.35)
	# 上下撑臂接月牙内缘 / struts from socket to blade inner edge
	_box(self, Vector3(0.2, 0.05, 0.035), Vector3(0.15, HUB_Y + 0.2, 0), brass, Vector3(0, 0, -8), 0.85, 0.35)
	_box(self, Vector3(0.2, 0.05, 0.035), Vector3(0.15, HUB_Y - 0.2, 0), brass, Vector3(0, 0, 8), 0.85, 0.35)
	# ===== 月牙斧刃（约120°宽弧，立面朝前）/ wide ~120-degree crescent blade
	_arc_band(self, 0.40, 0.055, 0.24, 120.0, steel, Vector3(0, HUB_Y, 0), Vector3(90, 0, 0), 16)
	# 外缘开锋亮带 / sharpened outer edge lining
	_arc_band(self, 0.545, 0.045, 0.02, 122.0, Color(0.88, 0.90, 0.93), Vector3(0, HUB_Y, 0), Vector3(90, 0, 0), 16)
	# ===== 斧背锤面（反手端）/ hammer poll on the back
	_cyl(self, 0.085, 0.095, 0.18, Vector3(-0.17, HUB_Y, 0), brass, Vector3(0, 0, 90), 0.85, 0.35, 10)
	_sph(self, 0.09, Vector3(-0.28, HUB_Y, 0), brass, Vector3(0.6, 0.9, 0.9), 0.85, 0.35)
	# ===== 杆顶尖锋与箍 / top finial spike and collar
	_taper_blade(self, 0.3, 0.04, 0.004, 0.018, steel, Vector3(0, HUB_Y + 0.5, 0))
	_cyl(self, 0.018, 0.022, 0.05, Vector3(0, HUB_Y + 0.36, 0), brass, Vector3.ZERO, 0.85, 0.35, 8)
	# ===== 杆末铁镦 / iron butt ferrule
	_lathe(self, [
		[0.0, -0.15], [0.018, -0.14], [0.028, -0.06], [0.022, -0.01], [0.0, -0.01],
	], brass, Vector3(0, POLE_BOT + 0.16, 0), Vector3.ZERO, 10, 0.85, 0.35)
	# ===== 红缨（刃座下一圈垂缨）/ red tassel ring below socket
	var red := Color(0.78, 0.1, 0.08)
	_torus(self, 0.032, 0.012, Vector3(0, POLE_TOP - 0.32, 0), red, Vector3.ZERO, 0.0, 0.95)
	for i in range(10):
		var ang := i / 10.0 * TAU
		var tp := _cap(self, 0.007, 0.2, Vector3(cos(ang) * 0.036, POLE_TOP - 0.44, sin(ang) * 0.036), red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(16))
