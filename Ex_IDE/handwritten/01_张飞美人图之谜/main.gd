extends Node3D
## ============================================================
## 《张飞美人图之谜》电影时间线 / Cinematic timeline
## 中文：8 场 × 13 秒 ≈ 104 秒。野史喜剧：猛张飞帐内熏香画美人，
##      探子回报曹操不信，曹操夜探被擒，大军凯旋。
##      运镜：远景航拍/低机位跟拍/特写/正反打/推近/环绕/震屏。
## English: 8 scenes × 13 s ≈ 104 s. Folk-history comedy: fierce Zhang
##          Fei secretly paints beauties in an incense-filled tent; Cao
##          Cao sneaks in to verify and gets captured mid-admiration.
##          Camera: aerial / low follow / close-up / shot-reverse /
##          push-in / orbit / shake.
## ============================================================

## ---------- 素材 / Assets（渲染管线已全部导出到 res://assets/）----------
const A_SKY := preload("res://assets/scene_sky_env.gd")        # 天空 / sky
const A_CAMP := preload("res://assets/scene_army_camp.gd")     # 军营 / army camp
const A_MTN := preload("res://assets/scene_mountain_range.gd") # 山川 / mountains
const A_ARMY := preload("res://assets/army_formation.gd")      # 军阵 / formation
const A_MOON := preload("res://assets/celestial_sun_moon.gd")  # 日月 / sun & moon
const A_HALL := preload("res://assets/scene_palace_hall.gd")   # 殿堂 / palace hall
const A_ZF := preload("res://assets/char_zhangfei.gd")         # 张飞 / Zhang Fei
const A_LB := preload("res://assets/char_liubei.gd")           # 刘备 / Liu Bei
const A_GY := preload("res://assets/char_guanyu.gd")           # 关羽 / Guan Yu
const A_CC := preload("res://assets/char_caocao.gd")           # 曹操 / Cao Cao
const A_SPY := preload("res://assets/soldier_wei.gd")          # 魏兵探子 / Wei spy
const A_SHU := preload("res://assets/soldier_shu.gd")          # 蜀兵 / Shu soldier
const A_HORSE := preload("res://assets/animal_horse.gd")       # 战马 / warhorse
const FX_GOLD := preload("res://assets/fx_golden_light.gd")    # 金光 / golden light
const FX_PUFF := preload("res://assets/fx_transform_puff.gd")  # 烟雾 / smoke puff
const FX_CLASH := preload("res://assets/fx_clash_spark.gd")    # 火花 / clash spark
const FX_HIT := preload("res://assets/fx_hit_burst.gd")        # 星芒 / hit burst
const FX_AURA := preload("res://assets/fx_aura_force.gd")      # 气场 / aura

const SCENE_DUR := 13.0   # 每场时长 / per-scene duration
const N_SCENES := 8
const TOTAL := SCENE_DUR * N_SCENES

## ---------- 状态 / State ----------
var t := 0.0                # 全局时钟 / global clock
var scene_idx := -1         # 当前场 / current scene index
var transitioning := false  # 转场中 / transitioning flag
var ended := false          # 片尾黑幕已触发 / ending fade triggered
var cam: Camera3D
var veil: ColorRect         # 转场黑幕 / blackout veil
var world: Node3D           # 当前场景根（转场时整体替换）/ current scene root
var actors := {}            # 角色登记表 / actor registry
var fired := {}             # 单次触发标记 / one-shot trigger flags
var shake := 0.0            # 震屏强度 / camera shake amplitude

## ============================================================
## 生命周期 / Lifecycle
## ============================================================

func _ready() -> void:
	# 相机 / camera
	# 中文：fov=38 长焦压缩——近景/特写叙事电影感，主体突出、背景虚化感强
	# English: fov=38 telephoto compression — narrative close-up look with
	#          prominent subjects and compressed backgrounds
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 1.7, 6)
	add_child(cam)
	cam.current = true
	# 转场黑幕（全屏）/ fullscreen blackout veil
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	cl.add_child(veil)
	# 电影黑边 / cinematic letterbox bars
	for side in [-1.0, 1.0]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 1)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_top = 1.0 if side > 0.0 else 0.0
		bar.anchor_bottom = 1.0 if side > 0.0 else 0.0
		bar.offset_top = -90 if side > 0.0 else 0.0
		bar.offset_bottom = 0 if side > 0.0 else 90
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		cl.add_child(bar)

func _process(d: float) -> void:
	t += d
	if shake > 0.0:
		shake = maxf(0.0, shake - d * 1.1)
	var idx := int(t / SCENE_DUR)
	if idx != scene_idx and idx < N_SCENES and not transitioning:
		_goto_scene(idx)
	# 片尾渐黑 / final fade to black
	if t >= TOTAL - 0.9 and not ended:
		ended = true
		var tw := create_tween()
		tw.tween_property(veil, "color:a", 1.0, 0.85)
	if transitioning or world == null:
		return
	# 各场连续更新 / per-scene continuous updates
	match scene_idx:
		0: _upd_s0()
		1: _upd_s1()
		2: _upd_s2()
		3: _upd_s3()
		4: _upd_s4()
		5: _upd_s5()
		6: _upd_s6()
		7: _upd_s7()

## ============================================================
## 转场 / Transitions
## ============================================================

