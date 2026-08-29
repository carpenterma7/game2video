extends "res://assets/fx_base.gd"
## @id   fx_arrow_shot
## @name 箭矢飞行 / Arrow Shot
## @category fx
## @tags fx,battle,arrow,projectile,特效,打斗,箭矢,弹道
## @desc 实体箭矢（细杆+铁镞+三片尾羽+缠绳）沿直线飞行，途中拖出微光尾迹，命中终点迸溅小火花并渐隐。用法：new() 后先 shoot(from,to) 再 add_child，或 add_child 后调用 shoot 均可。
## @usage var fx := preload("res://assets/fx_arrow_shot.gd").new(); fx.shoot(from_a, to_b, 42.0); add_child(fx)

@export var shaft_col := Color(0.52, 0.36, 0.18)  ## 箭杆色 / shaft color

var _bolt := Node3D.new()
var _dir := Vector3.BACK
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _speed := 40.0
var _flying := false
var _trail_acc := 0.0
var _mats: Array[StandardMaterial3D] = []
var _pending := {}

func _ready() -> void:
	life = 8.0
	_build_bolt()
	# 中文：若 add_child 前已调用 shoot，此处补发射 / launch if shoot() was called pre-add
	if not _pending.is_empty():
		var pf: Vector3 = _pending["from"]
		var pt: Vector3 = _pending["to"]
		var ps: float = _pending["speed"]
		_pending = {}
		_launch(pf, pt, ps)

func shoot(from: Vector3, to: Vector3, s := 40.0) -> void:
	## 中文：设定弹道并发射（add_child 前后调用皆可）
	## English: set trajectory & fire (works before or after add_child)
	if is_node_ready():
		_launch(from, to, s)
	else:
		_pending = {"from": from, "to": to, "speed": s}

func _launch(from: Vector3, to: Vector3, s: float) -> void:
	_from = from
	_to = to
	_dir = (to - from).normalized()
	_speed = s
	life = from.distance_to(to) / max(s, 0.1) + 0.9
	position = from
	_bolt.basis = Basis.looking_at(_dir, Vector3.UP)
	_flying = true

func _process(d: float) -> void:
	super._process(d)
	if not _flying:
		return
	var step := _speed * d
	# 中文：到达终点即命中 / hit when reaching the target
	if position.distance_to(_to) <= step:
		_hit()
		return
	position += _dir * step
	# 中文：动态尾迹微光点 / dynamic glowing trail dots
	_trail_acc += d
	if _trail_acc >= 0.028:
		_trail_acc = 0.0
		_trail_dot(position - _dir * 0.3)

func _hit() -> void:
	# 中文：命中——停在终点、迸溅小火花、轨迹补光点串、箭体渐隐
	# English: impact — stop at target, small spark burst, path glow dots, fade bolt
	_flying = false
	position = _to
	_sparks(self, Vector3.ZERO, 10, Color(1.0, 0.95, 0.8), 3.6, Vector3(0, -7, 0), 0.3, 0.03)
	_flash(self, Vector3.ZERO, 0.16, Color(1.0, 0.96, 0.82), 0.14)
	_trail_puffs(self, _from.lerp(_to, 0.7), _to, 5, Color(1.0, 0.94, 0.78), 0.045)
	for m in _mats:
		var tw := create_tween()
		var _discard := tw.tween_property(m, "albedo_color:a", 0.0, 0.55).set_delay(0.1)

func _trail_dot(pos: Vector3) -> void:
	# 中文：一枚缩小淡出的微光点 / one glow dot shrinking & fading out
	var mi := _sph(self, 0.035, pos, Color(1.0, 0.95, 0.85))
	mi.material_override = _glow(Color(1.0, 0.95, 0.85), 2.4)
	var mat: StandardMaterial3D = mi.material_override
	var tw := create_tween()
	tw.set_parallel(true)
	var _d1 := tw.tween_property(mi, "scale", Vector3.ONE * 0.15, 0.3)
	var _d2 := tw.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	var _d3 := tw.chain().tween_callback(mi.queue_free)

func _build_bolt() -> void:
	# 中文：箭体——细杆+铁镞+镞根缠绳+三片尾羽，-Z 为镞方向
	# English: bolt — slim shaft, iron head, whipping ring, three fletches; nose toward -Z
	_bolt.name = "Bolt"
	_am(_cyl(_bolt, 0.013, 0.013, 0.78, Vector3.ZERO, shaft_col, Vector3(-90, 0, 0)))
	_am(_cyl(_bolt, 0.002, 0.032, 0.1, Vector3(0, 0, -0.42), Color(0.62, 0.64, 0.68), Vector3(-90, 0, 0), 0.85, 0.3))
	_am(_torus(_bolt, 0.017, 0.006, Vector3(0, 0, -0.36), Color(0.3, 0.2, 0.1), Vector3(90, 0, 0)))
	for i in range(3):
		var a := i * TAU / 3.0
		var dir := Vector3(cos(a), sin(a), 0)
		var fle := Color(0.75, 0.2, 0.16) if i == 0 else Color(0.85, 0.8, 0.7)
		var f := _box(_bolt, Vector3(0.05, 0.005, 0.1), dir * 0.048 + Vector3(0, 0, 0.33), fle,
			Vector3(0, 0, rad_to_deg(-a)))
		_am(f)
	add_child(_bolt)

func _am(mi: MeshInstance3D) -> MeshInstance3D:
	# 中文：材质改为可透明并登记，供命中渐隐 / make material alpha-capable & register for fading
	var mat: StandardMaterial3D = mi.material_override
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats.append(mat)
	return mi
