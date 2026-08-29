extends Node3D
## ============================================================
## 《三英战吕布之兵器大赏》电影时间线 / Cinematic timeline
## 中文：10 场 × 12 秒 = 120 秒。爆笑三国：虎牢关吕布叫阵，
##      袁绍不议打仗先开"兵器博览会"；三英轮番大战吕布，
##      兵器火花四溅；袁绍高台打分，吕布败走。
##      重点：方天画戟/蛇矛/偃月刀/双股剑逐一特写展示，
##      战斗场面大量特效（火花/冲击波/刀光/箭雨/雷电/尘暴）。
## English: 10 scenes × 12 s = 120 s. Hilarious Three Kingdoms parody:
##          Lü Bu challenges at Hulao Pass but Yuan Shao opens a weapon
##          expo first; the three brothers duel Lü Bu with sparks flying;
##          Yuan Shao scores the weapons. Highlights: dedicated weapon
##          close-ups (halberd / serpent spear / crescent blade / twin
##          swords) and FX-heavy battle scenes.
## ============================================================

## ---------- 素材 / Assets（渲染管线已全部导出到 res://assets/）----------
const A_SKY := preload("res://assets/scene_sky_env.gd")          # 天空 / sky
const A_WALL := preload("res://assets/scene_city_wall.gd")       # 虎牢关城墙 / city wall
const A_HALL := preload("res://assets/scene_palace_hall.gd")     # 殿堂 / palace hall
const A_GRASS := preload("res://assets/scene_grassland.gd")      # 草原战场 / grassland
const A_MTN := preload("res://assets/scene_mountain_range.gd")   # 山川 / mountains
const A_ARMY := preload("res://assets/army_formation.gd")        # 军阵 / formation
const A_LVBU := preload("res://assets/char_lvbu.gd")             # 吕布 / Lü Bu
const A_ZF := preload("res://assets/char_zhangfei.gd")           # 张飞 / Zhang Fei
const A_GY := preload("res://assets/char_guanyu.gd")             # 关羽 / Guan Yu
const A_LB := preload("res://assets/char_liubei.gd")             # 刘备 / Liu Bei
const A_CC := preload("res://assets/char_caocao.gd")             # 曹操 / Cao Cao
const A_YS := preload("res://assets/char_yuanshao.gd")           # 袁绍 / Yuan Shao
const A_WEI := preload("res://assets/soldier_wei.gd")            # 魏兵（吕布军）/ Wei soldier
const A_SHU := preload("res://assets/soldier_shu.gd")            # 蜀兵（联军）/ Shu soldier
const A_HORSE := preload("res://assets/animal_horse.gd")         # 战马 / warhorse
const W_HALBERD := preload("res://assets/wp_fangtian_halberd.gd")# 方天画戟 / halberd
const W_SPEAR := preload("res://assets/wp_serpent_spear.gd")     # 丈八蛇矛 / serpent spear
const W_GUA := preload("res://assets/wp_guandao.gd")             # 青龙偃月刀 / crescent blade
const W_DUAL := preload("res://assets/wp_dual_swords.gd")        # 双股剑 / twin swords
const FX_CLASH := preload("res://assets/fx_clash_spark.gd")      # 火花 / clash spark
const FX_HIT := preload("res://assets/fx_hit_burst.gd")          # 星芒 / hit burst
const FX_AURA := preload("res://assets/fx_aura_force.gd")        # 气场 / aura
const FX_GOLD := preload("res://assets/fx_golden_light.gd")      # 金光 / golden light
const FX_SLASH := preload("res://assets/fx_slash_arc.gd")        # 刀光 / slash arc
const FX_DUEL := preload("res://assets/fx_duel_shockwave.gd")    # 单挑冲击波 / duel shockwave
const FX_ARROWS := preload("res://assets/fx_arrow_rain.gd")      # 箭雨 / arrow rain
const FX_DUST := preload("res://assets/fx_horse_dust.gd")        # 铁骑尘暴 / cavalry dust
const FX_CHARGE := preload("res://assets/fx_charge_dust.gd")     # 冲锋尘带 / charging dust
const FX_BOLT := preload("res://assets/fx_lightning_strike.gd")  # 雷电 / lightning
const FX_PUFF := preload("res://assets/fx_transform_puff.gd")    # 烟雾 / smoke puff

## 中文：分场时长数组（4 场打斗加长到 16s，总长 136s——规则：时长不凑整数）
## English: per-scene durations (4 fight scenes extended to 16 s, total 136 s)
const SCENE_DURS := [12.0, 12.0, 12.0, 12.0, 16.0, 16.0, 16.0, 16.0, 12.0, 12.0]
var scene_start := 0.0     # 当前场起始时刻 / start time of the current scene

## ---------- 状态 / State ----------
var t := 0.0                # 全局时钟 / global clock
var scene_idx := -1         # 当前场 / current scene index
var transitioning := false  # 转场中 / transitioning flag
var ended := false          # 片尾黑幕已触发 / ending fade triggered
var cam: Camera3D
var veil: ColorRect         # 转场黑幕 / blackout veil
var world: Node3D           # 当前场景根（转场时整体替换）/ current scene root
var actors := {}            # 角色登记表 / actor registry
var props := {}             # 道具登记表 / prop registry
var fired := {}             # 单次触发标记 / one-shot trigger flags
var shake := 0.0            # 震屏强度 / camera shake amplitude

func _total() -> float:
	## 总时长 = 各场之和 / total = sum of scene durations
	var acc := 0.0
	for d in SCENE_DURS:
		acc += d
	return acc

func _scene_at(time: float) -> int:
	## 按累计时长定位当前场 / locate the current scene by cumulative time
	var acc := 0.0
	for i in range(SCENE_DURS.size()):
		acc += SCENE_DURS[i]
		if time < acc:
			return i
	return SCENE_DURS.size() - 1