func _goto_scene(idx: int) -> void:
	## 黑透换景再渐显 / fade out, swap scene, fade in
	scene_idx = idx
	transitioning = true
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 1.0, 0.3)
	tw.tween_callback(_swap_world.bind(idx))
	tw.tween_interval(0.08)
	tw.tween_property(veil, "color:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: transitioning = false)

func _swap_world(idx: int) -> void:
	## 整场销毁重建 / tear down old scene, build the new one
	if world != null:
		world.queue_free()
	actors.clear()
	fired.clear()
	world = Node3D.new()
	world.name = "Scene%d" % idx
	add_child(world)
	match idx:
		0: _build_s0()
		1: _build_s1()
		2: _build_s2()
		3: _build_s3()
		4: _build_s4()
		5: _build_s5()
		6: _build_s6()
		7: _build_s7()

## ============================================================
## 相机工具 / Camera helpers
## ============================================================

func _cam(pos: Vector3, look: Vector3) -> void:
	## 设机位（叠加震屏与手持微晃）/ set camera with shake & handheld sway
	var p := pos
	if shake > 0.001:
		p += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake * 0.6
	p += Vector3(sin(t * 1.7) * 0.02, cos(t * 1.3) * 0.015, 0.0)
	cam.position = p
	cam.look_at(look)

func _cut(pos: Vector3, look: Vector3) -> void:
	## 硬切（无晃动）/ hard cut without sway
	cam.position = pos
	cam.look_at(look)

## ============================================================
## 生成工具 / Spawn & prop helpers
## ============================================================

func _spawn(res: GDScript, key: String, pos: Vector3, face_deg := 0.0, armed := true) -> Variant:
	## 实例化素材并登记 / instantiate an asset and register it
	var n: Variant = res.new()
	n.position = pos
	n.rotation_degrees.y = face_deg
	if "armed" in n:
		n.armed = armed
	world.add_child(n)
	actors[key] = n
	return n

func _once(key: String) -> bool:
	## 单次触发 / one-shot trigger
	if fired.has(key):
		return false
	fired[key] = true
	return true

func _fx(res: GDScript, pos: Vector3) -> void:
	## 播放一次性特效 / play a one-shot FX at position
	var f: Variant = res.new()
	f.position = pos
	world.add_child(f)

## ---------- 程序化网格工具 / procedural mesh helpers ----------

func _mat(col: Color, metal := 0.0, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m

func _glow(col: Color, energy := 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _part(p: Node, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.material_override = mat
	p.add_child(mi)
	return mi

func _mbox(p: Node, sz: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.85) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	return _part(p, m, pos, _mat(col, metal, rough), rot)

func _msph(p: Node, r: float, pos: Vector3, col: Color, scl := Vector3.ONE, glow := false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	var mat := _glow(col, 2.0) if glow else _mat(col)
	return _part(p, m, pos, mat, Vector3.ZERO, scl)

func _mcyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.85) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	return _part(p, m, pos, _mat(col, metal, rough), rot)

func _mlight(p: Node, pos: Vector3, col: Color, energy := 2.0, rng := 8.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	p.add_child(l)
	return l

func _ambient(p: Node, amb: Color, energy := 0.9) -> void:
	## 暗色环境（帐篷/殿堂内）/ dim ambient environment for interiors
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb
	env.ambient_light_energy = energy
	var we := WorldEnvironment.new()
	we.environment = env
	p.add_child(we)

## ---------- 帐内香烟 / incense smoke（内部类 / inner class）----------

class IncenseSmoke extends Node3D:
	## 中文：炉烟三缕循环上升 / three smoke puffs cycling upward
	## English: three wisps of incense smoke looping upward
	var puffs: Array = []
	func _init() -> void:
		for i: int in range(3):
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.05
			sph.height = 0.1
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.85, 0.85, 0.92, 0.4)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mi.mesh = sph
			mi.material_override = mat
			add_child(mi)
			puffs.append(mi)
	func _process(_d: float) -> void:
		for i: int in range(puffs.size()):
			var mi: MeshInstance3D = puffs[i]
			var ph: float = fmod(Time.get_ticks_msec() * 0.00035 + i * 0.33, 1.0)
			mi.position = Vector3(sin(ph * TAU) * 0.09, 0.25 + ph * 1.5, cos(ph * TAU) * 0.05)
			var s: float = (0.4 + ph) * 1.3
			mi.scale = Vector3(s, s, s)
			var mat: StandardMaterial3D = mi.material_override
			mat.albedo_color.a = 0.42 * (1.0 - ph)

## ---------- 道具：美人图 / prop: beauty painting ----------

func _make_painting(p: Node, pos: Vector3, rot_y: float, scl: float) -> Node3D:
	## 中文：绢本美人图——画框+底绢+程序化"工笔"美人（脸/发髻/眉眼/红唇/腮红/衣带）
	## English: silk painting with frame and a procedural fine-brush beauty
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	g.scale = Vector3(scl, scl, scl)
	p.add_child(g)
	# 底绢与画轴 / silk base & scroll rods
	_mbox(g, Vector3(0.92, 1.3, 0.03), Vector3.ZERO, Color(0.93, 0.88, 0.76))
	_mcyl(g, 0.03, 0.03, 1.06, Vector3(0, 0.66, 0), Color(0.35, 0.2, 0.1), Vector3(0, 0, 90), 0.1, 0.5)
	_mcyl(g, 0.03, 0.03, 1.06, Vector3(0, -0.66, 0), Color(0.35, 0.2, 0.1), Vector3(0, 0, 90), 0.1, 0.5)
	_mbox(g, Vector3(0.98, 0.06, 0.05), Vector3(0, 0.68, 0), Color(0.5, 0.28, 0.12))
	_mbox(g, Vector3(0.98, 0.06, 0.05), Vector3(0, -0.68, 0), Color(0.5, 0.28, 0.12))
	# 美人 / the beauty（贴在 +Z 面 / flattened on the +Z face）
	_msph(g, 0.155, Vector3(0, 0.16, 0.028), Color(0.96, 0.86, 0.76), Vector3(1.0, 1.18, 0.22))   # 脸 / face
	_msph(g, 0.17, Vector3(0, 0.31, 0.005), Color(0.1, 0.08, 0.07), Vector3(1.05, 0.72, 0.4))     # 云鬓 / hair
	_msph(g, 0.05, Vector3(-0.14, 0.4, 0.01), Color(0.1, 0.08, 0.07), Vector3(1, 1, 0.4))         # 左髻 / left bun
	_msph(g, 0.05, Vector3(0.14, 0.4, 0.01), Color(0.1, 0.08, 0.07), Vector3(1, 1, 0.4))          # 右髻 / right bun
	_msph(g, 0.016, Vector3(-0.055, 0.19, 0.05), Color(0.05, 0.03, 0.02), Vector3(1, 0.6, 0.4))   # 左眼 / left eye
	_msph(g, 0.016, Vector3(0.055, 0.19, 0.05), Color(0.05, 0.03, 0.02), Vector3(1, 0.6, 0.4))    # 右眼 / right eye
	_mbox(g, Vector3(0.05, 0.008, 0.01), Vector3(-0.055, 0.235, 0.055), Color(0.08, 0.05, 0.04))  # 左眉 / left brow
	_mbox(g, Vector3(0.05, 0.008, 0.01), Vector3(0.055, 0.235, 0.055), Color(0.08, 0.05, 0.04))   # 右眉 / right brow
	_msph(g, 0.012, Vector3(0, 0.115, 0.055), Color(0.75, 0.2, 0.18), Vector3(1.3, 0.5, 0.3))     # 红唇 / lips
	_msph(g, 0.03, Vector3(-0.09, 0.14, 0.045), Color(0.9, 0.45, 0.4), Vector3(1, 0.55, 0.2))     # 腮红 / blush L
	_msph(g, 0.03, Vector3(0.09, 0.14, 0.045), Color(0.9, 0.45, 0.4), Vector3(1, 0.55, 0.2))      # 腮红 / blush R
	_mbox(g, Vector3(0.5, 0.34, 0.015), Vector3(0, -0.22, 0.02), Color(0.55, 0.16, 0.3))          # 罗裙 / robe
	_mbox(g, Vector3(0.14, 0.3, 0.018), Vector3(0, -0.24, 0.03), Color(0.72, 0.3, 0.45))          # 衣带 / sash
	_msph(g, 0.06, Vector3(-0.26, -0.12, 0.03), Color(0.96, 0.86, 0.76), Vector3(0.8, 1.0, 0.3))  # 纤手 / hand
	return g

func _make_easel(p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：画架三脚+横托 / wooden tripod easel
	## English: wooden tripod easel
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mcyl(g, 0.03, 0.035, 1.7, Vector3(0, 0.85, 0), Color(0.42, 0.28, 0.14), Vector3(8, 0, 0))
	_mcyl(g, 0.025, 0.03, 1.6, Vector3(-0.35, 0.78, 0.22), Color(0.42, 0.28, 0.14), Vector3(-14, 18, 0))
	_mcyl(g, 0.025, 0.03, 1.6, Vector3(0.35, 0.78, 0.22), Color(0.42, 0.28, 0.14), Vector3(-14, -18, 0))
	_mbox(g, Vector3(0.7, 0.05, 0.05), Vector3(0, 0.62, 0.18), Color(0.45, 0.3, 0.15))             # 托画横木 / canvas ledge
	_make_painting(g, Vector3(0, 1.32, 0.14), 0.0, 1.0)

func _make_burner(p: Node, pos: Vector3) -> void:
	## 中文：青铜熏香炉——三足+炉身+炭火微光+炉烟+点光
	## English: bronze incense burner with ember glow & smoke
	var g := Node3D.new()
	g.position = pos
	p.add_child(g)
	for i: int in range(3):
		var a := deg_to_rad(120.0 * i + 30.0)
		_mcyl(g, 0.02, 0.025, 0.34, Vector3(cos(a) * 0.16, 0.15, sin(a) * 0.16), Color(0.5, 0.38, 0.2), Vector3(18, 0, 0), 0.7, 0.35)
	_mcyl(g, 0.14, 0.09, 0.16, Vector3(0, 0.38, 0), Color(0.55, 0.42, 0.22), Vector3.ZERO, 0.8, 0.3)  # 炉身 / bowl
	_msph(g, 0.05, Vector3(0, 0.44, 0), Color(1.0, 0.5, 0.15), Vector3.ONE, true)                      # 炭火 / ember
	_mlight(g, Vector3(0, 0.6, 0), Color(1.0, 0.65, 0.3), 1.1, 3.5)                                    # 炉光 / glow light
	var smoke := IncenseSmoke.new()
	g.add_child(smoke)

func _make_mirror(p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：铜镜——镜面圆盘+支架
	## English: bronze mirror with stand
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mcyl(g, 0.3, 0.3, 0.03, Vector3(0, 1.0, 0), Color(0.72, 0.58, 0.28), Vector3(90, 0, 0), 0.9, 0.25)
	_mcyl(g, 0.02, 0.02, 0.9, Vector3(0, 0.45, -0.08), Color(0.4, 0.3, 0.15), Vector3(-12, 0, 0))
	_mbox(g, Vector3(0.4, 0.05, 0.2), Vector3(0, 0.02, -0.08), Color(0.35, 0.25, 0.12))

func _make_tent_interior() -> void:
	## 中文：大帐内景——环形帐壁（前留门缝）、地毯、顶帐、暖光、四壁挂画
	## English: tent interior — ring wall with door gap, carpet, ceiling, warm light, wall paintings
	_ambient(world, Color(0.4, 0.32, 0.26), 0.85)
	var wall_col := Color(0.55, 0.42, 0.28)
	# 中文：帐篷半径加大到 4.6m，容纳中景相机（全身镜头）不穿帐壁
	# English: tent radius enlarged to 4.6m so medium-shot cameras fit inside
	var r := 4.6
	# 地毯 / carpet
	_mcyl(world, r, r, 0.05, Vector3(0, 0.025, 0), Color(0.52, 0.17, 0.15), Vector3.ZERO, 0.0, 0.95)
	# 环形帐壁（缺口朝 +Z 门）/ wall ring with a door gap facing +Z
	for i: int in range(12):
		var a := 105.0 + i * 25.0   # 度 / degrees；缺口 45°~105° / gap 45°~105°
		var rad := deg_to_rad(a)
		var pos := Vector3(cos(rad) * r, 1.35, sin(rad) * r)
		var seg := _mbox(world, Vector3(2.1, 2.7, 0.08), pos, wall_col, Vector3(0, 270.0 - a, 0), 0.0, 0.95)
		seg.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		# 内壁挂画（每三段一幅）/ hanging painting every third segment
		if i % 3 == 1:
			var pp := Vector3(cos(rad) * (r - 0.16), 1.5, sin(rad) * (r - 0.16))
			_make_painting(world, pp, 270.0 - a, 0.62)
	# 顶帐 / ceiling cone（双面可见 / double-sided）
	var top := _mcyl(world, 0.2, r, 1.3, Vector3(0, 3.3, 0), Color(0.48, 0.36, 0.24), Vector3.ZERO, 0.0, 0.95)
	top.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mcyl(world, 0.05, 0.06, 3.4, Vector3(0, 1.7, 0), Color(0.4, 0.28, 0.14))   # 中柱 / center pole
	_mlight(world, Vector3(0, 2.5, 0), Color(1.0, 0.8, 0.55), 2.4, 9.0)          # 帐内主光 / main warm light
	# 香炉与铜镜 / burner & mirror
	_make_burner(world, Vector3(-1.7, 0, -0.7))
	_make_mirror(world, Vector3(-2.1, 0, 1.2), 140.0)

func _make_big_tent(pos: Vector3) -> void:
	## 中文：大帐外景——锥顶+暖光门帘+帐顶香烟+旌旗
	## English: tent exterior — cone top, glowing doorway, smoke, banner
	var g := Node3D.new()
	g.position = pos
	world.add_child(g)
	_mcyl(g, 0.3, 2.7, 2.8, Vector3(0, 1.4, 0), Color(0.5, 0.38, 0.24), Vector3.ZERO, 0.0, 0.95)
	_mbox(g, Vector3(1.0, 1.5, 0.1), Vector3(0, 0.75, 2.62), Color(1.0, 0.72, 0.35))   # 门帘透光 / glowing doorway
	_mlight(g, Vector3(0, 1.4, 3.0), Color(1.0, 0.7, 0.35), 2.0, 7.0)
	_mcyl(g, 0.02, 0.02, 2.2, Vector3(0, 4.0, 0), Color(0.3, 0.2, 0.1))               # 旗杆 / flag pole
	_mbox(g, Vector3(1.1, 0.6, 0.03), Vector3(0.58, 4.9, 0), Color(0.7, 0.15, 0.12))  # 大旗 / banner
	var smoke := IncenseSmoke.new()
	smoke.position = Vector3(0, 2.7, 0)
	smoke.scale = Vector3(1.6, 1.6, 1.6)
	g.add_child(smoke)

## ============================================================
## 第 1 场：三兄弟近景正反打 / Scene 0: trio close-up coverage
## ============================================================

func _build_s0() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false   # 中文：关闭贴地雾球——近景相机不能被雾罩住 / English: disable ground mist for close-ups
	world.add_child(sky)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	# 三兄弟立于辕门（呈弧形面向镜头）/ trio at the gate, arced toward camera
	_spawn(A_ZF, "zf", Vector3(0, 0, 9), 180.0)
	_spawn(A_LB, "lb", Vector3(-1.7, 0, 9.7), 168.0)
	_spawn(A_GY, "gy", Vector3(1.7, 0, 9.7), 192.0)
	actors["zf"].play_action("idle")
	actors["lb"].play_action("idle")
	actors["gy"].play_action("idle")
	actors["lb"].set_expression("think")
	# 开场即刘备全身中景 / open on Liu Bei's full-figure medium shot
	_cut(Vector3(-1.7, 1.55, 5.4), Vector3(-1.7, 1.0, 9.7))

func _upd_s0() -> void:
	## 刘备全身中景→关羽全身中景→张飞中景推近（叙事正反打，全身可见）
	## Liu Bei full shot → Guan Yu full shot → Zhang Fei medium push-in
	var tl := t - 0.0
	if tl < 4.5:
		# 刘备全身中景（沉吟）/ Liu Bei full-figure shot (pondering)
		_cam(Vector3(-1.7, 1.55, 5.4), Vector3(-1.7, 1.0, 9.7))
		if _once("s0_lb_talk"):
			actors["lb"].start_talking()
		if tl > 3.6:
			actors["lb"].stop_talking()
			actors["lb"].set_expression("neutral")
	elif tl < 8.5:
		# 关羽全身中景（捋髯微点头）/ Guan Yu full-figure shot (stroking beard)
		_cam(Vector3(1.7, 1.55, 5.4), Vector3(1.7, 1.05, 9.7))
		if _once("s0_gy"):
			actors["gy"].set_expression("think")
			actors["gy"].start_talking()
		if tl > 7.8:
			actors["gy"].stop_talking()
	else:
		# 张飞中景缓慢推近 + 遥指 / medium push-in on Zhang Fei + pointing
		var k: float = clampf((tl - 8.5) / 4.5, 0.0, 1.0)
		# 中文：推近全程保持七分身 / push-in keeps 3/4 body framing
		_cam(Vector3(0, 1.5, lerpf(5.6, 6.3, k)), Vector3(0, 1.15, 9.0))
		if tl > 9.2 and _once("s0_point"):
			actors["zf"].play_action("point")   # 张飞遥指远方 / pointing afar
		if tl > 11.5 and _once("s0_zf_face"):
			actors["zf"].set_expression("determined")

## ============================================================
## 第 2 场：探子夜潜 / Scene 1: spy sneaking at night
## ============================================================

func _build_s1() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false   # 中文：关闭贴地雾球——近景相机不能被雾罩住 / English: disable ground mist for close-ups
	world.add_child(sky)
	var moon: Variant = A_MOON.new()
	moon.mode = "moon"
	moon.position = Vector3(-20, 28, -60)
	world.add_child(moon)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	_make_big_tent(Vector3(0, 0, 2))
	_spawn(A_SPY, "spy", Vector3(1.5, 0, 16), 180.0, false)
	actors["spy"].play_action("walk")
	actors["spy"].set_expression("think")
	_cut(Vector3(1.5, 1.5, 20), Vector3(1.5, 1.3, 14))

func _upd_s1() -> void:
	## 贴身侧前近景→侧面面部特写→窥视特写（全程近景叙事）
	## Tight frontal CU → side face CU → peeking CU (close-up coverage throughout)
	var tl := t - SCENE_DUR * 1.0
	var k: float = clampf(tl / 12.0, 0.0, 1.0)
	actors["spy"].position.z = lerpf(16.0, 6.2, k)
	actors["spy"].position.x = lerpf(1.5, 1.1, k)
	var sp: Vector3 = actors["spy"].position
	if tl < 5.5:
		# 侧前全身中景（猫腰潜行）/ frontal full-figure shot (sneaking)
		_cam(sp + Vector3(1.3, 1.45, 3.2), sp + Vector3(-0.1, 0.95, 0))
		if _once("s1_think"):
			actors["spy"].set_expression("think")
	elif tl < 10.0:
		# 侧面七分身（警惕张望）/ side 3/4-body shot (wary)
		_cam(sp + Vector3(2.2, 1.4, 1.2), sp + Vector3(0.05, 1.0, 0))
		if _once("s1_wary"):
			actors["spy"].set_expression("surprised")
	else:
		# 窥视中景 / peeking medium shot
		_cam(Vector3(1.6, 1.5, 6.5), Vector3(0.3, 1.05, 3.0))
		if _once("s1_dodge"):
			actors["spy"].play_action("dodge")

## ============================================================
## 第 3 场：帐内揭秘（画美人）/ Scene 2: tent interior revelation
## ============================================================

func _build_s2() -> void:
	_make_tent_interior()
	_make_easel(world, Vector3(0, 0, -1.9), 0.0)
	# 张飞持笔作画（不佩兵器）/ Zhang Fei painting (unarmed)
	_spawn(A_ZF, "zf", Vector3(1.25, 0, -0.9), -55.0, false)
	actors["zf"].play_action("point")     # 持笔姿势 / brush-holding pose
	actors["zf"].set_expression("think")
	_cut(Vector3(0, 1.45, -0.7), Vector3(0, 1.25, -1.9))   # 画卷特写 / painting close-up

func _upd_s2() -> void:
	## 画卷特写→张飞面部特写→拉出中景 / painting close-up → face → pull back
	var tl := t - SCENE_DUR * 2.0
	if tl < 5.0:
		# 画卷特写（缓慢横移）/ slow pan across the painting
		_cam(Vector3(lerpf(-0.3, 0.3, tl / 5.0), 1.42, -0.85), Vector3(0, 1.2, -1.9))
		if tl > 3.5 and _once("s2_glint"):
			_fx(FX_HIT, Vector3(0.1, 1.6, -1.7))   # 笔尖星芒 / brush glint
	elif tl < 9.5:
		# 张飞七分身中景（作画哼曲）/ Zhang Fei 3/4-body medium shot (painting & humming)
		_cam(Vector3(2.7, 1.55, 1.5), Vector3(1.25, 1.15, -0.9))
		if _once("s2_talk"):
			actors["zf"].set_expression("happy")
			actors["zf"].start_talking()   # 哼小曲 / humming while painting
	else:
		# 拉出全景（画架+香炉+张飞全身）/ pull back to full shot
		var k: float = clampf((tl - 9.5) / 3.5, 0.0, 1.0)
		var pos := Vector3(lerpf(2.7, 0.2, k), lerpf(1.55, 1.7, k), lerpf(1.5, 4.0, k))
		_cam(pos, Vector3(0.5, 1.05, -1.2))
		if _once("s2_stop"):
			actors["zf"].stop_talking()

## ============================================================
## 第 4 场：刘备闯帐 / Scene 3: Liu Bei bursts in
## ============================================================

func _build_s3() -> void:
	_make_tent_interior()
	_make_easel(world, Vector3(0, 0, -1.9), 0.0)
	_spawn(A_ZF, "zf", Vector3(1.25, 0, -0.9), -55.0, false)
	actors["zf"].play_action("point")
	actors["zf"].set_expression("think")
	# 刘备自门口入 / Liu Bei entering from the door
	_spawn(A_LB, "lb", Vector3(0.4, 0, 3.4), 180.0)
	actors["lb"].play_action("walk")
	_cut(Vector3(-1.8, 1.55, 4.2), Vector3(0.5, 1.0, 0.3))

func _upd_s3() -> void:
	## 双人全景→正反打中景→张飞大笑中景（全身可见）
	## Two-shot full → shot/reverse medium → laughing medium
	var tl := t - SCENE_DUR * 3.0
	# 刘备走位 / Liu Bei's approach
	if tl < 1.6:
		actors["lb"].position.z = lerpf(3.4, 1.5, clampf(tl / 1.6, 0.0, 1.0))
	else:
		actors["lb"].play_action("idle")
	# 被熏香呛退（烟雾爆开）/ blasted back by incense (smoke burst)
	if tl >= 1.6 and _once("s3_puff"):
		actors["lb"].play_action("hit")
		actors["lb"].set_expression("surprised")
		actors["lb"].start_talking()
		_fx(FX_PUFF, Vector3(0.2, 1.4, 2.8))
		shake = 0.3   # 熏香冲击轻震屏 / light shake from the incense blast
	if tl < 5.5:
		# 双人全景（过肩）/ two-shot full framing
		_cam(Vector3(-1.8, 1.55, 4.2), Vector3(0.5, 1.0, 0.3))
	elif tl < 9.0:
		# 刘备七分身（质问）/ Liu Bei 3/4-body shot (questioning)
		_cam(Vector3(1.9, 1.5, 3.7), Vector3(0.4, 1.1, 1.5))
		if tl > 7.5:
			actors["lb"].stop_talking()
			actors["lb"].set_expression("contempt")
	else:
		# 张飞大笑七分身 / Zhang Fei laughing 3/4-body shot
		_cam(Vector3(3.0, 1.55, 1.6), Vector3(1.25, 1.15, -0.9))
		if _once("s3_laugh"):
			actors["zf"].play_action("laugh")
			actors["zf"].start_talking()

## ============================================================
## 第 5 场：曹操大笑不信 / Scene 4: Cao Cao laughs it off
## ============================================================

func _build_s4() -> void:
	var hall: Variant = A_HALL.new()
	hall.position = Vector3(0, 0, 0)
	world.add_child(hall)
	_ambient(world, Color(0.5, 0.4, 0.3), 1.0)
	_spawn(A_CC, "cc", Vector3(0, 0, -4.5), 0.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("contempt")
	# 探子跪报 / the spy kneeling to report
	_spawn(A_SPY, "spy", Vector3(0, 0, 1.0), 0.0, false)
	actors["spy"].play_action("bow")
	actors["spy"].set_expression("pain")
	actors["spy"].start_talking()
	# 开场即探子跪报中景 / open on the kneeling spy's medium shot
	_cut(Vector3(1.5, 1.4, 4.0), Vector3(0.1, 0.95, 1.0))

func _upd_s4() -> void:
	## 探子跪报中景→曹操大笑中景（轻环）→起疑中景推近（全身可见）
	## Kneeling spy medium → laughing Cao Cao medium (slight orbit) → suspicious push-in
	var tl := t - SCENE_DUR * 4.0
	if tl < 4.5:
		# 探子跪报中景 / kneeling spy medium shot
		_cam(Vector3(1.5, 1.4, 4.0), Vector3(0.1, 0.95, 1.0))
		if tl > 3.8:
			actors["spy"].stop_talking()
			actors["spy"].set_expression("neutral")
	elif tl < 9.5:
		# 曹操大笑中景（小弧度环移）/ laughing Cao Cao medium (slight arc)
		if _once("s4_laugh"):
			actors["cc"].play_action("laugh")
			actors["cc"].start_talking()
		var a := 0.35 + (tl - 4.5) * 0.12
		var cc: Vector3 = actors["cc"].position
		_cam(cc + Vector3(sin(a) * 3.2, 1.6, cos(a) * 3.2 + 0.6), cc + Vector3(0, 1.15, 0))
	else:
		# 起疑中景缓慢推近 / suspicious medium push-in
		if _once("s4_think"):
			actors["cc"].play_action("idle")
			actors["cc"].stop_talking()
			actors["cc"].set_expression("think")   # 笑着笑着起疑 / suddenly suspicious
		var k: float = clampf((tl - 9.5) / 3.5, 0.0, 1.0)
		var cc2: Vector3 = actors["cc"].position
		# 中文：推近终点保持七分身 / push-in stops at 3/4 body framing
		_cam(cc2 + Vector3(0.6, lerpf(1.6, 1.55, k), lerpf(3.4, 2.7, k)), cc2 + Vector3(0, 1.2, 0))

## ============================================================
## 第 6 场：曹操夜探大营 / Scene 5: Cao Cao sneaks in at night
## ============================================================

func _build_s5() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false   # 中文：关闭贴地雾球——近景相机不能被雾罩住 / English: disable ground mist for close-ups
	world.add_child(sky)
	var moon: Variant = A_MOON.new()
	moon.mode = "moon"
	moon.position = Vector3(-20, 28, -60)
	world.add_child(moon)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	_make_big_tent(Vector3(0, 0, 2))
	_spawn(A_CC, "cc", Vector3(-1.4, 0, 15), 180.0, false)
	actors["cc"].play_action("walk")
	actors["cc"].set_expression("determined")
	_cut(Vector3(-1.4, 1.6, 19), Vector3(-1.4, 1.4, 13))

func _upd_s5() -> void:
	## 贴身跟拍潜行→躲闪→过肩仰拍明月→潜至帐前近景（全近景）
	## Tight follow → dodge → over-shoulder moon tilt → CU at the tent
	var tl := t - SCENE_DUR * 5.0
	var k: float = clampf(tl / 12.5, 0.0, 1.0)
	actors["cc"].position.z = lerpf(15.0, 5.0, k)
	actors["cc"].position.x = lerpf(-1.4, -0.6, k)
	var cc: Vector3 = actors["cc"].position
	if tl < 6.5:
		# 侧面全身跟拍 / side full-figure follow
		_cam(cc + Vector3(-2.0, 1.55, 2.4), cc + Vector3(0.05, 1.05, 0))
		if tl > 4.5 and _once("s5_dodge"):
			actors["cc"].play_action("dodge")   # 避开巡哨 / ducking the patrol
	elif tl < 9.5:
		# 过肩仰拍明月（曹操侧脸前景）/ over-shoulder tilt up to the moon
		_cam(cc + Vector3(0.75, 1.55, 0.9), Vector3(-8, 18, -40))
		actors["cc"].play_action("idle")
		actors["cc"].look_at_dir(-25.0)
	else:
		# 潜至帐前中景（全身）/ medium shot sneaking up to the tent (full figure)
		_cam(cc + Vector3(-1.3, 1.5, 2.9), cc + Vector3(0.15, 1.05, 0.6))
		actors["cc"].play_action("walk")
		actors["cc"].set_expression("think")

## ============================================================
## 第 7 场：帐内看画被擒 / Scene 6: caught admiring the paintings
## ============================================================

func _build_s6() -> void:
	_make_tent_interior()
	_make_easel(world, Vector3(0, 0, -1.9), 0.0)
	# 曹操赏画 / Cao Cao admiring paintings
	_spawn(A_CC, "cc", Vector3(-1.0, 0, -0.7), 235.0, false)
	actors["cc"].play_action("point")
	actors["cc"].set_expression("surprised")
	# 张飞先藏于门外（后段现身）/ Zhang Fei hidden at the door, appears later
	_spawn(A_ZF, "zf", Vector3(0, 0, 3.2), 180.0, false)
	actors["zf"].visible = false
	_cut(Vector3(0.6, 1.55, 2.8), Vector3(-0.5, 1.1, -0.75))

func _upd_s6() -> void:
	## 曹操赏画中景→张飞破门擒拿（推近+震屏+火花）→怒目中景（全身可见）
	## Cao admiring medium → Zhang Fei grabs him (push + shake + sparks) → furious medium
	var tl := t - SCENE_DUR * 6.0
	if tl < 5.5:
		# 曹操赏画中景（缓慢左移横扫壁画）/ Cao admiring medium (slow pan along paintings)
		_cam(Vector3(lerpf(0.9, 0.2, clampf(tl / 5.5, 0.0, 1.0)), 1.55, 2.9),
			Vector3(lerpf(-0.1, -0.8, clampf(tl / 5.5, 0.0, 1.0)), 1.15, -0.85))
		if tl > 1.0 and _once("s6_talk"):
			actors["cc"].start_talking()   # 赞叹 / admiring
	elif tl < 6.4:
		# 张飞现身冲入 / Zhang Fei bursts in
		actors["zf"].visible = true
		actors["zf"].play_action("run")
		actors["zf"].position.z = lerpf(3.2, 0.7, clampf((tl - 5.5) / 0.9, 0.0, 1.0))
		_cam(Vector3(0.9, 1.55, 3.6), Vector3(0.3, 1.05, 0.2))
	elif tl < 7.0:
		# 擒拿瞬间 / the grab
		if _once("s6_grab"):
			actors["zf"].play_action("attack_heavy", 1.3)
			actors["zf"].set_expression("angry")
			actors["cc"].stop_talking()
			actors["cc"].play_action("hit")
			actors["cc"].set_expression("pain")
			_fx(FX_CLASH, Vector3(-0.4, 1.5, -0.5))
			_fx(FX_HIT, Vector3(-0.6, 1.6, -0.6))
			shake = 0.55
		_cam(Vector3(1.8, 1.55, 3.2), Vector3(-0.3, 1.1, -0.4))
	else:
		# 张飞怒目中景（七分身）/ furious 3/4-body medium
		_cam(Vector3(2.4, 1.6, 2.6), Vector3(0.35, 1.2, 0.1))
		if _once("s6_roar"):
			actors["zf"].start_talking()
		if tl > 10.0 and _once("s6_sad"):
			actors["cc"].play_action("idle")
			actors["cc"].set_expression("sad")
			actors["cc"].start_talking()   # 求饶 / begging

## ============================================================
## 第 8 场：凯旋游营 / Scene 7: victory parade
## ============================================================

func _build_s7() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false   # 中文：关闭贴地雾球 / English: disable ground mist
	world.add_child(sky)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -70)
	world.add_child(mtn)
	# 张飞骑马押曹操 / Zhang Fei riding, escorting the captive
	var horse: Variant = A_HORSE.new()
	horse.position = Vector3(0, 0, -3.0)
	world.add_child(horse)
	horse.play_gait("walk")
	actors["horse"] = horse
	# 中文：张飞直接创建并挂到马背骑手挂点（不经过 _spawn，避免重复父节点）
	# English: create Zhang Fei directly onto the horse's rider anchor
	#          (bypassing _spawn to avoid double parenting)
	var zf: Variant = A_ZF.new()
	zf.set_ride(true)
	horse.rider_anchor.add_child(zf)
	actors["zf"] = zf
	# 被擒曹操垂头前行 / captured Cao Cao trudging ahead
	_spawn(A_CC, "cc", Vector3(0, 0, 0.6), 0.0, false)
	actors["cc"].set_expression("sad")
	actors["cc"].play_action("walk")
	# 刘关两侧压阵 / Liu Bei & Guan Yu flanking
	_spawn(A_LB, "lb", Vector3(-2.3, 0, -0.5), 0.0)
	_spawn(A_GY, "gy", Vector3(2.3, 0, -0.5), 0.0)
	# 蜀兵夹道欢呼 / cheering Shu soldiers
	for i: int in range(4):
		var x := -3.0 + i * 2.0
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 3.6), 180.0)
		s.play_action("cheer")
	# 背景军阵 / background formation
	var army: Variant = A_ARMY.new()
	army.faction = 0
	army.marching = false
	army.position = Vector3(0, 0, -24)
	world.add_child(army)
	_cut(Vector3(3.4, 1.7, -1.4), Vector3(0, 1.3, -2.2))

func _upd_s7() -> void:
	## 马队侧面全景→被押曹操中景→环绕→张飞大笑中景（金光+气场，人马全身可见）
	## Side full tracking → captive Cao Cao medium → orbit → laughing medium (gold & aura)
	var tl := t - SCENE_DUR * 7.0
	var k: float = clampf(tl / 13.0, 0.0, 1.0)
	# 队伍缓缓前行 / parade slowly advancing
	actors["horse"].position.z = lerpf(-3.0, 1.0, k)
	actors["cc"].position.z = actors["horse"].position.z + 2.8
	actors["cc"].position.x = 0.0
	actors["lb"].position.z = actors["horse"].position.z + 1.0
	actors["gy"].position.z = actors["horse"].position.z + 1.0
	var hp: Vector3 = actors["horse"].position
	var ccp: Vector3 = actors["cc"].position
	if tl < 4.5:
		# 马队侧面全景跟拍（张飞骑马全身）/ side full-figure tracking (Zhang Fei on horseback)
		_cam(hp + Vector3(3.5, 1.7, -1.3), hp + Vector3(0, 1.3, 0.1))
		actors["lb"].play_action("walk")
		actors["gy"].play_action("walk")
	elif tl < 8.0:
		# 被押曹操中景（垂头丧气）/ captive Cao Cao medium (dejected)
		if _once("s7_cheer"):
			actors["lb"].play_action("cheer")
			actors["gy"].play_action("cheer")
			actors["cc"].play_action("idle")
			actors["cc"].set_expression("sad")
		_cam(ccp + Vector3(2.6, 1.5, 1.9), ccp + Vector3(0, 1.0, 0))
	elif tl < 10.2:
		# 环绕马队 / orbit around the parade
		var a := 0.5 + (tl - 8.0) * 0.55
		_cam(hp + Vector3(cos(a) * 4.8, 2.0, sin(a) * 4.8), hp + Vector3(0, 1.2, 0))
		if tl > 8.6 and _once("s7_fx"):
			_fx(FX_GOLD, Vector3(0, 0.8, hp.z))
			_fx(FX_PUFF, Vector3(0, 1.2, hp.z + 1.5))
	else:
		# 张飞大笑中景（马上全身）/ Zhang Fei's laughing medium (full figure on horse)
		_cam(hp + Vector3(2.8, 2.1, 3.4), hp + Vector3(0, 1.5, 0))
		if _once("s7_laugh"):
			actors["zf"].play_action("laugh")
			actors["zf"].start_talking()
			_fx(FX_AURA, hp + Vector3(0, 0.9, 0))
