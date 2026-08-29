extends "res://assets/fx_base.gd"
## @id fx_golden_light
## @name 金光法术 / Golden Light Spell
## @category fx
## @tags fx,magic,gold,pillar,west,特效,法术,金光,光柱
## @desc 金色法术光柱拔地而起：光柱快速伸缩旋转、金尘上浮飘散、地面光环扩散、顶端闪光爆发。
## @usage var fx := preload("res://assets/fx_golden_light.gd").new(); fx.position = origin; add_child(fx)

@export var pillar_height := 5.0   ## 光柱高度（米）/ pillar height in meters
@export var pillar_radius := 0.55  ## 光柱半径 / pillar radius

var _pillar_root: Node3D              ## 光柱容器（底部枢轴）/ pillar pivot at base
var _pillar_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D

func _ready() -> void:
	## 中文：构建金光法术——外壳光柱 + 内芯亮柱 + 地面光斑 + 光尘 + 光环 + 闪光。
	## English: build the golden spell — outer pillar, bright core, ground
	##          halo, floating dust, rings and a flash burst.
	life = 1.4
	# 光柱容器（底部对地缩放）/ pillar container pivoted at the ground
	_pillar_root = Node3D.new()
	add_child(_pillar_root)
	# 外壳光柱 / outer translucent pillar
	var pillar := _cyl(_pillar_root, pillar_radius * 0.6, pillar_radius, pillar_height,
		Vector3(0, pillar_height * 0.5, 0), Color(1.0, 0.85, 0.4))
	_pillar_mat = _glow(Color(1.0, 0.82, 0.3), 3.2)
	_pillar_mat.albedo_color = Color(1.0, 0.86, 0.42, 0.55)
	pillar.material_override = _pillar_mat
	# 内芯亮柱 / bright inner core
	var core := _cyl(_pillar_root, pillar_radius * 0.22, pillar_radius * 0.34, pillar_height * 0.92,
		Vector3(0, pillar_height * 0.46, 0), Color(1.0, 0.97, 0.85))
	_core_mat = _glow(Color(1.0, 0.96, 0.8), 4.2)
	_core_mat.albedo_color = Color(1.0, 0.98, 0.9, 0.75)
	core.material_override = _core_mat
	# 地面金光斑 / golden ground patch
	var patch := _cyl(self, pillar_radius * 2.4, pillar_radius * 2.9, 0.12,
		Vector3(0, 0.06, 0), Color(1.0, 0.85, 0.4))
	_halo_mat = _glow(Color(1.0, 0.85, 0.35), 1.8)
	_halo_mat.albedo_color = Color(1.0, 0.88, 0.45, 0.4)
	patch.material_override = _halo_mat
	# 光尘上浮 / golden dust drifting up
	_smoke(self, Vector3(0, pillar_height * 0.5, 0), 14, Color(1.0, 0.85, 0.45),
		2.6, 1.1, 0.14)
	# 缓升火星 / slow rising sparks
	_sparks(self, Vector3(0, 0.4, 0), 16, Color(1.0, 0.9, 0.55), 3.2,
		Vector3(0, 2.4, 0), 0.9, 0.045)
	# 地面扩散光环 ×2 / expanding ground rings
	_ring(self, Vector3(0, 0.1, 0), pillar_radius * 6.0, Color(1.0, 0.88, 0.5), 0.55)
	_ring(self, Vector3(0, 0.12, 0), pillar_radius * 3.6, Color(1.0, 0.95, 0.7), 0.4)
	# 顶端闪光 / flash burst at the top
	_flash(self, Vector3(0, pillar_height + 0.2, 0), 0.55, Color(1.0, 0.95, 0.75), 0.3)

func _process(d: float) -> void:
	## 中文：光柱快速拔起、持续伸缩旋转、寿命末期整体淡出。
	## English: the pillar shoots up fast, pulsates and spins, then fades
	##          out near the end of its life.
	super._process(d)
	# 拔起进度（0.18 秒内快速立起）/ rise-in within 0.18 s
	var k := clampf(_t / 0.18, 0.0, 1.0)
	var pulse := 1.0 + 0.14 * sin(_t * 26.0)
	_pillar_root.scale = Vector3((0.45 + 0.55 * k) * pulse, k * (1.0 + 0.05 * sin(_t * 18.0)),
		(0.45 + 0.55 * k) * pulse)
	_pillar_root.rotation_degrees.y += 240.0 * d
	# 末期淡出 / fade near the end
	var fade := clampf((life - _t) / 0.35, 0.0, 1.0)
	_pillar_mat.albedo_color.a = 0.55 * fade
	_pillar_mat.emission_energy_multiplier = 3.2 * fade
	_core_mat.albedo_color.a = 0.75 * fade
	_core_mat.emission_energy_multiplier = 4.2 * fade
	_halo_mat.albedo_color.a = 0.4 * fade
	_halo_mat.emission_energy_multiplier = 1.8 * (0.7 + 0.3 * sin(_t * 9.0)) * fade