## ============================================================
## 生命周期 / Lifecycle
## ============================================================

func _ready() -> void:
	# 相机 / camera
	# 中文：fov=38 长焦压缩——近景/特写叙事电影感，主体突出
	# English: fov=38 telephoto compression — narrative close-up look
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
	var idx := _scene_at(t)
	if idx != scene_idx and not transitioning:
		_goto_scene(idx)
	# 片尾渐黑 / final fade to black
	if t >= _total() - 0.9 and not ended:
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
		8: _upd_s8()
		9: _upd_s9()

## ============================================================
## 转场 / Transitions
## ============================================================

func _goto_scene(idx: int) -> void:
	## 黑透换景再渐显 / fade out, swap scene, fade in
	scene_idx = idx
	scene_start = 0.0
	for i in range(idx):
		scene_start += SCENE_DURS[i]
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
	props.clear()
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
		8: _build_s8()
		9: _build_s9()
	_stable_lighting(world)

func _stable_lighting(p: Node) -> void:
	## 中文：关闭全场景动态阴影——Movie Maker 离屏渲染下，球体拼接的角色
	##      四肢自阴影会随动画剧烈闪烁（scene_sky_env 太阳默认 shadow_enabled=true）。
	##      关闭后画面亮度稳定，漫反射造型依然清晰。
	## English: disable all dynamic shadows — in offscreen Movie Maker rendering,
	##          self-shadowing on sphere-segment limbs flickers badly during
	##          animation (scene_sky_env sun defaults to shadow_enabled=true).
	##          Diffuse shapes still read clearly without shadows.
	for n in p.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l:
			l.shadow_enabled = false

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

