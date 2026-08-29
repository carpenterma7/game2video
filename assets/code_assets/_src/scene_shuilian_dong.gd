extends "res://assets/scene_base.gd"
## @id scene_shuilian_dong
## @name 水帘洞 / Water-Curtain Cave
## @category scene
## @tags scene,cave,waterfall,stone,west,场景,洞府,瀑布,石桌,西游记
## @desc 花果山水帘洞：歪扭岩壁拱洞口、宽幅水帘垂落、洞内石桌石凳与夜明珠、题字石碑点景。
## @usage var s := preload("res://assets/scene_shuilian_dong.gd").new(); add_child(s)

var _pearl_mat: StandardMaterial3D   ## 夜明珠材质（呼吸微光）/ pearl material
var _glow_t := 0.0

const ROCK := Color(0.42, 0.40, 0.38)        ## 岩壁色 / rock wall color
const ROCK_DK := Color(0.30, 0.28, 0.27)     ## 深岩色 / darker rock
const STONE := Color(0.55, 0.53, 0.50)       ## 石制品 / stone furniture

func _ready() -> void:
	## 中文：组合构建水帘洞——洞外水潭、歪扭岩壁、叠涩拱顶、水帘、洞内石制与珠光。
	## English: compose Water-Curtain Cave — outer pool, askew rock walls,
	##          corbelled arch, the water curtain, inner stone furniture and glow.
	# 灯光：外暖内冷 / lights: warm outside, cool within
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	sun.light_color = Color(0.95, 0.9, 0.8)
	sun.light_energy = 1.1
	add_child(sun)
	var cave_light := OmniLight3D.new()
	cave_light.position = Vector3(0.0, 4.6, -6.0)
	cave_light.light_color = Color(0.6, 0.85, 0.95)
	cave_light.light_energy = 1.5
	cave_light.omni_range = 16.0
	add_child(cave_light)
	# 洞底湿地 / damp cave floor
	_ground(self, 62.0, 52.0, Color(0.36, 0.34, 0.33), 0.85)
	# 洞口左右岩壁：歪扭大盒叠砌 / flanking walls of askew rock slabs
	var wall_l := [
		[Vector3(4.2, 7.5, 5.0), Vector3(-5.6, 3.6, -5.2), Vector3(2.0, 8.0, -4.0)],
		[Vector3(3.6, 4.5, 4.2), Vector3(-6.0, 7.4, -4.4), Vector3(-3.0, 12.0, 5.0)],
		[Vector3(5.2, 2.2, 3.6), Vector3(-5.2, 1.1, -3.0), Vector3(5.0, 3.0, 6.0)],
		[Vector3(2.6, 2.8, 2.4), Vector3(-4.9, 9.6, -5.6), Vector3(8.0, 20.0, -8.0)],
	]
	for w in wall_l:
		_box(self, w[0], w[1], ROCK, w[2])
	# 右壁镜像（转角取反制造不对称）/ mirrored right side with varied tilt
	var wall_r := [
		[Vector3(4.2, 7.5, 5.0), Vector3(5.6, 3.6, -5.2), Vector3(-3.0, -7.0, 4.0)],
		[Vector3(3.8, 4.2, 4.0), Vector3(6.1, 7.5, -4.6), Vector3(4.0, -14.0, -6.0)],
		[Vector3(5.4, 2.4, 3.8), Vector3(5.3, 1.2, -3.2), Vector3(-4.0, 2.0, -5.0)],
		[Vector3(2.4, 3.0, 2.2), Vector3(4.8, 9.8, -5.4), Vector3(-9.0, 16.0, 7.0)],
	]
	for w in wall_r:
		_box(self, w[0], w[1], ROCK, w[2])
	# 叠涩拱顶：横梁渐短上收 / corbelled arch of shortening beams
	var beams := [
		[9.6, 6.4], [8.4, 7.4], [7.0, 8.4], [5.4, 9.4], [3.6, 10.3],
	]
	for i: int in range(beams.size()):
		var wdt: float = beams[i][0]
		var yy: float = beams[i][1]
		_box(self, Vector3(wdt, 0.85, 2.6), Vector3(0.0, yy, -4.8), ROCK_DK,
			Vector3(1.5 * (i % 2), 3.0 * i, 0.0))
	# 压顶巨石 / capstone
	_box(self, Vector3(4.4, 1.6, 3.2), Vector3(0.0, 11.2, -5.0), ROCK, Vector3(2.0, 6.0, 3.0))
	# 洞内深邃黑幕 / deep dark backdrop inside
	_box(self, Vector3(7.2, 6.4, 0.6), Vector3(0.0, 3.2, -8.5), Color(0.03, 0.04, 0.05))
	# 宽幅水帘：垂挂洞口 / wide water curtain across the mouth
	var curtain := _waterfall(self, 9.0, 6.4, 0.55, Color(0.80, 0.92, 0.98, 0.68))
	curtain.position = Vector3(0.0, 6.6, -2.2)
	# 水帘脚下水潭 / pool beneath the curtain
	var pool := _water(self, 15.0, 9.0, Color(0.10, 0.30, 0.42, 0.88), 0.06)
	pool.position = Vector3(0.0, 0.22, 2.2)
	# 洞内石桌 / stone table inside
	_box(self, Vector3(2.3, 0.28, 1.5), Vector3(-0.6, 1.15, -6.2), STONE)
	for i: int in range(4):
		var lx := -0.6 + (1.0 if i % 2 == 0 else -1.0) * 0.95
		var lz := -6.2 + (1.0 if i < 2 else -1.0) * 0.55
		_cyl(self, 0.1, 0.13, 1.0, Vector3(lx, 0.5, lz), ROCK_DK)
	# 石凳环绕 / surrounding stone stools
	for i: int in range(4):
		var sa := i * 1.57 + 0.7
		_cyl(self, 0.3, 0.36, 0.8, Vector3(-0.6 + cos(sa) * 2.0, 0.4, -6.2 + sin(sa) * 1.4), ROCK)
	# 石碑："花果山福地，水帘洞洞天" / stone stele inscribing the famous couplet
	_box(self, Vector3(1.5, 0.5, 0.85), Vector3(6.8, 0.25, 0.5), ROCK_DK)
	_box(self, Vector3(1.05, 1.7, 0.26), Vector3(6.8, 1.35, 0.5), Color(0.66, 0.64, 0.60))
	for i: int in range(2):
		_box(self, Vector3(0.12, 1.15, 0.06), Vector3(6.5 + i * 0.55, 1.45, 0.66), Color(0.2, 0.2, 0.24))
		_box(self, Vector3(0.5, 0.12, 0.06), Vector3(6.8, 2.05, 0.66), Color(0.2, 0.2, 0.24))
	# 洞顶钟乳石 / stalactites under the arch
	for i: int in range(4):
		var sx := -2.4 + i * 1.6
		var sh := 1.0 + 0.5 * sin(i * 2.3)
		_cyl(self, 0.02, 0.3, sh, Vector3(sx, 6.2 - sh * 0.5, -4.2), ROCK_DK)
	# 地面石笋 / stalagmites on the floor
	for i: int in range(3):
		_cyl(self, 0.02, 0.26, 0.9 + 0.4 * sin(i * 1.7), Vector3(-3.6 + i * 1.1, 0.45, -5.6), ROCK)
	# 夜明珠：洞顶悬珠 / glowing pearl hanging inside
	var pearl := _sph(self, 0.36, Vector3(0.0, 4.9, -6.0), Color(0.85, 0.97, 1.0))
	_pearl_mat = _glow(Color(0.65, 0.9, 1.0), 2.4)
	_pearl_mat.albedo_color = Color(0.9, 0.98, 1.0, 0.95)
	pearl.material_override = _pearl_mat
	_cyl(self, 0.02, 0.02, 1.1, Vector3(0.0, 5.6, -6.0), ROCK_DK)  ## 吊索 / hanging cord
	# 岩壁青苔 / moss patches on the walls
	for i: int in range(5):
		var mp := _box(self, Vector3(0.9, 0.7, 0.1),
			Vector3(-4.2 + i * 2.0, 1.2 + 0.4 * sin(i * 2.9), -4.0 + 0.3 * i),
			Color(0.25, 0.42, 0.22))
		mp.rotation_degrees.y = 12.0 * i - 24.0

func _process(d: float) -> void:
	## 中文：夜明珠呼吸微光 / pearl breathes softly
	_glow_t += d
	_pearl_mat.emission_energy_multiplier = 2.4 + 0.7 * sin(_glow_t * 1.8)
