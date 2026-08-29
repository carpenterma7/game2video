extends "res://assets/scene_base.gd"
## @id   scene_sky_env
## @name 天空环境 / Sky Environment
## @category scene
## @tags scene,sky,environment,clouds,fog,light,场景,天空,环境,云,雾,光照
## @desc 天空环境：ProceduralSkyMaterial 蓝天渐变+地平线雾+平行光+漂浮云团+雾霭远山剪影；@export dusk 一键切换黄昏（橙红天、暖光、浓雾、霞云联动）；@export mist_on 控制贴地雾霭球（近景/特写镜头应关闭，否则低机位相机可能被巨型雾球罩住）。
## @usage var sky := preload("res://assets/scene_sky_env.gd").new(); add_child(sky); sky.dusk = true; sky.mist_on = false

@export var dusk := false:
	set(v):
		dusk = v
		if is_node_ready():
			_apply_mood()

## 中文：贴地雾霭球开关——雾球半径 22m、中心高 1.3m，低机位近景相机可能落入
##      球内导致满屏雾罩；拍近景/特写时应置 false（需在 add_child 前设置）。
## English: ground-mist toggle — mist spheres are 22m wide at 1.3m height; a
##          low close-up camera can end up INSIDE a mist sphere and get a
##          fullscreen haze; set false before add_child for close-ups.
@export var mist_on := true

var _t := 0.0
var _sky_mat := ProceduralSkyMaterial.new()
var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _cloud_mat := StandardMaterial3D.new()
var _clouds: Array[Node3D] = []
var _cloud_spd: Array[float] = []

func _ready() -> void:
	## 中文：构建天空球、雾、主光、云团与远景剪影
	## English: assemble sky dome, fog, key light, cloud clusters and distant silhouettes
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 1.0
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.fog_enabled = true
	var we := WorldEnvironment.new()
	we.name = "WorldEnv"
	we.environment = _env
	add_child(we)
	_sun.name = "SunLight"
	_sun.shadow_enabled = true
	add_child(_sun)
	# 中文：云材质——绒白半透明，黄昏时整体染色 / cloud material, tinted at dusk
	_cloud_mat.albedo_color = Color(0.97, 0.98, 1.0, 0.85)
	_cloud_mat.roughness = 1.0
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for ci in range(4):
		_make_cloud(ci)
	# 中文：雾霭贴地弥漫（近景拍摄时可经 mist_on 关闭）/ low mist banks
	#      (disable via mist_on for close-up cinematography)
	if mist_on:
		for mi in range(3):
			var mp := Vector3(_hash_noise(mi * 7 + 5, 1) * 42.0, 1.3, _hash_noise(mi * 7 + 9, 2) * 30.0 - 24.0)
			var mist := _sph(self, 22.0, mp, Color(0.92, 0.96, 1.0), Vector3(1.6, 0.13, 1.0))
			var mm := _mat(Color(0.92, 0.96, 1.0, 0.20), 0.0, 1.0)
			mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mist.material_override = mm
	# 中文：远山剪影（前后各置，转身亦有层次）/ distant ridge silhouettes fore & aft
	var r1 := _mountain(self, 62.0, 34.0, Color(0.52, 0.58, 0.68), false, 0.05, 12, 5)
	r1.position = Vector3(-48, -8, -115)
	var r2 := _mountain(self, 78.0, 46.0, Color(0.46, 0.52, 0.64), false, 0.05, 12, 5)
	r2.position = Vector3(55, -12, -130)
	var r3 := _mountain(self, 70.0, 30.0, Color(0.55, 0.60, 0.70), false, 0.04, 12, 5)
	r3.position = Vector3(10, -10, 140)
	# 中文：地表底板，避免"脚踩虚空"——下沉 0.6m 让位于主场景地面，
	#      否则与 scene_grassland 等的 y=0 地面共面产生 Z-fighting 闪烁
	# English: ground base plate — sunk 0.6 m to yield to the local scene
	#          ground; coplanar with grassland/wall floors it z-fights badly
	var base := _ground(self, 520.0, 360.0, Color(0.34, 0.38, 0.28))
	base.position.y = -0.6
	_apply_mood()

