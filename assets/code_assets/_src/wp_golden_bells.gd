extends "res://assets/wp_base.gd"
## @id   wp_golden_bells
## @name 紫金铃 / Purple-Gold Bells
## @category weapon
## @tags 西游,观音,金毛犼,法宝,紫金铃,三铃,摇铃
## @desc 紫金铃：金柄缠绳，下悬圆环串三枚紫金铃铛（_lathe 收口铃体+铃舌小球+顶环），_process 轻摆微响；ring=true 剧烈摇铃。/ Purple-Gold Bells: three lathed bells (tucked mouth, clapper ball, crown loop) strung on a ring beneath a gold handle, swaying gently in _process; ring=true shakes them hard.
## @usage preload("res://assets/wp_golden_bells.gd").new()

@export var ring := false  ## 摇铃动画开关 / ringing animation toggle

const GOLD := Color(0.80, 0.62, 0.28)       ## 紫金主体 / purple-gold body
const GOLD_HI := Color(0.88, 0.72, 0.40)    ## 亮金缘口 / bright gold rims
const PURPLE := Color(0.52, 0.34, 0.52)     ## 腰间紫带 / purple band
const STEM_DARK := Color(0.35, 0.24, 0.12)  ## 铃舌杆 / clapper stem

var _pivots: Array[Node3D] = []  ## 摇摆枢轴 / swing pivots
var _phases: Array[float] = []   ## 相位差 / phase offsets
var _t := 0.0

func _ready() -> void:
	## 中文：构建紫金铃——原点在金柄握把中点，柄下连杆接水平挂环，
	##      环上三点各垂一根链与一枚收口铃铛，_process 轻摆出微响感。
	## English: origin at the gold handle's grip midpoint; a connector rod and
	##          a horizontal holder ring beneath, three chains hang from the
	##          ring, each with a tucked-mouth bell swaying in _process.
	# ===== 金柄（缠绳握把在原点）/ gold handle, wrapped grip at origin
	_cyl(self, 0.018, 0.018, 0.33, Vector3(0, 0.02, 0), GOLD, Vector3.ZERO, 0.9, 0.3, 10)
	_grip(self, 0.021, 0.22, Vector3(0, 0.01, 0))
	_torus(self, 0.019, 0.008, Vector3(0, 0.165, 0), GOLD_HI, Vector3.ZERO, 0.9, 0.3)
	_torus(self, 0.019, 0.008, Vector3(0, -0.135, 0), GOLD_HI, Vector3.ZERO, 0.9, 0.3)
	# 柄顶珠与紫宝尖 / finial ball and purple gem tip
	_sph(self, 0.023, Vector3(0, 0.205, 0), GOLD_HI, Vector3.ONE, 0.9, 0.25)
	var gem := _sph(self, 0.008, Vector3(0, 0.232, 0), PURPLE, Vector3.ONE, 0.4, 0.3)
	gem.material_override = _glow(Color(0.72, 0.45, 0.95))
	# ===== 连杆与挂环 / connector rod and holder ring
	_cyl(self, 0.008, 0.008, 0.12, Vector3(0, -0.20, 0), GOLD, Vector3.ZERO, 0.9, 0.3, 8)
	_torus(self, 0.085, 0.007, Vector3(0, -0.255, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
	# ===== 三枚铃铛（环上三向）/ three bells around the ring
	var angs: Array[float] = [90.0, 210.0, 330.0]
	for k: int in range(3):
		var a := deg_to_rad(angs[k])
		var pv := Node3D.new()
		pv.position = Vector3(cos(a) * 0.085, -0.255, sin(a) * 0.085)
		add_child(pv)
		_pivots.append(pv)
		_phases.append(k * 1.9)
		# 链条 / chain
		_cyl(pv, 0.004, 0.004, 0.088, Vector3(0, -0.048, 0), GOLD_HI, Vector3.ZERO, 0.9, 0.3, 6)
		# 铃铛（冠部接链尾）/ bell with its crown at the chain end
		_build_bell(pv, Vector3(0, -0.096, 0))

func _build_bell(p: Node, at: Vector3) -> void:
	## 中文：单枚紫金铃——收口铃体（旋转体）、口沿唇环、腰部紫带、
	##      冠钮顶环与探出口沿的铃舌小球。
	## English: one purple-gold bell — a lathe body with tucked mouth, rim lip,
	##          purple waist band, crown knob with hanging loop, and a clapper
	##          ball poking below the mouth.
	# 铃体（剖面自口沿向上收，收口窄沿）/ tucked-mouth body, profile bottom to top
	_lathe(p, [
		[0.036, -0.100], [0.044, -0.093], [0.055, -0.079], [0.058, -0.058],
		[0.051, -0.031], [0.037, -0.013], [0.014, -0.004], [0.006, 0.0],
	], GOLD, at, Vector3.ZERO, 14, 0.85, 0.32)
	# 口沿唇环 / mouth rim lip
	_torus(p, 0.039, 0.008, at + Vector3(0, -0.098, 0), GOLD_HI, Vector3.ZERO, 0.9, 0.28)
	# 腰部紫带 / purple waist band
	_torus(p, 0.052, 0.005, at + Vector3(0, -0.028, 0), PURPLE, Vector3.ZERO, 0.5, 0.4)
	# 冠钮与顶环 / crown knob and hanging loop
	_sph(p, 0.007, at + Vector3(0, 0.0, 0), GOLD_HI, Vector3.ONE, 0.9, 0.25)
	_torus(p, 0.006, 0.003, at + Vector3(0, 0.009, 0), GOLD_HI, Vector3(90, 0, 0), 0.9, 0.28)
	# 铃舌（探出口沿）/ clapper poking below the mouth
	_cyl(p, 0.0028, 0.0028, 0.042, at + Vector3(0, -0.095, 0), STEM_DARK, Vector3.ZERO, 0.3, 0.6, 6)
	_sph(p, 0.012, at + Vector3(0, -0.120, 0), GOLD_HI, Vector3.ONE, 0.9, 0.3)

func _process(d: float) -> void:
	## 中文：铃铛轻摆出微响感（ring 开启时剧烈摇响）/ bells sway gently; shake hard when ring is on
	## English: bells sway gently for a faint chime; ring=true shakes them hard.
	_t += d
	var amp: float = 10.0 if ring else 2.5
	var spd: float = 8.0 if ring else 3.0
	for i: int in range(_pivots.size()):
		var pv: Node3D = _pivots[i]
		pv.rotation_degrees.x = sin(_t * spd + _phases[i]) * amp
		pv.rotation_degrees.z = cos(_t * spd * 0.83 + _phases[i] * 1.3) * amp * 0.7