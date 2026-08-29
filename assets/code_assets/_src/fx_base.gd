extends Node3D
## @id fx_base
## @name 特效基类（粒子/闪光/冲击波/拖尾）/ FX Base (particles/flash/shockwave/trail)
## @category fx
## @tags base,framework,特效,基类,粒子,打斗
## @desc 所有特效素材的基类：一次性粒子爆发（火花/烟尘/血溅风格化迸射）、膨胀闪光、冲击波光环、发光拖尾等工具。特效节点到达寿命(life)后自动销毁，子类在 _ready() 中组合工具并触发。
## @usage 不要直接使用；由具体特效继承：extends "res://assets/fx_base.gd"。例：var fx = preload("res://assets/fx_clash_spark.gd").new(); fx.position = hit_point; add_child(fx)

@export var life := 2.0   ## 特效总寿命（秒），到时自动销毁 / total FX lifetime (s), auto-free
var _t := 0.0

func _process(d: float) -> void:
	# 中文：寿命计时，到期自动销毁 / lifetime countdown, auto-free at end
	_t += d
	if _t >= life:
		queue_free()

## ==================== 粒子工具 / particle tools ====================

func _sparks(p: Node, pos: Vector3, count: int, col: Color, speed := 6.0,
		grav := Vector3(0, -9, 0), life_p := 0.7, size := 0.05) -> CPUParticles3D:
	## 中文：一次性火花迸射（兵器碰撞/火星）——各向同性爆发 + 重力下坠 + 尺寸衰减
	## English: one-shot spark burst (weapon clash / embers) — omnidirectional
	##          explosion + gravity fall + size decay
	var cp := CPUParticles3D.new()
	cp.amount = count
	cp.one_shot = true
	cp.lifetime = life_p
	cp.explosiveness = 0.98
	cp.direction = Vector3.UP
	cp.spread = 180.0
	cp.initial_velocity_min = speed * 0.4
	cp.initial_velocity_max = speed
	cp.gravity = grav
	cp.scale_amount_min = size * 0.4
	cp.scale_amount_max = size
	cp.color = col
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	var mat := _glow(col, 3.0)
	mesh.material = mat
	cp.mesh = mesh
	cp.position = pos
	p.add_child(cp)
	cp.emitting = true
	return cp

func _smoke(p: Node, pos: Vector3, count: int, col: Color, rise := 1.2,
		life_p := 1.6, size := 0.5) -> CPUParticles3D:
	## 中文：烟尘翻滚（战尘/硝烟/妖雾）——缓慢上升 + 体积膨胀 + 半透明
	## English: rolling smoke (battle dust / gunpowder / demon mist) — slow rise,
	##          growing scale, semi-transparent
	var cp := CPUParticles3D.new()
	cp.amount = count
	cp.one_shot = true
	cp.lifetime = life_p
	cp.explosiveness = 0.85
	cp.direction = Vector3.UP
	cp.spread = 35.0
	cp.initial_velocity_min = rise * 0.4
	cp.initial_velocity_max = rise
	cp.gravity = Vector3(0, 0.3, 0)
	cp.scale_amount_min = size * 0.6
	cp.scale_amount_max = size * 1.8
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	var mat := _glow(col, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	cp.mesh = mesh
	cp.color = col
	cp.position = pos
	p.add_child(cp)
	cp.emitting = true
	return cp

func _trail_puffs(p: Node, from: Vector3, to: Vector3, count: int, col: Color,
		size := 0.12) -> void:
	## 中文：沿路径撒一串发光拖尾点（箭矢/金箍棒飞行轨迹）——用小球静态阵列近似
	## English: lay a string of glow dots along a path (arrow / staff flight
	##          trails) — approximated by a static sphere array
	for i in range(count):
		var k := (i + 1.0) / (count + 1.0)
		var mi := _sph(p, size * (1.0 - k * 0.55), from.lerp(to, k), col)
		mi.material_override = _glow(col, 2.6)
		mi.scale = Vector3.ONE * (1.0 - k * 0.4)

## ==================== 光效工具 / light effect tools ====================

func _flash(p: Node, pos: Vector3, r: float, col: Color, dur := 0.35) -> MeshInstance3D:
	## 中文：膨胀闪光球（碰撞瞬间/爆炸核心）——快速胀大后淡出
	## English: expanding flash sphere (impact instant / blast core) — rapid
	##          grow then fade out
	var mi := _sph(p, r * 0.3, pos, col)
	mi.material_override = _glow(col, 3.5)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (r / (r * 0.3)), dur * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var mat: StandardMaterial3D = mi.material_override
	var _discard := tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_delay(dur * 0.15)
	return mi

func _ring(p: Node, pos: Vector3, max_r: float, col: Color, dur := 0.5,
		axis := Vector3(0, 1, 0), thick := 0.12) -> MeshInstance3D:
	## 中文：扩散冲击波光环（大将单挑气浪/法术爆发）——沿地面向四周扩散并淡出
	## English: expanding shockwave ring (duel shockwave / spell burst) —
	##          sweeps outward along the ground and fades
	var mi := _torus(p, 0.2, thick, pos, col)
	mi.material_override = _glow(col, 2.8)
	if axis == Vector3(0, 0, 1):
		mi.rotation_degrees = Vector3(90, 0, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (max_r / 0.2), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var mat: StandardMaterial3D = mi.material_override
	var _discard := tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_delay(dur * 0.2)
	return mi

func _fade_out(mi: MeshInstance3D, dur := 0.3, delay := 0.0) -> void:
	## 中文：让发光网格淡出（配合 _glow 半透明材质）/ fade a glow mesh out
	var mat := mi.material_override
	if mat is StandardMaterial3D:
		var tw := create_tween()
		var _discard := tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_delay(delay)

## ==================== 基础网格工具 / basic mesh tools ====================

func _mat(col: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.1
	return m

func _glow(col: Color, energy := 2.2) -> StandardMaterial3D:
	## 中文：发光材质 / emissive material
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _part(p: Node, mesh: Mesh, pos: Vector3, col: Color, rot := Vector3.ZERO,
		scl := Vector3.ONE, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.material_override = _mat(col, metal, rough)
	p.add_child(mi)
	return mi

func _box(p: Node, sz: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _sph(p: Node, r: float, pos: Vector3, col: Color, scl := Vector3.ONE, metal := 0.0, rough := 0.55) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return _part(p, m, pos, col, Vector3.ZERO, scl, metal, rough)

func _cyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, seg := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _torus(p: Node, r: float, thick: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.5) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r
	m.outer_radius = r + thick
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)