func _display_weapon(res: GDScript, p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：把武器竖立陈列在兵器架上（原点在握把、+Y 指向刃尖）
	## English: stand a weapon upright on the display rack (origin at grip, +Y toward tip)
	var w: Variant = res.new()
	w.position = pos
	w.rotation_degrees = Vector3(0, rot_y, 0)
	p.add_child(w)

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
	## 暗色环境（殿堂内）/ dim ambient environment for interiors
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb
	env.ambient_light_energy = energy
	var we := WorldEnvironment.new()
	we.environment = env
	p.add_child(we)

## ---------- 道具 / Props ----------

func _make_weapon_rack(p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：兵器架——双立柱+横杆+底座，用于博览会陈列
	## English: weapon rack — twin posts + crossbar + base, for the expo display
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mbox(g, Vector3(2.6, 0.1, 0.5), Vector3(0, 0.05, 0), Color(0.4, 0.27, 0.13))
	_mcyl(g, 0.05, 0.06, 1.5, Vector3(-1.2, 0.75, 0), Color(0.42, 0.28, 0.14))
	_mcyl(g, 0.05, 0.06, 1.5, Vector3(1.2, 0.75, 0), Color(0.42, 0.28, 0.14))
	_mcyl(g, 0.035, 0.035, 2.5, Vector3(0, 1.2, 0), Color(0.45, 0.3, 0.15), Vector3(0, 0, 90))
	for sx in [-0.6, 0.0, 0.6]:
		_mcyl(g, 0.025, 0.025, 0.5, Vector3(sx, 0.3, -0.12), Color(0.36, 0.24, 0.12))

func _make_flag_pole(p: Node, pos: Vector3) -> void:
	## 中文：联军校旗杆（会被关羽一刀斩断）/ coalition flag pole (to be sliced)
	var g := Node3D.new()
	g.position = pos
	p.add_child(g)
	_mcyl(g, 0.035, 0.045, 4.2, Vector3(0, 2.1, 0), Color(0.45, 0.32, 0.16))
	_mbox(g, Vector3(1.1, 0.65, 0.03), Vector3(0.6, 3.8, 0), Color(0.72, 0.15, 0.12))
	props["flagpole"] = g

func _make_score_paddle(p: Node, pos: Vector3, col: Color) -> void:
	## 中文：打分牌——金边牌面+握杆 / judge's score paddle with gold rim
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = 185.0
	p.add_child(g)
	_mbox(g, Vector3(0.34, 0.44, 0.03), Vector3(0, 0, 0), col)
	_mbox(g, Vector3(0.38, 0.06, 0.04), Vector3(0, 0.22, 0), Color(0.85, 0.68, 0.25), Vector3.ZERO, 0.8, 0.35)
	_mbox(g, Vector3(0.38, 0.06, 0.04), Vector3(0, -0.22, 0), Color(0.85, 0.68, 0.25), Vector3.ZERO, 0.8, 0.35)
	_mcyl(g, 0.018, 0.018, 0.22, Vector3(0, -0.3, 0), Color(0.5, 0.35, 0.15))
	props["paddle_%d" % int(pos.x * 10.0)] = g

func _make_high_platform(p: Node, pos: Vector3) -> void:
	## 中文：点将高台——台体+台阶+围栏旗 / high judging platform with steps
	var g := Node3D.new()
	g.position = pos
	p.add_child(g)
	_mbox(g, Vector3(4.2, 1.1, 3.4), Vector3(0, 0.55, 0), Color(0.5, 0.34, 0.2))
	_mbox(g, Vector3(4.4, 0.08, 3.6), Vector3(0, 1.12, 0), Color(0.6, 0.42, 0.24))
	_mbox(g, Vector3(1.6, 0.5, 1.2), Vector3(0, 0.25, 2.2), Color(0.48, 0.32, 0.18))
	_mbox(g, Vector3(1.6, 0.24, 1.2), Vector3(0, 0.86, 1.2), Color(0.48, 0.32, 0.18))
	for sx in [-1.9, 1.9]:
		_mcyl(g, 0.03, 0.03, 2.6, Vector3(sx, 1.3, -1.5), Color(0.4, 0.28, 0.14))
		_mbox(g, Vector3(0.7, 0.45, 0.03), Vector3(sx, 2.4, -1.5), Color(0.72, 0.15, 0.12))

## ============================================================
## 第 1 场：吕布叫阵（画戟特写）/ Scene 0: Lü Bu challenges (halberd CU)
## ============================================================

func _build_s0() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false   # 中文：关贴地雾保近景通透 / disable ground mist for close-ups
	world.add_child(sky)
	var wall: Variant = A_WALL.new()
	wall.position = Vector3(0, 0, -22)
	world.add_child(wall)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -55)
	world.add_child(mtn)
	# 吕布骑赤兔叫阵（马直接创建，骑手挂 rider_anchor）/ Lü Bu on Red Hare
	var horse: Variant = A_HORSE.new()
	horse.red_hare = true
	horse.position = Vector3(0, 0, -5)
	world.add_child(horse)
	horse.play_gait("idle")
	actors["horse"] = horse
	var lb: Variant = A_LVBU.new()
	lb.set_ride(true)
	horse.rider_anchor.add_child(lb)   # 直接挂载，避免重复父节点 / direct mount
	lb.position = Vector3(0, -0.35, 0)   # 下移贴鞍，消除悬空感 / seat onto the saddle
	actors["lvbu"] = lb
	# 魏兵持戟分列 / armed Wei soldiers flanking
	for i: int in range(4):
		var x := -3.2 + i * 2.1
		var s: Variant = _spawn(A_WEI, "sol%d" % i, Vector3(x, 0, -8.5), 0.0)
		s.play_action("idle")
	_cut(Vector3(0.9, 2.35, -3.4), Vector3(0, 2.5, -5.0))   # 开场：戟尖特写 / open on the halberd tip

func _upd_s0() -> void:
	## 画戟特写→全身低角度仰拍→推近面部（兵器开场即主角）
	## Halberd CU → low-angle full figure → face push-in (weapon stars first)
	var tl := t - 0.0
	var lb: Vector3 = actors["lvbu"].position
	var hp: Vector3 = actors["horse"].position
	if tl < 4.2:
		# 方天画戟特写：人马戟全貌需 5.6m（FOV38 垂直视野=0.69×距离）
		# halberd CU: rider+horse+halberd is ~3 m tall → needs 5.6 m at fov 38
		_cam(Vector3(2.2, 2.2, 0.5), Vector3(0, 2.3, -5.0))
		if _once("s0_aura"):
			_fx(FX_AURA, hp + Vector3(0, 0.6, 0))
			actors["lvbu"].set_expression("determined")
		if tl > 1.6 and _once("s0_gold"):
			_fx(FX_GOLD, hp + Vector3(0, 1.2, -0.4))
	elif tl < 8.2:
		# 低角度全身仰拍（5.1m 保证人马完整）/ low-angle full at 5.1 m
		_cam(hp + Vector3(3.6, 1.6, 3.6), hp + Vector3(0, 1.7, 0))
		if _once("s0_talk"):
			actors["lvbu"].start_talking()
			actors["lvbu"].play_action("point")   # 挺戟指阵 / leveling the halberd
	else:
		# 面部推近（止于 3.9m，头与人戟完整）/ push-in stops at 3.9 m
		var k: float = clampf((tl - 8.2) / 3.8, 0.0, 1.0)
		_cam(Vector3(lerpf(2.2, 1.9, k), lerpf(2.2, 2.5, k), lerpf(0.0, -1.6, k)),
			lb + Vector3(0, 2.5, 0))
		if _once("s0_stop"):
			actors["lvbu"].stop_talking()
			actors["lvbu"].play_action("idle")

## ============================================================
## 第 2 场：大帐议事 / Scene 1: council in the hall
## ============================================================

func _build_s1() -> void:
	var hall: Variant = A_HALL.new()
	world.add_child(hall)
	_ambient(world, Color(0.5, 0.4, 0.3), 1.0)
	# 长案 / council table
	_mbox(world, Vector3(3.2, 0.08, 0.9), Vector3(0, 0.78, -1.5), Color(0.45, 0.3, 0.16))
	for sx in [-1.4, 1.4]:
		_mbox(world, Vector3(0.12, 0.78, 0.7), Vector3(sx, 0.39, -1.5), Color(0.4, 0.26, 0.14))
	_spawn(A_YS, "ys", Vector3(0, 0, -2.4), 0.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("determined")
	_spawn(A_CC, "cc", Vector3(1.7, 0, -0.6), -35.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("contempt")
	_cut(Vector3(-0.6, 1.5, -0.6), Vector3(0, 1.25, -2.4))

func _upd_s1() -> void:
	## 袁绍拍案中景→曹操扶额中景→双人全景（正反打）
	## Yuan slams table medium → Cao Cao facepalm medium → two-shot
	var tl := t - scene_start
	if tl < 4.5:
		# 袁绍拍案中景（3.9m 全身+案）/ Yuan medium at 3.9 m with table in frame
		_cam(Vector3(-0.6, 1.7, 1.4), Vector3(0, 1.25, -2.4))
		if _once("s1_talk"):
			actors["ys"].start_talking()
			actors["ys"].play_action("point")
		if tl > 3.6:
			actors["ys"].stop_talking()
			actors["ys"].play_action("idle")
	elif tl < 8.5:
		# 曹操扶额吐槽（3.6m）/ Cao Cao's exasperated retort at 3.6 m
		_cam(Vector3(1.7, 1.65, 3.0), Vector3(1.7, 1.2, -0.6))
		if _once("s1_cc"):
			actors["cc"].start_talking()
			actors["cc"].set_expression("think")
		if tl > 7.4:
			actors["cc"].stop_talking()
			actors["cc"].set_expression("contempt")
	else:
		# 双人全景（袁绍起身高呼）/ two-shot, Yuan rising to declare
		_cam(Vector3(0, 1.6, 2.6), Vector3(0.5, 1.15, -1.8))
		if _once("s1_ys2"):
			actors["ys"].start_talking()
			actors["ys"].play_action("cheer")
			actors["ys"].set_expression("happy")

## ============================================================
## 第 3 场：兵器博览会（蛇矛+偃月刀特写）/ Scene 2: weapon expo (spear & blade CUs)
## ============================================================

func _build_s2() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 兵器架陈列两件重器 / the two star weapons on display
	_make_weapon_rack(world, Vector3(0, 0, -2.0), 0.0)
	_display_weapon(W_SPEAR, world, Vector3(-0.55, 0.12, -1.75), 8.0)
	_display_weapon(W_GUA, world, Vector3(0.65, 0.12, -1.75), -6.0)
	# 演武旗杆（稍后被打断）/ the demo flag pole (about to be cut)
	_make_flag_pole(world, Vector3(5.2, 0, -3.0))
	# 张飞关羽各立一侧 / Zhang Fei & Guan Yu flanking the rack
	_spawn(A_ZF, "zf", Vector3(-2.2, 0, -1.2), 25.0)
	actors["zf"].play_action("idle")
	_spawn(A_GY, "gy", Vector3(2.2, 0, -1.2), -25.0)
	actors["gy"].play_action("idle")
	# 蜀兵观众 / Shu soldier audience
	for i: int in range(4):
		var x := -3.4 + i * 2.2
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 2.8), 180.0)
		s.play_action("idle")
	_cut(Vector3(-0.5, 1.5, 0.2), Vector3(-0.55, 1.4, -1.75))

func _upd_s2() -> void:
	## 蛇矛特写横移→偃月刀特写+斩旗杆→张飞关羽双人全景
	## Spear CU pan → crescent-blade CU + pole slice → duo full shot
	var tl := t - scene_start
	if tl < 4.0:
		# 丈八蛇矛特写（4.4m 横移，3m 长矛完整入画）/ spear CU at 4.4 m, 3 m spear in full
		_cam(Vector3(lerpf(-1.3, -0.2, tl / 4.0), 1.9, 2.6), Vector3(-0.55, 1.9, -1.75))
		if tl > 1.0 and _once("s2_gold1"):
			# 中文：近景改用小型星芒——金光光柱在 1m 内会糊住兵器
			# English: small hit-flare up close — the gold pillar swallows weapons
			_fx(FX_HIT, Vector3(-0.55, 2.6, -1.75))
			actors["zf"].set_expression("happy")
	elif tl < 8.5:
		# 青龙偃月刀特写（4.9m，3m 长刀完整）→挥刀斩旗杆 / blade CU at 4.9 m → pole slice
		var k: float = clampf((tl - 4.0) / 1.2, 0.0, 1.0)
		_cam(Vector3(lerpf(2.8, 2.4, k), 1.9, lerpf(2.8, 2.4, k)), Vector3(0.65, 1.8, -1.75))
		if tl > 5.2 and _once("s2_slash"):
			actors["gy"].play_action("attack", 0.6)
			actors["gy"].set_expression("determined")
			_fx(FX_SLASH, Vector3(4.4, 2.6, -3.0))          # 刀光扫过旗杆 / arc sweeps the pole
			_fx(FX_HIT, Vector3(0.65, 2.3, -1.75))          # 刀刃星芒（小而亮）/ blade flare
		if tl > 6.0 and _once("s2_fall"):
			var pole: Variant = props.get("flagpole", null)
			if pole != null:
				pole.rotation_degrees.z = -78.0             # 旗杆应声而断倒下 / pole topples
				pole.position.y = 0.25
			_fx(FX_HIT, Vector3(5.0, 1.6, -3.0))
			shake = 0.35
		if tl > 7.0:
			for i: int in range(4):
				actors["sol%d" % i].play_action("cheer")    # 小兵齐呼好 / soldiers cheer
	elif tl < 11.0:
		# 张飞关羽双人全景 / duo full shot
		_cam(Vector3(0, 1.65, 2.8), Vector3(0, 1.2, -1.4))
		if _once("s2_duo"):
			actors["zf"].play_action("cheer")
			actors["gy"].play_action("idle")
			actors["gy"].set_expression("contempt")
	else:
		# 收尾：全军喝彩拉远景 / wrap: pull back over cheering ranks
		_cam(Vector3(0, 2.0, 5.2), Vector3(0, 1.2, -1.5))
		if _once("s2_end"):
			actors["zf"].play_action("laugh")

## ============================================================
## 第 4 场：双股剑垫底 / Scene 3: twin swords get roasted
## ============================================================

func _build_s3() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 兵器架正中摆双股剑 / twin swords front and center on the rack
	_make_weapon_rack(world, Vector3(0, 0, -2.0), 0.0)
	_display_weapon(W_DUAL, world, Vector3(0, 0.12, -1.7), 0.0)
	_spawn(A_LB, "lb", Vector3(-0.9, 0, -0.6), 20.0)
	actors["lb"].play_action("idle")
	actors["lb"].set_expression("happy")
	_spawn(A_YS, "ys", Vector3(2.6, 0, 0.8), -50.0)
	actors["ys"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(3.6, 0, 1.6), -60.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("contempt")
	for i: int in range(4):
		var x := -3.6 + i * 2.3
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 3.2), 180.0)
		s.play_action("idle")
	_cut(Vector3(0.2, 1.4, 0.2), Vector3(0, 1.2, -1.7))

