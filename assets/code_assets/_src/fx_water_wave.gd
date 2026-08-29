extends "res://assets/fx_base.gd"
## @id fx_water_wave
## @name 水浪法术 / Water Wave Spell
## @category fx
## @tags fx,water,wave,spell,west,特效,水浪,法术,浪花
## @desc 蓝白大浪法术：多层半透明蓝白浪体前涌翻卷、浪头起伏、白沫浪花飞溅，末期散碎淡去。
## @usage var fx := preload("res://assets/fx_water_wave.gd").new(); fx.position = origin; add_child(fx)

@export var forward_speed := 7.0   ## 前涌速度（米/秒，向 +Z）/ forward surge speed toward +Z
@export var wave_scale := 1.0      ## 浪体整体缩放 / overall wave scale

var _layers: Array[MeshInstance3D] = []     ## 浪层 / wave layers
var _base_y: Array[float] = []              ## 各层基准高度 / layer base heights
var _base_s: Array[Vector3] = []            ## 各层基准缩放 / layer base scales
var _foams: Array[MeshInstance3D] = []      ## 浪头白沫 / crest foam dots
var _mat_blue: StandardMaterial3D
var _mat_white: StandardMaterial3D
var _root: Node3D

func _ready() -> void:
	## 中文：构建大浪——四层蓝白扁球错落前倾 + 浪头白沫 + 贴地水膜 + 飞溅浪花。
	## English: build the wave — four leaning blue/white layers, crest foam,
	##          a ground water sheet and splashing spray.
	life = 1.6
	_root = Node3D.new()
	_root.scale = Vector3.ONE * wave_scale
	add_child(_root)
	_mat_blue = _glow(Color(0.35, 0.62, 0.85), 0.7)
	_mat_blue.albedo_color = Color(0.30, 0.58, 0.82, 0.58)
	_mat_white = _glow(Color(0.85, 0.95, 1.0), 0.9)
	_mat_white.albedo_color = Color(0.92, 0.97, 1.0, 0.75)
	# 四层浪体：前高后低、前白后蓝 / four layers: white crest front, blue body behind
	var specs := [
		[0.85, 0.62, 0.85, 1.15, true],    # 浪头（白）/ crest (white)
		[0.15, 0.48, 1.25, 1.35, false],   # 前浪体（亮蓝）/ front body (bright blue)
		[-0.55, 0.34, 1.55, 1.6, false],   # 中浪体 / mid body
		[-1.35, 0.2, 1.85, 1.85, false],   # 后浪体（深蓝）/ rear body (deeper blue)
	]
	for s in specs:
		var pz: float = s[0]
		var py: float = s[1]
		var pr: float = s[2]
		var sy: float = s[3]
		var white: bool = s[4]
		var layer := _sph(_root, pr, Vector3(0.0, py, pz), Color(0.9, 0.96, 1.0))
		var mat := _mat_white if white else _mat_blue
		if not white:
			mat.albedo_color.a = 0.58 - pz * 0.09   # 越后越深 / deeper layers dimmer
		layer.material_override = mat
		layer.scale = Vector3(1.7, sy * 0.55, 1.0)
		layer.rotation_degrees.x = -9.0 if white else -5.0
		_layers.append(layer)
		_base_y.append(py)
		_base_s.append(layer.scale)
	# 浪头白沫点 / foam dots along the crest
	for i: int in range(6):
		var fz := 0.85 + 0.35 * cos(i * 1.05)
		var fx := -1.35 + i * 0.54
		var foam := _sph(_root, 0.14 + 0.05 * sin(i * 2.7), Vector3(fx, 0.95 + 0.1 * sin(i * 1.6), fz),
			Color(0.95, 0.98, 1.0))
		foam.material_override = _mat_white
		_foams.append(foam)
	# 贴地水膜 / thin water sheet sweeping the ground
	var sheet := _cyl(_root, 1.7, 2.4, 0.08, Vector3(0.0, 0.06, -0.6), Color(0.5, 0.72, 0.9))
	sheet.material_override = _mat_blue
	sheet.scale = Vector3(1.4, 1.0, 1.0)
	# 飞溅浪花 / splashing spray
	_sparks(_root, Vector3(0, 0.7, 1.0), 22, Color(0.92, 0.97, 1.0), 6.0,
		Vector3(0, -5.0, 0), 0.8, 0.06)

func _process(d: float) -> void:
	## 中文：整体向 +Z 前涌，浪层错相位起伏翻卷，末期散碎淡出。
	## English: the wave surges toward +Z, layers bob out of phase and
	##          roll, then it breaks apart and fades near the end.
	super._process(d)
	position.z += forward_speed * d
	# 浪层起伏 / layer bobbing
	for i: int in range(_layers.size()):
		var layer := _layers[i]
		layer.position.y = _base_y[i] + 0.18 * sin(_t * 9.0 - i * 1.4)
		layer.scale = Vector3(_base_s[i].x, _base_s[i].y * (1.0 + 0.16 * sin(_t * 7.0 - i)), _base_s[i].z)
		layer.rotation_degrees.x = (-9.0 if i == 0 else -5.0) + 5.0 * sin(_t * 5.0 - i * 0.8)
	# 白沫跳动 / foam dots jitter
	for i: int in range(_foams.size()):
		var foam := _foams[i]
		foam.position.y += 0.5 * sin(_t * 11.0 + i * 1.9) * d
		foam.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 8.0 + i))
	# 末期散碎淡出 / break up and fade near the end
	var fade := clampf((life - _t) / 0.5, 0.0, 1.0)
	_mat_blue.albedo_color.a = 0.7 * fade
	_mat_white.albedo_color.a = 0.75 * fade
	_mat_blue.emission_energy_multiplier = 0.7 * fade
	_mat_white.emission_energy_multiplier = 0.9 * fade
	# 散碎：整体压扁拉宽 / flatten and spread while dying
	var k := 1.0 - fade
	_root.scale = Vector3.ONE * wave_scale * Vector3(1.0 + 0.5 * k, 1.0 - 0.35 * k, 1.0 + 0.3 * k)
