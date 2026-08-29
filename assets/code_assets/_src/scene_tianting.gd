extends "res://assets/scene_base.gd"
## @id scene_tianting
## @name 天庭·南天门 / Heavenly Court, South Gate
## @category scene
## @tags scene,heaven,clouds,gate,palace,west,场景,天庭,云海,牌楼,西游记
## @desc 云海之上的南天门：多层白玉台基、四柱三间金柱琉璃瓦牌楼、远景金色宫阙、云雾缓缓流转。
## @usage var s := preload("res://assets/scene_tianting.gd").new(); add_child(s)

var _cloud_layers: Array[Node3D] = []    ## 云层容器（缓移）/ cloud layers drifting
var _cloud_base_y: Array[float] = []     ## 云层基准高度 / base heights of layers
var _cloud_t := 0.0

const JADE := Color(0.92, 0.94, 0.97)          ## 白玉 / white jade
const VERMILION := Color(0.62, 0.16, 0.10)     ## 朱红柱 / vermilion pillars
const GILD := Color(0.93, 0.78, 0.35)          ## 鎏金 / gilded gold
const GLAZE := Color(0.16, 0.42, 0.52)         ## 琉璃瓦 / glazed tiles

func _ready() -> void:
	## 中文：组合构建天庭——金光普照、云海基座、白玉阶、南天门牌楼与远景宫阙。
	## English: compose the Heavenly Court — golden light, cloud-sea base,
	##          jade stairs, the South-Gate archway and distant palaces.
	# 天光 / divine lighting
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 20.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.72)
	sun.light_energy = 1.5
	add_child(sun)
	var halo := OmniLight3D.new()
	halo.position = Vector3(0.0, 14.0, 10.0)
	halo.light_color = Color(1.0, 0.9, 0.6)
	halo.light_energy = 0.8
	halo.omni_range = 70.0
	add_child(halo)
	# 云海基座：三层半透明白云扁球 / cloud sea in 3 translucent layers
	for layer: int in range(3):
		var holder := Node3D.new()
		holder.position = Vector3(0.0, -0.6 - layer * 1.7, -4.0)
		add_child(holder)
		_cloud_layers.append(holder)
		_cloud_base_y.append(-0.6 - layer * 1.7)
		var cloud_alpha := 0.62 - layer * 0.13
		for i: int in range(11):
			var a := (i / 11.0) * TAU + layer * 0.4
			var rad := 17.0 + layer * 6.0 + 5.0 * sin(i * 1.9 + layer)
			var cr := 4.5 + 2.6 * cos(i * 2.7 + layer * 2.0)
			var puff := _sph(holder, cr, Vector3(cos(a) * rad, 0.3 * sin(i * 3.1), sin(a) * rad),
				Color(0.97, 0.98, 1.0))
			var cm: StandardMaterial3D = puff.material_override
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.albedo_color = Color(0.97, 0.98, 1.0, cloud_alpha)
			cm.roughness = 1.0
			puff.scale = Vector3(1.0, 0.34, 0.85)
	# 白玉台基：两层收分 / two-tier jade platform
	_box(self, Vector3(32.0, 1.3, 17.0), Vector3(0.0, 0.65, -2.0), JADE)
	_box(self, Vector3(27.0, 0.9, 14.0), Vector3(0.0, 1.75, -3.0), Color(0.95, 0.96, 0.98))
	# 正面玉阶 / frontal jade stairs
	for i: int in range(9):
		_box(self, Vector3(9.5, 0.18, 0.6),
			Vector3(0.0, 0.15 + i * 0.32, 6.6 - i * 0.62), JADE)
	# 台基栏板 / balustrades along the platform
	for s: int in range(2):
		var side := 1.0 if s == 0 else -1.0
		_box(self, Vector3(0.35, 0.6, 13.0), Vector3(side * 13.2, 2.6, -3.0), JADE)
		for i: int in range(6):
			_cyl(self, 0.09, 0.09, 0.9, Vector3(side * 13.2, 2.35, -9.0 + i * 2.4), JADE)
	# 南天门牌楼（四柱三间）/ the gate archway (4 pillars, 3 bays)
	var gate := Node3D.new()
	gate.position = Vector3(0.0, 2.2, -3.0)
	add_child(gate)
	var bays := [-7.5, -2.5, 2.5, 7.5]
	for i: int in range(bays.size()):
		var px: float = bays[i]
		_cyl(gate, 0.34, 0.42, 6.8, Vector3(px, 3.4, 0.0), VERMILION)
		_cyl(gate, 0.55, 0.55, 0.3, Vector3(px, 6.85, 0.0), GILD)      ## 柱顶金箍 / top band
		_cyl(gate, 0.58, 0.58, 0.25, Vector3(px, 0.4, 0.0), JADE)      ## 柱础 / plinth
		_cyl(gate, 0.37, 0.37, 0.22, Vector3(px, 3.4, 0.0), GILD)      ## 中段金环 / mid ring
	# 额枋金梁 / golden lintel
	_box(gate, Vector3(16.2, 0.75, 0.95), Vector3(0.0, 7.1, 0.0), GILD)
	_box(gate, Vector3(16.6, 0.22, 1.05), Vector3(0.0, 6.7, 0.0), VERMILION)
	# 匾额："南天门"金字 / plaque with golden characters
	_box(gate, Vector3(3.6, 1.25, 0.18), Vector3(0.0, 6.55, 0.62), Color(0.12, 0.1, 0.14))
	var _q: MeshInstance3D
	for i: int in range(3):
		var glyph := _box(gate, Vector3(0.5, 0.85, 0.1), Vector3(-1.05 + i * 1.05, 6.55, 0.75), GILD)
		var gm: StandardMaterial3D = glyph.material_override
		gm.emission_enabled = true
		gm.emission = GILD
		gm.emission_energy_multiplier = 1.6
	# 琉璃瓦顶三层 / triple glazed roofs
	var roofs := [
		[16.5, 3.6, 7.9], [13.5, 3.0, 8.9], [10.2, 2.4, 9.8],
	]
	for i: int in range(roofs.size()):
		var wdt: float = roofs[i][0]
		var dep: float = roofs[i][1]
		var yy: float = roofs[i][2]
		_box(gate, Vector3(wdt, 0.55, dep), Vector3(0.0, yy, 0.0), GLAZE,
			Vector3(-6.0, 0.0, 0.0))
		# 金瓦垄 / gilded tile ridges
		for j: int in range(6):
			_box(gate, Vector3(0.16, 0.14, dep * 0.92),
				Vector3(-wdt * 0.36 + j * (wdt * 0.72 / 5.0), yy + 0.34, 0.0), GILD,
				Vector3(-6.0, 0.0, 0.0))
		# 檐口金边 / golden eave edge
		_box(gate, Vector3(wdt * 0.98, 0.18, 0.3), Vector3(0.0, yy - 0.32, dep * 0.42), GILD,
			Vector3(-6.0, 0.0, 0.0))
	# 飞檐翘角：四角斜板 / upturned corner eaves
	var corners := [[-8.0, 1.8], [8.0, 1.8], [-6.2, 2.7], [6.2, 2.7]]
	for c in corners:
		var cx: float = c[0]
		var cz: float = c[1]
		_box(gate, Vector3(1.8, 0.16, 0.9), Vector3(cx * 1.06, 8.2 + (cz - 1.8) * 0.6, 0.8),
			GILD, Vector3(0.0, 0.0, 28.0 if cx < 0.0 else -28.0))
		_sph(gate, 0.16, Vector3(cx * 1.14, 8.55 + (cz - 1.8) * 0.6, 0.9), VERMILION) ## 檐角兽吻 / corner finial
	# 正脊与宝顶 / central ridge and finial orb
	_box(gate, Vector3(11.0, 0.4, 0.5), Vector3(0.0, 10.35, 0.0), GILD)
	var orb := _sph(gate, 0.42, Vector3(0.0, 10.8, 0.0), GILD)
	var om: StandardMaterial3D = orb.material_override
	om.emission_enabled = true
	om.emission = GILD
	om.emission_energy_multiplier = 2.0
	# 远景金色宫阙轮廓 / distant golden palaces on the horizon
	for i: int in range(3):
		var far := Node3D.new()
		far.position = Vector3(-26.0 + i * 26.0, 0.0, -65.0 + 6.0 * sin(i * 2.1))
		add_child(far)
		var fc := Color(0.95, 0.82, 0.5)
		_box(far, Vector3(10.0, 5.0, 6.0), Vector3(0.0, 2.5, 0.0), fc)
		_box(far, Vector3(13.0, 1.2, 7.5), Vector3(0.0, 5.8, 0.0), Color(0.9, 0.72, 0.3))
		_box(far, Vector3(8.0, 1.0, 5.5), Vector3(0.0, 7.2, 0.0), fc)
		for s: int in range(2):
			var side := 1.0 if s == 0 else -1.0
			_box(far, Vector3(1.6, 0.2, 0.9), Vector3(side * 6.8, 6.6, 1.0), Color(0.9, 0.72, 0.3),
				Vector3(0.0, 0.0, -30.0 * side))
		# 微光剪影 / faint emissive silhouette
		_cyl(far, 0.35, 0.35, 4.5, Vector3(0.0, 8.5, 0.0), fc)

func _process(d: float) -> void:
	## 中文：云雾缓移——各层反向漂移、越界回绕、整体微起伏。
	## English: clouds drift slowly in opposing directions, wrap around
	##          at the boundary and gently bob.
	_cloud_t += d
	var speeds := [0.55, -0.85, 1.1]
	for i: int in range(_cloud_layers.size()):
		var holder := _cloud_layers[i]
		holder.position.x += speeds[i] * d
		if absf(holder.position.x) > 22.0:
			holder.position.x = -22.0 * signf(holder.position.x)
		holder.position.y = _cloud_base_y[i] + 0.35 * sin(_cloud_t * 0.6 + i * 1.3)
