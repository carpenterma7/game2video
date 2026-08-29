extends "res://assets/fx_base.gd"
## @id fx_cloud_somersault
## @name 筋斗云 / Somersault Cloud
## @category fx
## @tags fx,cloud,gold,ride,fly,west,特效,筋斗云,飞行,乘坐
## @desc 金色筋斗云：多团金云聚合翻滚、缓缓膨胀托举；ride() 延寿约 3 秒供角色乘坐，末段外扩消散。
## @usage var fx := preload("res://assets/fx_cloud_somersault.gd").new(); fx.position = pos; add_child(fx); fx.ride()

var _puffs: Array[MeshInstance3D] = []   ## 金云团 / golden puffs
var _puff_ph: Array[float] = []          ## 各团相位 / per-puff phase
var _root: Node3D                        ## 云体容器 / cloud body container
var _cloud_mat: StandardMaterial3D

func _ready() -> void:
	## 中文：构建筋斗云——12 团金白云聚合 + 云底微光光斑。
	## English: build the somersault cloud — 12 golden puffs clustered
	##          over a soft glow patch underneath.
	life = 1.6
	_root = Node3D.new()
	add_child(_root)
	_cloud_mat = _glow(Color(1.0, 0.88, 0.5), 1.6)
	_cloud_mat.albedo_color = Color(1.0, 0.92, 0.62, 0.62)
	# 12 团金云：黄金角分布 + 半径/高度抖动 / 12 puffs at golden-angle spread
	for i: int in range(12):
		var a := (i / 12.0) * TAU + 0.3 * sin(i * 2.7)
		var rad := 0.36 + 0.22 * absf(sin(i * 1.9))
		var yy := -0.06 + 0.15 * cos(i * 3.3)
		var sr := 0.26 + 0.12 * cos(i * 2.1)
		var puff := _sph(_root, sr, Vector3(cos(a) * rad, yy, sin(a) * rad), Color(1.0, 0.92, 0.62))
		puff.material_override = _cloud_mat
		puff.scale = Vector3(1.15, 0.8, 1.15)
		_puffs.append(puff)
		_puff_ph.append(i * 0.53)
	# 云底微光 / soft glow beneath the cloud
	var under := _sph(_root, 0.5, Vector3(0.0, -0.28, 0.0), Color(1.0, 0.9, 0.6))
	var um := _glow(Color(1.0, 0.88, 0.5), 1.2)
	um.albedo_color = Color(1.0, 0.92, 0.62, 0.2)
	under.material_override = um
	under.scale = Vector3(1.7, 0.22, 1.7)
	# 云尾拖带 / trailing wisps
	for i: int in range(4):
		var w := _sph(_root, 0.14 + 0.04 * sin(i * 2.2), Vector3(-0.9 - 0.3 * i, -0.1, 0.4 * sin(i * 2.4)), Color(1.0, 0.9, 0.6))
		w.material_override = _cloud_mat

func ride(dur := 3.0) -> void:
	## 中文：乘坐 API——把云的寿命至少延长到 dur 秒（默认 3 秒），
	##      期间云团稳定膨胀托举，接近寿命末才外扩消散；可反复调用续时。
	## English: ride API — extends the cloud's life to at least `dur` seconds
	##          (3 s by default); the cloud stays steady for riding and only
	##          dissipates near the end. Call repeatedly to renew.
	life = maxf(life, _t + dur)

func _process(d: float) -> void:
	## 中文：云体整体翻滚旋转、各团上下浮动、出生膨胀、末段外扩淡出。
	## English: the whole cloud spins, puffs bob, it inflates at birth and
	##          expands + fades out near the end of its life.
	super._process(d)
	# 整体绕 Y 翻滚 / the whole cloud rolls around Y
	_root.rotation_degrees.y += 46.0 * d
	# 各团上下浮动 / each puff bobs
	for i: int in range(_puffs.size()):
		var puff := _puffs[i]
		puff.position.y = -0.06 + 0.15 * cos(_puff_ph[i] * 3.3) + 0.06 * sin(_t * 4.0 + _puff_ph[i])
	# 出生膨胀（0.5 秒到 1.05 倍）/ birth inflation
	var grow := clampf(_t / 0.5, 0.0, 1.0)
	var base_s := 0.55 + 0.5 * grow
	# 末段消散：最后 0.8 秒外扩 + 淡出 / dissipate: last 0.8 s expand and fade
	var diss := 1.0 - clampf((life - _t) / 0.8, 0.0, 1.0)
	_root.scale = Vector3.ONE * (base_s * (1.0 + diss * 0.9))
	_cloud_mat.albedo_color.a = 0.62 * (1.0 - diss)
	_cloud_mat.emission_energy_multiplier = 1.6 * (1.0 - 0.8 * diss)
