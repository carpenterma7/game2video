extends "res://assets/fx_base.gd"
## @id fx_fire_spell
## @name 三昧真火 / True Samadhi Fire
## @category fx
## @tags fx,fire,magic,ring,smoke,west,特效,真火,火圈,法术
## @desc 三昧真火法阵：一圈跳动的橙红锥形火苗围成火墙，中心烈焰、浓烟翻腾、火星四溅，末期渐熄。
## @usage var fx := preload("res://assets/fx_fire_spell.gd").new(); fx.radius = 3.0; fx.position = pos; add_child(fx)

@export var radius := 2.6       ## 火圈半径（米），须在 add_child 前设置 / fire-ring radius in meters (set before add_child)
@export var flame_count := 12   ## 火苗数量 / flame count

var _flames: Array[Node3D] = []          ## 火苗容器（底部枢轴）/ flame pivots at base
var _flame_ph: Array[float] = []         ## 火苗相位 / per-flame phase
var _flame_mat: StandardMaterial3D       ## 共享火苗材质 / shared flame material
var _center_mat: StandardMaterial3D      ## 中心烈焰材质 / center blaze material
var _scorch_mat: StandardMaterial3D      ## 灼烧印记材质 / scorch patch material
var _center: Node3D

func _ready() -> void:
	## 中文：构建真火法阵——环形火墙、中心烈焰、灼印、浓烟与火星。
	## English: build the fire array — ring wall of flames, central blaze,
	##          scorch mark, heavy smoke and flying sparks.
	life = 3.2
	_flame_mat = _glow(Color(1.0, 0.42, 0.1), 2.8)
	_flame_mat.albedo_color = Color(1.0, 0.45, 0.12, 0.88)
	# 环形火墙 / ring of flame cones
	for i: int in range(flame_count):
		var a := (i / float(flame_count)) * TAU
		var fh := 1.5 + 0.55 * absf(sin(i * 2.1))
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a) * radius, 0.0, sin(a) * radius)
		add_child(pivot)
		var cone := _cyl(pivot, 0.03, 0.3, fh, Vector3(0, fh * 0.5, 0), Color(1.0, 0.45, 0.12))
		cone.material_override = _flame_mat
		_flames.append(pivot)
		_flame_ph.append(i * 1.13)
		# 焰心白亮点 / bright ember core
		var ember := _sph(pivot, 0.09, Vector3(0, 0.35, 0), Color(1.0, 0.85, 0.6))
		var em := _glow(Color(1.0, 0.8, 0.45), 3.4)
		em.albedo_color = Color(1.0, 0.88, 0.6, 0.9)
		ember.material_override = em
	# 中心烈焰 / central blaze column
	_center = Node3D.new()
	add_child(_center)
	var core_cone := _cyl(_center, 0.05, 0.55, 2.6, Vector3(0, 1.3, 0), Color(1.0, 0.5, 0.15))
	_center_mat = _glow(Color(1.0, 0.5, 0.12), 3.0)
	_center_mat.albedo_color = Color(1.0, 0.55, 0.18, 0.85)
	core_cone.material_override = _center_mat
	var core_tip := _sph(_center, 0.2, Vector3(0, 2.7, 0), Color(1.0, 0.9, 0.7))
	var ctm := _glow(Color(1.0, 0.9, 0.7), 3.8)
	core_tip.material_override = ctm
	# 灼烧印记 / glowing scorch patch
	var scorch := _cyl(self, radius * 0.92, radius * 0.98, 0.1, Vector3(0, 0.05, 0), Color(0.2, 0.05, 0.02))
	_scorch_mat = _glow(Color(0.9, 0.25, 0.05), 0.9)
	_scorch_mat.albedo_color = Color(0.5, 0.12, 0.04, 0.6)
	scorch.material_override = _scorch_mat
	# 浓烟翻腾 / heavy smoke rolling up
	_smoke(self, Vector3(0, 2.4, 0), 26, Color(0.16, 0.14, 0.13, 0.5), 2.4, 2.6, 0.9)
	_smoke(self, Vector3(0, 1.2, 0), 14, Color(0.25, 0.2, 0.18, 0.4), 1.6, 1.8, 0.55)
	# 火星四溅 + 缓升余烬 / sparks flying + slow embers rising
	_sparks(self, Vector3(0, 0.9, 0), 42, Color(1.0, 0.55, 0.15), 7.5,
		Vector3(0, -7.5, 0), 1.1, 0.055)
	_sparks(self, Vector3(0, 1.6, 0), 18, Color(1.0, 0.7, 0.3), 2.8,
		Vector3(0, 1.4, 0), 1.6, 0.04)

func _process(d: float) -> void:
	## 中文：火苗高低跳动、火光明灭、中心烈焰摇曳、末期渐熄。
	## English: flames flicker in height, glow flickers, the center blaze
	##          sways, and everything dies down near the end.
	super._process(d)
	for i: int in range(_flames.size()):
		var pivot := _flames[i]
		var ph := _flame_ph[i]
		var fl := 1.0 + 0.22 * sin(_t * 13.0 + ph) + 0.12 * sin(_t * 29.0 + ph * 2.0)
		pivot.scale = Vector3(1.0 + 0.07 * sin(_t * 9.0 + ph), fl, 1.0 + 0.07 * cos(_t * 8.0 + ph))
		pivot.rotation_degrees.y += 26.0 * d
	# 中心烈焰摇曳 / central blaze sways
	_center.scale = Vector3(1.0 + 0.08 * sin(_t * 11.0), 1.0 + 0.16 * sin(_t * 9.5), 1.0 + 0.08 * cos(_t * 10.0))
	_center.rotation_degrees.y += 40.0 * d
	# 火光整体明灭 + 末期熄灭 / flicker and die down at the end
	var fade := clampf((life - _t) / 0.55, 0.0, 1.0)
	_flame_mat.emission_energy_multiplier = 2.8 * (0.72 + 0.28 * sin(_t * 17.0)) * fade
	_flame_mat.albedo_color.a = 0.88 * fade
	_center_mat.emission_energy_multiplier = 3.0 * (0.8 + 0.2 * sin(_t * 15.0)) * fade
	_center_mat.albedo_color.a = 0.85 * fade
	_scorch_mat.emission_energy_multiplier = 0.9 * (0.6 + 0.4 * sin(_t * 2.3)) * fade
	_scorch_mat.albedo_color.a = 0.6 * fade