func _process(d: float) -> void:
	## 中文：云团随风缓移，越界回绕 / clouds drift with the wind, wrap around
	## English: clouds drift with the wind and wrap around at the edges
	_t += d
	for ci in range(_clouds.size()):
		var c: Node3D = _clouds[ci]
		c.position.x += d * _cloud_spd[ci]
		if c.position.x > 92.0:
			c.position.x = -92.0

func _make_cloud(ci: int) -> void:
	## 中文：一团多球组合积云（5 球错落）/ one puffy cumulus from 5 offset spheres
	## English: one cumulus cluster from 5 offset spheres
	var root := Node3D.new()
	var sd := ci * 97 + 13
	root.position = Vector3(
		_hash_noise(sd, 1) * 55.0,
		17.0 + _hash_noise(sd, 2) * 8.0,
		_hash_noise(sd, 3) * 55.0 - 25.0)
	for j in range(5):
		var off := Vector3(
			(j - 2.0) * 2.3 + _hash_noise(sd + j, 4) * 1.2,
			_hash_noise(sd + j, 5) * 0.7,
			_hash_noise(sd + j, 6) * 1.8)
		var r := 1.5 + absf(_hash_noise(sd + j, 7)) * 1.4
		var puff := _sph(root, r, off, Color(0.97, 0.98, 1.0), Vector3(1.6, 0.6, 1.0))
		puff.material_override = _cloud_mat
	add_child(root)
	_clouds.append(root)
	_cloud_spd.append(0.45 + _hash_noise(sd, 8) * 0.35)

func _apply_mood() -> void:
	## 中文：昼夜两套色板联动（天色/光色/雾/云）/ day & dusk palettes drive sky, light, fog, clouds
	## English: day & dusk palettes drive sky, light, fog and clouds together
	if dusk:
		_sky_mat.sky_top_color = Color(0.20, 0.14, 0.36)
		_sky_mat.sky_horizon_color = Color(0.98, 0.50, 0.20)
		_sky_mat.ground_bottom_color = Color(0.28, 0.18, 0.14)
		_sky_mat.ground_horizon_color = Color(0.86, 0.38, 0.16)
		_sky_mat.sky_energy_multiplier = 1.05
		_sky_mat.sun_angle_max = 30.0
		_sun.light_color = Color(1.0, 0.62, 0.34)
		_sun.light_energy = 1.3
		# 中文：太阳抬到 -26°，人物面部受光而非逆光；环境光 1.05 保证暗部可辨
		# English: sun raised to -26° so faces are lit (not backlit); ambient 1.05
		#          keeps shadows legible
		_sun.rotation_degrees = Vector3(-26, 30, 0)
		_env.fog_light_color = Color(0.88, 0.52, 0.34)
		_env.fog_density = 0.012
		_env.ambient_light_energy = 1.05
		_cloud_mat.albedo_color = Color(1.0, 0.66, 0.45, 0.85)
	else:
		_sky_mat.sky_top_color = Color(0.22, 0.50, 0.92)
		_sky_mat.sky_horizon_color = Color(0.74, 0.85, 0.95)
		_sky_mat.ground_bottom_color = Color(0.32, 0.30, 0.26)
		_sky_mat.ground_horizon_color = Color(0.66, 0.72, 0.68)
		_sky_mat.sky_energy_multiplier = 1.0
		_sky_mat.sun_angle_max = 8.0
		_sun.light_color = Color(1.0, 0.97, 0.90)
		_sun.light_energy = 1.2
		_sun.rotation_degrees = Vector3(-55, -35, 0)
		_env.fog_light_color = Color(0.78, 0.86, 0.95)
		_env.fog_density = 0.005
		_env.ambient_light_energy = 1.0
		_cloud_mat.albedo_color = Color(0.97, 0.98, 1.0, 0.85)
