extends "res://assets/wp_base.gd"
## @id   wp_purple_gourd
## @name 紫金红葫芦 / Purple-Gold Red Gourd
## @category weapon
## @tags 西游,法宝,紫金红葫芦,葫芦,收妖,红绦,流苏
## @desc 紫金红葫芦：红紫渐变双球葫芦（束腰）+金盖+红绦系带+流苏，提在手中，原点在系带处。/ Purple-Gold Red Gourd: red-to-purple gradient twin bulbs with a pinched waist, gold cap, red ribbon tie and tassel; carried in hand, origin at the ribbon tie.
## @usage preload("res://assets/wp_purple_gourd.gd").new()

const PURPLE_RED := Color(0.52, 0.15, 0.30)  ## 上球紫红 / upper bulb purple-red
const WAIST_COL := Color(0.59, 0.12, 0.22)   ## 束腰过渡 / waist blend
const RED_DEEP := Color(0.66, 0.10, 0.14)    ## 下球深红 / lower bulb deep red
const NECK_COL := Color(0.56, 0.14, 0.27)    ## 葫芦颈 / gourd neck
const GOLD := Color(0.85, 0.65, 0.22)        ## 金盖金箍 / gold cap and bands
const RIBBON := Color(0.72, 0.08, 0.10)      ## 红绦 / red ribbon

func _ready() -> void:
	## 中文：构建紫金红葫芦——原点在颈间系带处（手持点），上方挂环与金盖，
	##      红绦系带与垂绦，红紫渐变双球束腰葫芦悬于其下，底部金托流苏。
	## English: origin at the ribbon knot on the neck (hand-hold); hanging loop
	##          and gold cap above, red ribbon with tails, the gradient
	##          twin-bulb gourd dangling below, gold mount and tassel at tip.
	# ===== 上部：系带挂环与金盖 / top: hanging loop and gold cap
	_torus(self, 0.016, 0.006, Vector3(0, 0.095, 0), RIBBON, Vector3(90, 0, 0), 0.0, 0.85)
	_cyl(self, 0.005, 0.005, 0.030, Vector3(0, 0.075, 0), RIBBON, Vector3.ZERO, 0.0, 0.85, 6)
	_lathe(self, [
		[0.028, 0.020], [0.032, 0.036], [0.029, 0.056], [0.015, 0.068], [0.006, 0.072],
	], GOLD, Vector3.ZERO, Vector3.ZERO, 12, 0.9, 0.28)
	_sph(self, 0.010, Vector3(0, 0.079, 0), GOLD, Vector3.ONE, 0.9, 0.28)
	# ===== 颈与红绦系带（原点）/ neck and red ribbon tie at origin
	_lathe(self, [
		[0.021, -0.050], [0.028, -0.025], [0.030, 0.0], [0.028, 0.020],
	], NECK_COL, Vector3.ZERO, Vector3.ZERO, 12, 0.15, 0.35)
	_torus(self, 0.030, 0.006, Vector3(0, 0.002, 0), RIBBON, Vector3.ZERO, 0.0, 0.85)
	_torus(self, 0.029, 0.005, Vector3(0, -0.016, 0), RIBBON, Vector3.ZERO, 0.0, 0.85)
	# 绦结 / ribbon knot
	_sph(self, 0.015, Vector3(0, 0.002, 0.030), RIBBON, Vector3(1.0, 0.85, 0.8), 0.0, 0.85)
	# 垂绦 ×2（贴着上球垂落）/ two tails resting along the upper bulb
	_cap(self, 0.0055, 0.16, Vector3(0.024, -0.065, 0.031), RIBBON, Vector3(0, 0, -36), 0.0, 0.9)
	_cap(self, 0.0055, 0.16, Vector3(-0.024, -0.065, 0.031), RIBBON, Vector3(0, 0, 36), 0.0, 0.9)
	# ===== 葫芦身（双球 _sph 叠+束腰，红紫渐变）/ gourd body, gradient bulbs + waist
	_sph(self, 0.078, Vector3(0, -0.13, 0), PURPLE_RED, Vector3.ONE, 0.15, 0.32)
	_lathe(self, [
		[0.055, -0.242], [0.041, -0.223], [0.035, -0.216],
		[0.041, -0.209], [0.055, -0.188],
	], WAIST_COL, Vector3.ZERO, Vector3.ZERO, 14, 0.15, 0.35)
	_sph(self, 0.100, Vector3(0, -0.33, 0), RED_DEEP, Vector3.ONE, 0.15, 0.32)
	# 束腰金箍与紫气光环 / gold waist band with a purple aura
	_torus(self, 0.037, 0.006, Vector3(0, -0.216, 0), GOLD, Vector3.ZERO, 0.9, 0.28)
	var aura := _torus(self, 0.041, 0.005, Vector3(0, -0.216, 0), PURPLE_RED, Vector3.ZERO, 0.0, 0.5)
	aura.material_override = _glow(Color(0.78, 0.35, 0.90))
	aura.transparency = 0.55
	# ===== 底部金托与流苏 / gold mount and tassel at the bottom tip
	_cyl(self, 0.010, 0.020, 0.028, Vector3(0, -0.434, 0), GOLD, Vector3.ZERO, 0.9, 0.28, 10)
	_torus(self, 0.013, 0.006, Vector3(0, -0.447, 0), GOLD, Vector3.ZERO, 0.9, 0.28)
	for k: int in range(7):
		var ang := k / 7.0 * TAU
		var tp := _cap(self, 0.0045, 0.10, Vector3(cos(ang) * 0.010, -0.495, sin(ang) * 0.010),
			RIBBON, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(14))
