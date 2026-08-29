extends "res://assets/fx_base.gd"
## @id   fx_fire_burst
## @name 烈焰 / Fire Burst
## @category fx
## @tags fx,fire,flame,burn,特效,火焰,烈焰,燃烧
## @desc 烈焰爆发：橙红火苗群（发光锥体 _process 逐帧跳动摇曳）+ 黑烟上升 + 火星飘散 + 底部辉光盘；@export intensity 控制烈度，new()+add_child 即播放。
## @usage var fx := preload("res://assets/fx_fire_burst.gd").new(); fx.intensity = 1.4; add_child(fx)

@export var intensity := 1.0   ## 烈度（缩放整体与粒子量）/ intensity scale

var _flames: Array[Dictionary] = []
var _f_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	life = 3.2
	scale = Vector3.ONE * (0.8 + intensity * 0.35)
	# 中文：火苗群——外圈橙红、内圈亮黄双列 / flame cluster — orange outer & yellow inner cones
	_flame_ring(7, 0.34, 0.55, Color(1.0, 0.42, 0.1), 0.3)
	_flame_ring(4, 0.16, 0.34, Color(1.0, 0.8, 0.3), 0.42)
	# 中文：黑烟上升 / rising black smoke
	_smoke(self, Vector3(0, 0.8, 0), int(14 * intensity), Color(0.13, 0.12, 0.12),
		2.3 * intensity, 2.4, 0.5)
	# 中文：火星飘散——微弱上浮重力 / floating embers with slight updraft
	_sparks(self, Vector3(0, 0.5, 0), int(16 * intensity), Color(1.0, 0.62, 0.18),
		2.6, Vector3(0, 1.8, 0), 1.6, 0.035)
	# 中文：底部辉光盘 / basal glow disc
	var disc := _cyl(self, 0.6, 0.75, 0.06, Vector3(0, 0.03, 0), Color(1.0, 0.45, 0.12))
	disc.material_override = _glow(Color(1.0, 0.45, 0.12), 1.6)

func _flame_ring(cnt: int, rad: float, hgt: float, col: Color, rad_jit: float) -> void:
	# 中文：一圈跳动的发光锥火苗 / one ring of flickering glow cones
	for i in range(cnt):
		var a := i * TAU / cnt + randf() * 0.4
		var rr := rad + randf_range(-rad_jit, rad_jit) * 0.3
		var h := hgt * randf_range(0.75, 1.3)
		var cone := _cyl(self, 0.004, 0.09 + rr * 0.16, h,
			Vector3(cos(a) * rr, h * 0.5, sin(a) * rr), col)
		var mat := _glow(col, 2.8)
		cone.material_override = mat
		_f_mats.append(mat)
		_flames.append({"mi": cone, "ph": randf() * TAU, "h": h})

func _process(d: float) -> void:
	super._process(d)
	# 中文：火苗跳动摇曳（缩放+摆角）/ flames flicker & sway (scale + tilt)
	for f in _flames:
		var mi: MeshInstance3D = f["mi"]
		var ph: float = f["ph"]
		mi.scale = Vector3(1.0 + sin(_t * 9.0 + ph) * 0.18,
			1.0 + sin(_t * 13.0 + ph * 2.0) * 0.3,
			1.0 + cos(_t * 8.0 + ph) * 0.18)
		mi.rotation_degrees.z = sin(_t * 6.5 + ph * 3.0) * 8.0
		mi.rotation_degrees.x = cos(_t * 5.5 + ph * 2.0) * 6.0
	# 中文：临近寿命尾声整体淡出 / fade all flames near end of life
	# clamp 返回 Variant，显式标注 float / clamp() returns Variant; annotate float
	var k: float = clamp((_t - (life - 0.8)) / 0.8, 0.0, 1.0)
	if k > 0.0:
		for m in _f_mats:
			m.albedo_color.a = 1.0 - k
