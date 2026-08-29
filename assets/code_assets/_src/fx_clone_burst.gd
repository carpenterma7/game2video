extends "res://assets/fx_base.gd"
## @id fx_clone_burst
## @name 分身术 / Clone Burst
## @category fx
## @tags fx,magic,clone,ghost,west,特效,分身,残影,猴毛
## @desc 拔毫毛变分身：6 个半透明金色简化人形残影向四周飞散、上抛下坠、旋转并迅速淡出。
## @usage var fx := preload("res://assets/fx_clone_burst.gd").new(); fx.position = pos; add_child(fx)

var _clones: Array[Node3D] = []     ## 残影容器 / ghost containers
var _vels: Array[Vector3] = []      ## 初速度 / launch velocities
var _ghost_mat: StandardMaterial3D

func _cap(p: Node, r: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	## 中文：本地胶囊工具（fx_base 未提供）/ local capsule helper (absent from fx_base)
	## English: local capsule helper since fx_base does not provide one.
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return _part(p, m, pos, col, rot)

func _ready() -> void:
	## 中文：构建 6 个金色残影并赋予放射状初速度。
	## English: build 6 golden ghosts with radial launch velocities.
	life = 1.1
	_ghost_mat = _glow(Color(1.0, 0.85, 0.45), 1.5)
	_ghost_mat.albedo_color = Color(1.0, 0.9, 0.55, 0.55)
	for i: int in range(6):
		var ghost := _build_ghost()
		ghost.rotation_degrees.y = i * 60.0 + 14.0
		add_child(ghost)
		_clones.append(ghost)
		var a := (i / 6.0) * TAU + 0.26
		var speed := 2.7 + 0.55 * cos(i * 1.7)
		_vels.append(Vector3(cos(a), 0.55 + 0.12 * sin(i * 2.3), sin(a)) * speed)
	# 爆点闪光 / burst flash at the origin
	_flash(self, Vector3(0, 1.0, 0), 0.4, Color(1.0, 0.9, 0.6), 0.25)
	# 化影金尘 / golden dust of forming clones
	_sparks(self, Vector3(0, 0.9, 0), 14, Color(1.0, 0.88, 0.5), 2.2,
		Vector3(0, -1.5, 0), 0.6, 0.04)

func _build_ghost() -> Node3D:
	## 中文：单个简化人形残影——胶囊躯干 + 头球 + 双臂双腿胶囊，共用半透明金材质。
	## English: one simplified humanoid ghost — capsule torso, head sphere
	##          and limb capsules, all sharing the translucent gold material.
	var g := Node3D.new()
	# 躯干 / torso
	var body := _cap(g, 0.2, 0.9, Vector3(0.0, 0.85, 0.0), Color(1.0, 0.9, 0.55))
	body.material_override = _ghost_mat
	# 头 / head
	var head := _sph(g, 0.16, Vector3(0.0, 1.55, 0.0), Color(1.0, 0.92, 0.6))
	head.material_override = _ghost_mat
	# 双臂 / arms
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		var arm := _cap(g, 0.06, 0.55, Vector3(side * 0.3, 1.05, 0.0), Color(1.0, 0.9, 0.55),
			Vector3(0.0, 0.0, side * 22.0))
		arm.material_override = _ghost_mat
	# 双腿 / legs
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		var leg := _cap(g, 0.08, 0.62, Vector3(side * 0.13, 0.32, 0.0), Color(1.0, 0.9, 0.55))
		leg.material_override = _ghost_mat
	return g

func _process(d: float) -> void:
	## 中文：残影按初速度飞散、受重力下坠、自旋，整体随寿命淡出。
	## English: ghosts fly out with initial velocities, fall under gravity,
	##          spin around, and all fade out with lifetime.
	super._process(d)
	var fade := clampf((life - _t) / life, 0.0, 1.0)
	for i: int in range(_clones.size()):
		var g := _clones[i]
		g.position += _vels[i] * d
		_vels[i].y -= 3.4 * d   # 上抛后回落 / arc down after the toss
		g.rotation_degrees.y += 130.0 * d
		g.scale = Vector3.ONE * (1.0 + 0.25 * (1.0 - fade))   # 淡出时微胀 / slight swell while fading
	_ghost_mat.albedo_color.a = 0.55 * fade * fade
	_ghost_mat.emission_energy_multiplier = 1.5 * fade