func _upd_s3() -> void:
	## 双股剑特写→刘备尴尬特写→全场爆笑全景
	## Twin-swords CU → embarrassed Liu Bei CU → riotous wide shot
	var tl := t - scene_start
	if tl < 3.6:
		# 双股剑特写（3.6m 微侧移，兵器架全宽入画）/ twin swords CU at 3.6 m, rack in full
		_cam(Vector3(lerpf(0.9, 0.0, tl / 3.6), 1.7, 1.9), Vector3(0, 1.25, -1.7))
		if tl > 0.8 and _once("s3_gold"):
			_fx(FX_GOLD, Vector3(0, 1.1, -1.6))
			actors["lb"].start_talking()   # 刘备兴致勃勃介绍 / proudly presenting
		if tl > 2.8:
			actors["lb"].stop_talking()
	elif tl < 7.5:
		# 全场安静三秒（刘备表情渐僵，4m 全身）/ three seconds of silence at 4 m
		_cam(Vector3(-2.9, 1.7, 2.7), Vector3(-0.9, 1.25, -0.6))
		if _once("s3_fade"):
			actors["lb"].set_expression("think")
		if tl > 5.4:
			actors["lb"].set_expression("sad")
			actors["lb"].play_action("idle")
	elif tl < 10.2:
		# 袁绍曹操吐槽中景（3.9m 双人）/ Yuan & Cao's roasting medium at 3.9 m
		_cam(Vector3(4.2, 1.7, 4.2), Vector3(2.9, 1.25, 1.0))
		if _once("s3_roast"):
			actors["ys"].start_talking()
			actors["ys"].set_expression("contempt")
			actors["cc"].start_talking()
		if tl > 9.4:
			actors["ys"].stop_talking()
			actors["cc"].stop_talking()
	else:
		# 全场爆笑全景 / riotous wide shot
		_cam(Vector3(0, 1.9, 5.0), Vector3(0, 1.1, -1.2))
		if _once("s3_laugh"):
			for i: int in range(4):
				actors["sol%d" % i].play_action("laugh")
			actors["ys"].play_action("laugh")
			actors["cc"].play_action("laugh")
			actors["lb"].set_expression("sad")
			_fx(FX_PUFF, Vector3(0, 1.4, -0.5))   # 尴尬的空气凝固特效 / awkward-air puff

## ============================================================
## 第 5 场：铁骑冲锋 / Scene 4: cavalry charge
## ============================================================

func _build_s4() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -50)
	world.add_child(mtn)
	# 吕布率铁骑冲锋（从远处 -Z 冲向 +Z）/ Lü Bu leads the charge from afar
	var horse: Variant = A_HORSE.new()
	horse.red_hare = true
	horse.position = Vector3(0, 0, -26)
	world.add_child(horse)
	horse.play_gait("gallop")
	actors["horse"] = horse
	var lb: Variant = A_LVBU.new()
	lb.set_ride(true)
	horse.rider_anchor.add_child(lb)
	lb.position = Vector3(0, -0.35, 0)   # 下移贴鞍 / seat onto the saddle
	actors["lvbu"] = lb
	# 背景魏军大阵冲锋 / Wei army charging in the background
	var army: Variant = A_ARMY.new()
	army.faction = 1
	army.rows = 6
	army.cols = 8
	army.position = Vector3(0, 0, -34)
	world.add_child(army)
	army.charge()
	# 联军慌乱 / panicked coalition line
	for i: int in range(4):
		var x := -3.0 + i * 2.0
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 4.0), 180.0)
		s.play_action("idle")
	# 袁绍督战 / Yuan supervising
	_spawn(A_YS, "ys", Vector3(-4.2, 0, 6.0), 30.0)
	actors["ys"].play_action("idle")
	_cut(Vector3(2.8, 1.0, -18.0), Vector3(0, 1.6, -26.0))

func _upd_s4() -> void:
	## 低机位尘暴冲锋→箭雨遮天→联军乱作一团（大场面特效连发）
	## Low dust-wall charge → arrow rain → coalition in chaos (FX chain)
	var tl := t - scene_start
	var k: float = clampf(tl / 13.0, 0.0, 1.0)
	# 铁骑推进 / cavalry advancing
	actors["horse"].position.z = lerpf(-26.0, -6.0, k)
	var hp: Vector3 = actors["horse"].position
	if tl < 5.0:
		# 贴地低机位：尘暴滚滚压来 / ground-level dust wall rolling in
		_cam(Vector3(2.8, 1.0, hp.z + 8.0), Vector3(0, 1.6, hp.z - 2.0))
		if _once("s4_dust"):
			var dust: Variant = FX_DUST.new()
			dust.position = Vector3(0, 0.3, hp.z - 3.0)
			world.add_child(dust)
			shake = 0.3
	elif tl < 10.5:
		# 箭雨遮天（仰拍）/ arrow rain (tilt up)
		_cam(Vector3(3.0, 1.5, 0.0), Vector3(-2, 14, -18))
		if _once("s4_arrows"):
			_fx(FX_ARROWS, Vector3(0, 6.0, -8.0))
			_fx(FX_CHARGE, Vector3(0, 0.3, -10.0))
	elif tl < 13.0:
		# 联军被冲散 / coalition scattered
		_cam(Vector3(2.6, 1.5, 7.6), Vector3(-0.5, 1.1, 4.0))
		if _once("s4_hit"):
			for i: int in range(4):
				actors["sol%d" % i].play_action("dodge")
			_fx(FX_HIT, Vector3(-1.0, 1.4, 4.0))
			_fx(FX_HIT, Vector3(2.2, 1.4, 4.2))
			shake = 0.45
	else:
		# 袁绍急喊中景（4.2m 全身）/ Yuan yelling medium at 4.2 m, full figure
		_cam(Vector3(-2.4, 1.7, 9.4), Vector3(-4.2, 1.3, 6.0))
		if _once("s4_ys"):
			actors["ys"].start_talking()
			actors["ys"].play_action("point")
			actors["ys"].set_expression("surprised")

## ============================================================
## 第 6 场：张飞战吕布 / Scene 5: Zhang Fei vs Lü Bu
## ============================================================

func _build_s5() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 单挑擂位：吕布下马步战，双方斜向面向彼此与镜头侧（65°/-65°）
	# duel arena: both angled toward each other AND the camera side (65/-65 deg)
	_spawn(A_LVBU, "lvbu", Vector3(1.3, 0, -1.0), -65.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("determined")
	_spawn(A_ZF, "zf", Vector3(-1.3, 0, -1.0), 65.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("angry")
	_cut(Vector3(-0.4, 1.6, 2.2), Vector3(0.3, 1.2, -1.0))

func _upd_s5() -> void:
	## 对冲交锋特写→火花震屏连击→环绕大全（兵器对拼是主角）
	## Clash CU → spark-shake combos → orbit wide (weapon duel is the star)
	var tl := t - scene_start
	# 两人对冲走位 / the two closing in
	if tl < 1.5:
		actors["zf"].position.z = lerpf(-3.4, -1.0, clampf(tl / 1.5, 0.0, 1.0))
		actors["zf"].play_action("run")
		actors["lvbu"].position.z = lerpf(-3.4, -1.0, clampf(tl / 1.5, 0.0, 1.0))
		actors["lvbu"].play_action("run")
		_cam(Vector3(-0.2, 1.5, 1.6), Vector3(0, 1.2, -2.2))
	if tl >= 1.5:
		actors["zf"].position.z = lerpf(-1.0, -0.35, clampf((tl - 1.5) / 2.0, 0.0, 1.0))
	# 回合制慢攻（speed 0.5，每次触发一次完整播放）/ round-based slow attacks
	if tl > 1.7 and tl < 4.2 and actors["zf"].action != "attack_heavy":
		actors["zf"].play_action("attack_heavy", 0.5)
		actors["lvbu"].play_action("idle")
	if tl > 4.4 and tl < 6.9 and actors["lvbu"].action != "attack":
		actors["lvbu"].play_action("attack", 0.5)
		actors["zf"].play_action("idle")
	if tl > 1.9 and _once("s5_clash1"):
		_fx(FX_CLASH, Vector3(0, 1.7, -0.7))
		_fx(FX_HIT, Vector3(0.1, 1.5, -0.8))
		shake = 0.5
	if tl > 5.2 and _once("s5_clash2"):
		_fx(FX_CLASH, Vector3(0.1, 1.8, -0.6))
		_fx(FX_HIT, Vector3(-0.3, 1.5, -0.7))
		shake = 0.4
	if tl > 8.2 and _once("s5_clash3"):
		actors["zf"].play_action("attack", 0.5)
		_fx(FX_CLASH, Vector3(0, 1.6, -0.8))
		_fx(FX_HIT, Vector3(0, 1.4, -0.7))
		shake = 0.55
	if tl < 7.1:
		# 交锋特写（4.7m 侧后位，防挥臂球节贴脸）/ clash CU at 4.7 m off the swing arc
		_cam(Vector3(-3.4, 2.0, 2.4), Vector3(0, 1.4, -0.7))
	elif tl < 12.5:
		# 中景对拼（火星飞溅）/ medium duel (sparks flying)
		_cam(Vector3(3.0, 1.7, 2.6), Vector3(0, 1.35, -0.7))
		if _once("s5_talk"):
			actors["zf"].start_talking()   # 边打边斗嘴 / bickering mid-fight
	else:
		# 环绕大全（地面冲击环只在远景出）/ orbiting wide; ground shockwave rings here only
		var a := 0.4 + (tl - 12.5) * 0.35
		_cam(Vector3(cos(a) * 4.2, 1.9, sin(a) * 4.2 - 0.6), Vector3(0, 1.25, -0.7))
		if _once("s5_duel_fx"):
			_fx(FX_DUEL, Vector3(0, 0.3, -0.7))
		if _once("s5_stop"):
			actors["zf"].stop_talking()
			actors["lvbu"].set_expression("angry")

## ============================================================
## 第 7 场：关羽削翎 / Scene 6: Guan Yu shears the plume
## ============================================================

func _build_s6() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	_spawn(A_LVBU, "lvbu", Vector3(1.1, 0, -0.8), -75.0)   # 面向关羽与镜头侧 / facing Guan Yu & camera
	actors["lvbu"].play_action("attack", 0.6)
	actors["lvbu"].set_expression("determined")
	_spawn(A_ZF, "zf", Vector3(-2.4, 0, 0.6), 80.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("contempt")
	_spawn(A_GY, "gy", Vector3(-4.6, 0, 2.4), 130.0)   # 沿冲锋方向 / facing charge direction
	actors["gy"].play_action("run")
	actors["gy"].set_expression("determined")
	_cut(Vector3(1.4, 1.6, 2.0), Vector3(1.0, 1.3, -0.8))

func _upd_s6() -> void:
	## 关羽冲入→刀光弧月特写→吕布削翎心痛特写
	## Guan Yu charges in → crescent slash CU → Lü Bu's heartbreak CU
	var tl := t - scene_start
	var k: float = clampf(tl / 3.2, 0.0, 1.0)
	# 关羽快马杀入（走位）/ Guan Yu rushing in
	actors["gy"].position = Vector3(lerpf(-4.6, -1.6, k), 0, lerpf(2.4, -0.2, k))
	if tl < 3.2:
		# 迎面冲杀特写 / frontal charge close-up
		_cam(Vector3(2.6, 1.55, 2.4), Vector3(-0.6, 1.25, -0.4))
		if tl > 2.2 and _once("s6_slash"):
			actors["gy"].play_action("attack_heavy", 0.5)
			_fx(FX_SLASH, Vector3(0.6, 2.3, -0.9))
			shake = 0.4
	elif tl < 11.0:
		# 吕布侧身险避（3.5m 保住冠翎全貌）/ Lü Bu dodging at 3.5 m, crown+plume in frame
		_cam(Vector3(3.6, 2.2, 1.6), Vector3(1.1, 2.1, -0.8))
		if _once("s6_plume"):
			actors["lvbu"].play_action("dodge")
			actors["lvbu"].set_expression("surprised")
			_fx(FX_HIT, Vector3(1.1, 2.75, -0.8))   # 雉鸡翎断点星芒 / plume-cut flare
			_fx(FX_PUFF, Vector3(1.3, 2.9, -0.8))
			shake = 0.35
		if tl > 8.0 and _once("s6_heart"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("pain")
			actors["lvbu"].start_talking()   # 心疼大叫 / wailing over the plume
	else:
		# 吕布心痛特写（3.4m 拍半身+翎羽断口）/ heartbreak shot at 3.4 m
		_cam(Vector3(2.9, 2.2, 1.9), Vector3(1.1, 2.1, -0.8))
		if _once("s6_stop"):
			actors["lvbu"].stop_talking()
		if tl > 13.0 and _once("s6_zf"):
			actors["zf"].play_action("laugh")
			actors["zf"].set_expression("happy")

## ============================================================
## 第 8 场：三英围殴 / Scene 7: three heroes gang up
## ============================================================

func _build_s7() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 吕布居中被围（面向 +Z 的三人组与镜头）/ Lü Bu centered, facing the trio & camera
	_spawn(A_LVBU, "lvbu", Vector3(0, 0, -0.8), 0.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("determined")
	_spawn(A_ZF, "zf", Vector3(-2.0, 0, 0.6), 125.0)   # 面向中心吕布 / facing inward to Lü Bu
	actors["zf"].play_action("attack", 0.5)
	_spawn(A_GY, "gy", Vector3(2.0, 0, 0.6), -125.0)
	actors["gy"].play_action("attack_heavy", 0.5)
	_spawn(A_LB, "lb", Vector3(0, 0, 2.6), 180.0)
	actors["lb"].play_action("run")
	actors["lb"].set_expression("determined")
	_cut(Vector3(-1.0, 1.6, 3.2), Vector3(0, 1.3, -0.8))

func _upd_s7() -> void:
	## 乱战震屏中景→雷电护体大全→吕布告饶特写（特效高潮）
	## Chaotic shake medium → lightning wide → Lü Bu begging CU (FX climax)
	var tl := t - scene_start
	var k: float = clampf(tl / 2.4, 0.0, 1.0)
	# 刘备杀入战团 / Liu Bei joining the fray
	actors["lb"].position.z = lerpf(2.6, 1.2, k)
	if tl > 2.4:
		actors["lb"].play_action("attack", 0.6)
	if tl > 1.5 and _once("s7_c1"):
		_fx(FX_CLASH, Vector3(-0.8, 1.6, -0.5))
		shake = 0.5
	if tl > 3.5 and _once("s7_c2"):
		_fx(FX_CLASH, Vector3(0.9, 1.7, -0.5))
		_fx(FX_HIT, Vector3(0, 2.0, -0.8))
		shake = 0.45
	if tl > 5.5 and _once("s7_bolt"):
		_fx(FX_BOLT, Vector3(0, 0.2, -0.8))          # 雷光护体（夸张演出）/ dramatic lightning
		_fx(FX_DUEL, Vector3(0, 0.3, -0.8))
		shake = 0.7
	if tl > 8.5 and _once("s7_c3"):
		_fx(FX_CLASH, Vector3(0, 1.5, -0.3))
		_fx(FX_DUEL, Vector3(0, 0.3, -0.4))
		shake = 0.55
	if tl < 5.0:
		# 乱战震屏中景 / chaotic shake medium
		_cam(Vector3(-0.8, 1.6, 3.4), Vector3(0, 1.3, -0.8))
	elif tl < 10.5:
		# 雷电大全（仰拍剪影感）/ lightning wide (low tilt)
		_cam(Vector3(3.4, 1.3, 4.6), Vector3(0, 1.8, -1.2))
		if _once("s7_express"):
			actors["lvbu"].set_expression("pain")
			actors["lvbu"].play_action("hit")
	else:
		# 吕布告饶特写（3.5m 七分身，画戟卷刃）/ begging shot at 3.5 m
		_cam(Vector3(2.1, 1.9, 2.4), Vector3(0, 1.5, -0.8))
		if _once("s7_beg"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("sad")
			actors["lvbu"].start_talking()   # 喊停 / calling timeout
		if tl > 14.6:
			actors["lvbu"].stop_talking()

## ============================================================
## 第 9 场：高台打分 / Scene 8: judging from the platform
## ============================================================

func _build_s8() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -50)
	world.add_child(mtn)
	# 点将高台 / judging platform
	_make_high_platform(world, Vector3(0, 0, -4.0))
	# 袁绍曹操登台 / Yuan & Cao on the platform
	_spawn(A_YS, "ys", Vector3(-0.7, 1.16, -4.0), 0.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("happy")
	_spawn(A_CC, "cc", Vector3(0.9, 1.16, -4.0), 0.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("contempt")
	# 打分牌举在袁绍手边 / score paddle by Yuan's side
	_make_score_paddle(world, Vector3(-0.35, 2.15, -3.7), Color(0.9, 0.25, 0.2))
	# 台下蜀兵欢呼 / cheering soldiers below
	for i: int in range(4):
		var x := -3.0 + i * 2.0
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 1.6), 0.0)
		s.play_action("cheer")
	_cut(Vector3(-0.35, 2.3, -1.6), Vector3(-0.7, 2.25, -4.0))

func _upd_s8() -> void:
	## 打分牌特写→袁绍宣布分数中景→曹操小声吐槽特写
	## Score paddle CU → Yuan announcing scores → Cao Cao whisper CU
	var tl := t - scene_start
	if tl < 4.2:
		# 袁绍举牌中景（机位退到 3.6m 拍上半身+牌）/ Yuan & paddle at 3.6 m
		_cam(Vector3(0.3, 2.6, -0.6), Vector3(-0.7, 2.3, -4.0))
		if _once("s8_talk"):
			actors["ys"].start_talking()
			actors["ys"].play_action("point")
		if tl > 1.2 and _once("s8_gold"):
			_fx(FX_HIT, Vector3(-0.35, 2.5, -3.7))
		if tl > 3.4:
			actors["ys"].stop_talking()
			actors["ys"].play_action("idle")
	elif tl < 8.4:
		# 曹操小声吐槽特写 / Cao Cao's whisper CU
		_cam(Vector3(2.2, 2.55, -1.2), Vector3(0.9, 2.25, -4.0))
		if _once("s8_cc"):
			actors["cc"].start_talking()
			actors["cc"].set_expression("think")
		if tl > 7.4:
			actors["cc"].stop_talking()
			actors["cc"].set_expression("contempt")
	else:
		# 袁绍嘘声+全场全景 / Yuan hushing + wide shot
		_cam(Vector3(0, 2.7, 1.0), Vector3(0, 2.1, -4.0))
		if _once("s8_hush"):
			actors["ys"].start_talking()
			actors["ys"].set_expression("contempt")
		if tl > 10.8:
			actors["ys"].stop_talking()

## ============================================================
## 第 10 场：败走与颁奖 / Scene 9: retreat & award ceremony
## ============================================================

func _build_s9() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -50)
	world.add_child(mtn)
	# 吕布骑马败退（向 -Z 远去）/ Lü Bu riding off into the distance
	var horse: Variant = A_HORSE.new()
	horse.red_hare = true
	horse.position = Vector3(0, 0, 2.0)
	world.add_child(horse)
	horse.play_gait("gallop")
	actors["horse"] = horse
	var lb: Variant = A_LVBU.new()
	lb.set_ride(true)
	horse.rider_anchor.add_child(lb)
	lb.position = Vector3(0, -0.35, 0)   # 下移贴鞍 / seat onto the saddle
	actors["lvbu"] = lb
	lb.play_action("idle")
	lb.set_expression("sad")
	# 三英并立观阵 / the trio watching
	_spawn(A_ZF, "zf", Vector3(-2.6, 0, -1.0), 0.0)
	actors["zf"].play_action("idle")
	_spawn(A_GY, "gy", Vector3(2.6, 0, -1.0), 0.0)
	actors["gy"].play_action("idle")
	_spawn(A_LB, "lb", Vector3(0, 0, -1.6), 0.0)
	actors["lb"].play_action("idle")
	# 袁绍颁冠军（金冠特写配金光）/ Yuan taking the crown with golden light
	_spawn(A_YS, "ys", Vector3(4.8, 0, 0.5), -70.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("happy")
	for i: int in range(4):
		var x := 3.0 + i * 1.3
		var s: Variant = _spawn(A_SHU, "sol%d" % i, Vector3(x, 0, 3.0), 160.0)
		s.play_action("cheer")
	_cut(Vector3(3.2, 2.0, 6.0), Vector3(0, 1.6, 2.0))

func _upd_s9() -> void:
	## 吕布败走跟拍+回头喊话→袁绍金冠颁奖环绕→三英收场全景
	## Tracking the retreat + shout-back → Yuan's crown orbit → closing wide
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	# 吕布马队远去 / Lü Bu riding away
	actors["horse"].position.z = lerpf(2.0, -22.0, k)
	var hp: Vector3 = actors["horse"].position
	if tl < 5.0:
		# 贴身跟拍败退（4.9m 人马完整）/ tracking the retreat at 4.9 m, horse+rider in full
		_cam(hp + Vector3(3.0, 2.2, 3.8), hp + Vector3(0, 1.7, 0))
		if _once("s9_shout"):
			actors["lvbu"].set_expression("angry")
			actors["lvbu"].look_at_dir(-140.0)   # 回头喊话 / shouting over the shoulder
			actors["lvbu"].start_talking()
		if tl > 3.4 and _once("s9_dust"):
			_fx(FX_DUST, Vector3(0, 0.3, hp.z - 2.0))
			actors["lvbu"].stop_talking()
			actors["lvbu"].set_expression("sad")
			actors["lvbu"].look_at_dir(0.0)
	elif tl < 8.6:
		# 袁绍金冠颁奖环绕（3.4m 半径全身）/ Yuan's crown award orbit at 3.4 m radius
		var a := 2.6 + (tl - 5.0) * 0.4
		var yp: Vector3 = actors["ys"].position
		_cam(yp + Vector3(cos(a) * 3.4, 2.0, sin(a) * 3.4), yp + Vector3(0, 1.4, 0))
		if _once("s9_award"):
			actors["ys"].play_action("cheer")
			actors["ys"].start_talking()
			_fx(FX_GOLD, yp + Vector3(0, 1.2, 0))
			_fx(FX_AURA, yp + Vector3(0, 0.5, 0))
	else:
		# 三英收场全景（全员大笑）/ closing wide, trio laughing
		_cam(Vector3(0, 2.1, 5.6), Vector3(0, 1.2, -1.4))
		if _once("s9_end"):
			actors["ys"].stop_talking()
			actors["zf"].play_action("laugh")
			actors["gy"].play_action("cheer")
			actors["lb"].play_action("cheer")
			actors["zf"].set_expression("happy")
			actors["gy"].set_expression("happy")
			actors["lb"].set_expression("happy")
			_fx(FX_GOLD, Vector3(0, 1.0, -1.2))
