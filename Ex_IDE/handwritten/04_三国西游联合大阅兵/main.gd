extends Node3D
## ============================================================
## 《三国西游联合大阅兵》电影时间线 / Cinematic timeline
## 中文：12 场 × 12 秒 = 144 秒。跨作品爆笑大阅兵：唐僧师徒检阅
##      三国+西游联合方阵；仪仗队/器械方阵/骑兵方队/神通方队/
##      文官方队轮番亮相；张飞吼叫插曲、集体养生操、华佗把脉、
##      唐僧致辞。主题：少打打杀杀，平心静气身体好。
## English: 12 scenes × 12 s = 144 s. Cross-over parade: the pilgrimage
##          four review joint Three-Kingdoms and Journey-West formations;
##          infantry, arms, cavalry, magic and scholar squads file past;
##          Zhang Fei's incident, group calm-down exercises, Hua Tuo's
##          pulse check and Tang Seng's address. Theme: calm minds,
##          healthy bodies — no more fighting.
## ============================================================

## ---------- 素材 / Assets（渲染管线已全部导出到 res://assets/）----------
const A_SKY := preload("res://assets/scene_sky_env.gd")           # 天空 / sky
const A_GRASS := preload("res://assets/scene_grassland.gd")       # 草原 / grassland
const A_MTN := preload("res://assets/scene_mountain_range.gd")    # 山川 / mountains
const A_TS := preload("res://assets/char_tangseng.gd")            # 唐僧 / Tang Seng
const A_WK := preload("res://assets/char_wukong.gd")              # 悟空 / Wukong
const A_BJ := preload("res://assets/char_bajie.gd")               # 八戒 / Bajie
const A_SWJ := preload("res://assets/char_shawujing.gd")          # 沙僧 / Sha Wujing
const A_TB := preload("res://assets/char_taibai.gd")              # 太白金星 / Taibai
const A_HT := preload("res://assets/char_huatuo.gd")              # 华佗 / Hua Tuo
const A_LVBU := preload("res://assets/char_lvbu.gd")              # 吕布 / Lü Bu
const A_ZF := preload("res://assets/char_zhangfei.gd")            # 张飞 / Zhang Fei
const A_GY := preload("res://assets/char_guanyu.gd")              # 关羽 / Guan Yu
const A_LB := preload("res://assets/char_liubei.gd")              # 刘备 / Liu Bei
const A_ZY := preload("res://assets/char_zhaoyun.gd")             # 赵云 / Zhao Yun
const A_MC := preload("res://assets/char_machao.gd")              # 马超 / Ma Chao
const A_HZ := preload("res://assets/char_huangzhong.gd")          # 黄忠 / Huang Zhong
const A_CC := preload("res://assets/char_caocao.gd")              # 曹操 / Cao Cao
const A_YS := preload("res://assets/char_yuanshao.gd")            # 袁绍 / Yuan Shao
const A_ZGL := preload("res://assets/char_zhugeliang.gd")         # 诸葛亮 / Zhuge Liang
const A_ZYU := preload("res://assets/char_zhouyu.gd")             # 周瑜 / Zhou Yu
const A_SM := preload("res://assets/char_simayi.gd")              # 司马懿 / Sima Yi
const A_SHU := preload("res://assets/soldier_shu.gd")             # 蜀兵 / Shu soldier
const A_WEI := preload("res://assets/soldier_wei.gd")             # 魏兵 / Wei soldier
const A_WU := preload("res://assets/soldier_wu.gd")               # 吴兵 / Wu soldier
const A_HORSE := preload("res://assets/animal_horse.gd")          # 战马 / horse
const FX_CLOUD := preload("res://assets/fx_cloud_somersault.gd")  # 筋斗云 / somersault cloud
const W_HALBERD := preload("res://assets/wp_fangtian_halberd.gd") # 方天画戟 / halberd
const W_SPEAR := preload("res://assets/wp_serpent_spear.gd")      # 丈八蛇矛 / serpent spear
const W_GUA := preload("res://assets/wp_guandao.gd")              # 偃月刀 / crescent blade
const W_DUAL := preload("res://assets/wp_dual_swords.gd")         # 双股剑 / twin swords
const W_SILVER := preload("res://assets/wp_silver_spear.gd")      # 亮银枪 / silver spear
const W_BOW := preload("res://assets/wp_bow_arrow.gd")            # 铁胎弓 / bow
const W_ROD := preload("res://assets/wp_jingu_bang.gd")           # 金箍棒 / golden rod
const W_RAKE := preload("res://assets/wp_nine_rake.gd")           # 九齿钉耙 / nine rake
const W_STAFF := preload("res://assets/wp_monk_staff.gd")         # 降妖宝杖 / monk staff
const W_SWORD := preload("res://assets/wp_straight_sword.gd")     # 长剑 / long sword
const FX_HIT := preload("res://assets/fx_hit_burst.gd")           # 星芒 / hit flare
const FX_GOLD := preload("res://assets/fx_golden_light.gd")       # 金光 / golden light
const FX_SLASH := preload("res://assets/fx_slash_arc.gd")         # 刀光 / slash arc
const FX_PUFF := preload("res://assets/fx_transform_puff.gd")     # 烟雾 / smoke puff

## 中文：分场时长（阅兵各场节奏均匀，12 场 × 12 秒 = 144 秒）
## English: per-scene durations (uniform parade beats, 12 × 12 s = 144 s)
const SCENE_DURS := [12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0]
var scene_start := 0.0     # 当前场起始时刻 / start time of the current scene

## ---------- 状态 / State ----------
var t := 0.0                # 全局时钟 / global clock
var scene_idx := -1         # 当前场 / current scene index
var transitioning := false  # 转场中 / transitioning flag
var ended := false          # 片尾黑幕已触发 / ending fade triggered
var cam: Camera3D
var veil: ColorRect         # 转场黑幕 / blackout veil
var world: Node3D           # 当前场景根 / current scene root
var actors := {}            # 角色登记表 / actor registry
var props := {}             # 道具登记表 / prop registry
var fired := {}             # 单次触发标记 / one-shot trigger flags
var shake := 0.0            # 震屏强度 / camera shake amplitude

func _total() -> float:
	var acc := 0.0
	for d in SCENE_DURS:
		acc += d
	return acc

func _scene_at(time: float) -> int:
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
	# 中文：fov=38 长焦 + 电影黑边 / telephoto look + letterbox bars
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 1.7, 6)
	add_child(cam)
	cam.current = true
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	cl.add_child(veil)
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
	if t >= _total() - 0.9 and not ended:
		ended = true
		var tw := create_tween()
		tw.tween_property(veil, "color:a", 1.0, 0.85)
	if transitioning or world == null:
		return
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
		10: _upd_s10()
		11: _upd_s11()

## ============================================================
## 转场与场景规范化 / Transitions & scene normalization
## ============================================================

func _goto_scene(idx: int) -> void:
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
		10: _build_s10()
		11: _build_s11()
	_stable_lighting(world)

func _stable_lighting(p: Node) -> void:
	## 中文：关全场景阴影防闪烁 / disable all shadows to stop flicker
	for n in p.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l:
			l.shadow_enabled = false

## ============================================================
## 相机与生成工具 / Camera & spawn helpers
## ============================================================

func _cam(pos: Vector3, look: Vector3) -> void:
	var p := pos
	if shake > 0.001:
		p += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake * 0.6
	p += Vector3(sin(t * 1.7) * 0.02, cos(t * 1.3) * 0.015, 0.0)
	cam.position = p
	cam.look_at(look)

func _cut(pos: Vector3, look: Vector3) -> void:
	cam.position = pos
	cam.look_at(look)

func _spawn(res: GDScript, key: String, pos: Vector3, face_deg := 0.0, armed := true) -> Variant:
	var n: Variant = res.new()
	n.position = pos
	n.rotation_degrees.y = face_deg
	if "armed" in n:
		n.armed = armed
	world.add_child(n)
	actors[key] = n
	return n

func _once(key: String) -> bool:
	if fired.has(key):
		return false
	fired[key] = true
	return true

func _fx(res: GDScript, pos: Vector3) -> void:
	var f: Variant = res.new()
	f.position = pos
	world.add_child(f)

func _mount(res: GDScript, key: String, horse_pos: Vector3, face_deg := 0.0, red := false, white := false) -> Variant:
	## 中文：马匹+骑手（挂 rider_anchor 并下移 0.35 贴鞍）；white=true 白马
	## English: horse + rider (mounted, sunk 0.35); white=true gives a white horse
	var horse: Variant = A_HORSE.new()
	horse.red_hare = red
	if white:
		horse.fur_color = Color(0.93, 0.93, 0.96)   # 白马 / white coat
	horse.position = horse_pos
	horse.rotation_degrees.y = face_deg
	world.add_child(horse)
	horse.play_gait("idle")
	var rider: Variant = res.new()
	rider.set_ride(true)
	horse.rider_anchor.add_child(rider)
	rider.position = Vector3(0, -0.35, 0)
	actors[key] = horse
	actors[key + "_rider"] = rider
	return horse

func _cloud(key: String, pos: Vector3) -> Variant:
	## 中文：筋斗云（ride 延寿整场）/ somersault cloud (ride keeps it aloft)
	var c: Variant = FX_CLOUD.new()
	c.position = pos
	world.add_child(c)
	c.ride(12.0)
	actors[key] = c
	return c

func _make_review_stand(p: Node, pos: Vector3) -> void:
	## 中文：阅兵台——高台+红毯+围栏旗 / review stand + red carpet + flags
	var g := Node3D.new()
	g.position = pos
	p.add_child(g)
	_mbox(g, Vector3(6.0, 1.1, 3.2), Vector3(0, 0.55, 0), Color(0.5, 0.34, 0.2))
	_mbox(g, Vector3(6.2, 0.08, 3.4), Vector3(0, 1.12, 0), Color(0.6, 0.42, 0.24))
	_mbox(g, Vector3(6.0, 0.06, 1.6), Vector3(0, 1.16, -0.7), Color(0.72, 0.15, 0.12))   # 台面红毯 / red mat
	_mbox(g, Vector3(2.2, 0.5, 1.3), Vector3(0, 0.25, 2.0), Color(0.48, 0.32, 0.18))
	_mbox(g, Vector3(2.2, 0.24, 1.3), Vector3(0, 0.86, 1.0), Color(0.48, 0.32, 0.18))
	# 红毯（从台前延伸 / carpet strip toward the parade ground）
	_mbox(g, Vector3(2.4, 0.04, 16.0), Vector3(0, 0.03, -9.0), Color(0.62, 0.14, 0.12))
	# 围栏旗 ×4 / rail flags
	for sx in [-2.8, -0.9, 0.9, 2.8]:
		_mcyl(g, 0.03, 0.03, 2.4, Vector3(sx, 1.3, -1.5), Color(0.4, 0.28, 0.14))
		_mbox(g, Vector3(0.6, 0.4, 0.03), Vector3(sx + 0.32, 2.3, -1.5), Color(0.72, 0.15, 0.12))
	props["stand"] = g

func _make_weapon_rack(p: Node, pos: Vector3, rot_y: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mbox(g, Vector3(2.8, 0.1, 0.5), Vector3(0, 0.05, 0), Color(0.4, 0.27, 0.13))
	_mcyl(g, 0.05, 0.06, 1.6, Vector3(-1.3, 0.8, 0), Color(0.42, 0.28, 0.14))
	_mcyl(g, 0.05, 0.06, 1.6, Vector3(1.3, 0.8, 0), Color(0.42, 0.28, 0.14))
	_mcyl(g, 0.035, 0.035, 2.7, Vector3(0, 1.25, 0), Color(0.45, 0.3, 0.15), Vector3(0, 0, 90))
	for sx in [-0.7, 0.0, 0.7]:
		_mcyl(g, 0.025, 0.025, 0.5, Vector3(sx, 0.3, -0.12), Color(0.36, 0.24, 0.12))

func _display_weapon(res: GDScript, p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：兵器竖立陈列（刃尖朝上）/ weapon stood upright, tip up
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
	var mat := _mat(col)
	if glow:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.0
	return _part(p, m, pos, mat, Vector3.ZERO, scl)

func _mcyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.85, seg := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	return _part(p, m, pos, _mat(col, metal, rough), rot)

## ============================================================
## 场景通用布景 / Common parade set dressing
## ============================================================

func _parade_ground() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -50)
	world.add_child(mtn)

## ============================================================
## 第 1 场：盛大开幕 / Scene 0: grand opening
## ============================================================

func _build_s0() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	actors["tb"].set_expression("happy")
	# 唐僧骑白马入场 / Tang Seng rides in on the WHITE horse
	_mount(A_TS, "ts", Vector3(0, 0, -8), 0.0, false, true)
	actors["ts"].play_gait("walk")
	actors["ts_rider"].set_expression("happy")
	# 悟空驾筋斗云 / Wukong on his cloud
	_cloud("cloud", Vector3(3.2, 1.15, -6.0))
	_spawn(A_WK, "wk", Vector3(3.2, 1.55, -6.0), 0.0)
	actors["wk"].play_action("idle")
	actors["wk"].set_expression("happy")
	# 八戒沙僧步行 / Bajie & Wujing walking
	_spawn(A_BJ, "bj", Vector3(4.8, 0, -5.0), 0.0)
	actors["bj"].play_action("walk")
	actors["bj"].set_expression("happy")
	_spawn(A_SWJ, "swj", Vector3(6.2, 0, -5.0), 0.0)
	actors["swj"].play_action("walk")
	actors["swj"].set_expression("happy")
	_cut(Vector3(-6.0, 2.4, -8.0), Vector3(0, 1.5, 2.0))

func _upd_s0() -> void:
	## 入场全景→唐僧白马中景→悟空筋斗云特写 / wide → horse medium → cloud CU
	var tl := t - scene_start
	var k: float = clampf(tl / 9.0, 0.0, 1.0)
	# 入场走位 / entering moves
	actors["ts"].position.z = lerpf(-8.0, 2.5, k)
	actors["cloud"].position.z = lerpf(-6.0, 3.0, k)
	actors["wk"].position.z = lerpf(-6.0, 3.0, k)
	actors["bj"].position.z = lerpf(-5.0, 2.0, k)
	actors["swj"].position.z = lerpf(-5.0, 2.0, k)
	if tl < 4.5:
		# 入场全景 / entering wide
		_cam(Vector3(-6.0, 2.4, -8.0), Vector3(0, 1.5, 0.0))
		if _once("s0_tb"):
			actors["tb"].start_talking()
	elif tl < 8.5:
		# 唐僧白马中景（人马全貌需 4.2m）/ Tang Seng medium, full horse+rider
		_cam(Vector3(3.0, 1.8, -0.8), Vector3(0, 1.6, 1.6))
		if _once("s0_ts"):
			actors["tb"].stop_talking()
			actors["ts_rider"].start_talking()
	else:
		# 悟空筋斗云特写 / Wukong cloud CU
		_cam(Vector3(3.2, 1.9, -2.4), Vector3(3.2, 1.9, 2.4))
		if _once("s0_wk"):
			actors["ts_rider"].stop_talking()
			actors["wk"].play_action("cheer")

## ============================================================
## 第 2 场：仪仗队过台 / Scene 1: infantry phalanx
## ============================================================

func _build_s1() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	_mount(A_TS, "ts", Vector3(0, 0, 4.6), 180.0, false, true)
	actors["ts_rider"].set_expression("happy")
	_cloud("cloud", Vector3(2.9, 1.15, 4.4))
	_spawn(A_WK, "wk", Vector3(2.9, 1.55, 4.4), 180.0)
	actors["wk"].play_action("idle")
	_spawn(A_BJ, "bj", Vector3(4.4, 0, 4.4), 180.0)
	actors["bj"].play_action("idle")
	_spawn(A_SWJ, "swj", Vector3(5.8, 0, 4.4), 180.0)
	actors["swj"].play_action("idle")
	# 三色仪仗方队 / three-colour phalanx
	var cols := [A_SHU, A_WEI, A_WU]
	for c in range(3):
		for r in range(4):
			var sp: Variant = cols[c].new()
			sp.position = Vector3(-3.2 + c * 3.2, 0, -12.0 + r * 1.5)
			world.add_child(sp)
			sp.play_action("walk")
			actors["sol_%d_%d" % [c, r]] = sp
	_cut(Vector3(0, 2.2, 10.0), Vector3(0, 1.3, -6.0))

func _upd_s1() -> void:
	## 方队正步通过→侧翼跟踪→检阅挥手 / phalanx march → side track → leaders wave
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	# 方队行进 / phalanx advancing
	for key in actors.keys():
		if key.begins_with("sol_"):
			actors[key].position.z = lerpf(-12.0, 9.0, k)
	if tl < 4.5:
		# 正面全景 / front wide
		_cam(Vector3(0, 2.2, 12.0), Vector3(0, 1.3, -8.0))
	elif tl < 8.5:
		# 侧翼跟踪 / side tracking
		var zz: float = lerpf(-8.0, 6.0, clampf((tl - 4.5) / 4.0, 0.0, 1.0))
		_cam(Vector3(6.4, 1.7, zz), Vector3(0, 1.2, zz - 1.0))
	else:
		# 检阅挥手 / leaders waving
		_cam(Vector3(-4.6, 1.9, 8.6), Vector3(1.4, 1.5, 4.4))
		if _once("s1_wave"):
			actors["ts_rider"].play_action("cheer")
			actors["wk"].play_action("cheer")
			actors["bj"].play_action("cheer")
			actors["swj"].play_action("cheer")

## ============================================================
## 第 3 场：器械方阵 / Scene 2: arms exhibition
## ============================================================

func _build_s2() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("point")
	# 三座兵器架 / three weapon racks
	_make_weapon_rack(world, Vector3(-4.5, 0, -5.0), 0.0)
	_display_weapon(W_HALBERD, world, Vector3(-5.05, 0.12, -5.25), 10.0)
	_display_weapon(W_SPEAR, world, Vector3(-4.5, 0.12, -5.25), 0.0)
	_display_weapon(W_GUA, world, Vector3(-3.95, 0.12, -5.25), -10.0)
	_make_weapon_rack(world, Vector3(0, 0, -5.0), 0.0)
	_display_weapon(W_DUAL, world, Vector3(-0.55, 0.12, -5.25), 8.0)
	_display_weapon(W_SILVER, world, Vector3(0, 0.12, -5.25), 0.0)
	_display_weapon(W_BOW, world, Vector3(0.55, 0.12, -5.25), -8.0)
	_make_weapon_rack(world, Vector3(4.5, 0, -5.0), 0.0)
	_display_weapon(W_ROD, world, Vector3(3.95, 0.12, -5.25), 6.0)
	_display_weapon(W_RAKE, world, Vector3(4.5, 0.12, -5.25), 0.0)
	_display_weapon(W_STAFF, world, Vector3(5.05, 0.12, -5.25), -6.0)
	_cut(Vector3(-4.4, 1.6, -2.4), Vector3(-4.5, 1.4, -5.25))

func _upd_s2() -> void:
	## 兵器架横扫特写→远景全陈列 / rack CU pan → full display wide
	var tl := t - scene_start
	if tl < 9.0:
		# 三座兵器架逐个横扫（4.6m 拍全 3m 长兵器）/ pan at 4.6 m, 3 m arms in full
		var ph: float = clampf(tl / 9.0, 0.0, 1.0)
		var cx: float = lerpf(-4.5, 4.5, ph)
		_cam(Vector3(cx, 1.6, -0.7), Vector3(cx, 1.4, -5.25))
		if ph > 0.30 and _once("s2_f1"):
			_fx(FX_HIT, Vector3(-4.5, 2.2, -5.2))
		if ph > 0.65 and _once("s2_f2"):
			_fx(FX_HIT, Vector3(0, 2.2, -5.2))
	else:
		# 全陈列远景（含阅兵台）/ full display wide with the stand
		_cam(Vector3(0, 2.2, 0.5), Vector3(0, 1.4, -5.5))
		if _once("s2_tb"):
			actors["tb"].start_talking()

## ============================================================
## 第 4 场：魏国骑兵方队 / Scene 3: Wei cavalry
## ============================================================

func _build_s3() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	_mount(A_LVBU, "lvbu", Vector3(-1.8, 0, -10.0), 0.0, true)
	actors["lvbu_rider"].set_expression("happy")
	_mount(A_CC, "cc", Vector3(0, 0, -10.8), 0.0)
	actors["cc_rider"].set_expression("happy")
	_mount(A_YS, "ys", Vector3(1.8, 0, -11.6), 0.0)
	actors["ys_rider"].set_expression("happy")
	_cut(Vector3(5.4, 1.7, -8.0), Vector3(0, 1.5, -10.5))

func _upd_s3() -> void:
	## 骑兵行进跟拍→吕布致意特写→全景 / tracking → Lü Bu CU → wide
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	for key in ["lvbu", "cc", "ys"]:
		actors[key].position.z = lerpf(-10.5, 5.0, k)
		actors[key].play_gait("walk")
	if tl < 4.5:
		# 侧面跟拍 / side tracking
		var zz: float = lerpf(-9.0, 2.0, k)
		_cam(Vector3(5.2, 1.8, zz), Vector3(0, 1.5, zz - 1.0))
	elif tl < 8.5:
		# 吕布致意特写（补肾梗）/ Lü Bu's proud CU (tonic gag)
		_cam(Vector3(1.4, 1.9, 0.6), Vector3(-1.8, 1.8, 2.4))
		if _once("s3_lvbu"):
			actors["lvbu_rider"].set_expression("happy")
			actors["lvbu_rider"].start_talking()
	else:
		# 全景通过检阅台 / wide passing the stand
		_cam(Vector3(-5.4, 2.0, 6.0), Vector3(0, 1.5, 1.5))
		if _once("s3_stop"):
			actors["lvbu_rider"].stop_talking()
			actors["lvbu_rider"].play_action("cheer")

## ============================================================
## 第 5 场：蜀汉五虎方队 / Scene 4: Shu Five Tigers
## ============================================================

func _build_s4() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	_mount(A_GY, "gy", Vector3(-4.0, 0, -11.0), 0.0)
	_mount(A_ZF, "zf", Vector3(-2.0, 0, -11.5), 0.0)
	_mount(A_LB, "lb", Vector3(0, 0, -12.0), 0.0)
	_mount(A_ZY, "zy", Vector3(2.0, 0, -11.5), 0.0, false, true)   # 白马银枪 / white horse
	_mount(A_MC, "mc", Vector3(4.0, 0, -11.0), 0.0)
	_cut(Vector3(0, 2.1, -4.0), Vector3(0, 1.5, -11.5))

func _upd_s4() -> void:
	## 五虎一字排开缓行→轮番兵器展演→全景 / line abreast → weapon drills → wide
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	for key in ["gy", "zf", "lb", "zy", "mc"]:
		actors[key].position.z = lerpf(-11.5, 3.5, k)
		actors[key].play_gait("walk")
	if tl < 4.0:
		# 一字排开正面 / line-abreast front
		_cam(Vector3(0, 2.1, -4.5), Vector3(0, 1.5, -11.5))
	elif tl < 6.5:
		# 关羽青龙刀展演（慢速）/ Guan Yu's slow blade drill
		_cam(Vector3(-1.4, 1.8, -5.4), Vector3(-4.0, 1.6, -9.0))
		if _once("s4_gy"):
			actors["gy_rider"].play_action("attack", 0.5)
			_fx(FX_HIT, Vector3(-4.0, 2.3, -8.6))
	elif tl < 9.0:
		# 张飞蛇矛展演 / Zhang Fei's spear drill
		_cam(Vector3(-0.2, 1.8, -5.0), Vector3(-2.0, 1.6, -9.4))
		if _once("s4_zf"):
			actors["zf_rider"].play_action("attack", 0.5)
			_fx(FX_HIT, Vector3(-2.0, 2.3, -9.0))
	elif tl < 11.5:
		# 赵云银枪展演 / Zhao Yun's spear drill
		_cam(Vector3(3.4, 1.8, -5.0), Vector3(2.0, 1.6, -9.4))
		if _once("s4_zy"):
			actors["zy_rider"].play_action("attack", 0.5)
			_fx(FX_HIT, Vector3(2.0, 2.3, -9.0))
	else:
		# 五虎全景 / five-tiger wide
		_cam(Vector3(0, 2.1, 1.0), Vector3(0, 1.4, -8.0))
		if _once("s4_wide"):
			actors["lb_rider"].play_action("cheer")
			actors["mc_rider"].play_action("cheer")

## ============================================================
## 第 6 场：西游神通方队 / Scene 5: Journey West magic squad
## ============================================================

func _build_s5() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	# 悟空驾云 + 独立金箍棒（如意伸缩演示）/ Wukong + demo rod (grows/shrinks)
	_cloud("cloud", Vector3(0, 1.15, -4.0))
	_spawn(A_WK, "wk", Vector3(0, 1.55, -4.0), 180.0)
	actors["wk"].play_action("idle")
	actors["wk"].set_expression("happy")
	var rod: Variant = W_ROD.new()
	rod.stretch = 1.4
	rod.position = Vector3(1.1, 0.9, -4.0)
	world.add_child(rod)
	props["rod"] = rod
	# 八戒沙僧持械展演 / Bajie & Wujing with their weapons
	_spawn(A_BJ, "bj", Vector3(-2.6, 0, -3.4), 30.0)
	actors["bj"].play_action("idle")
	actors["bj"].set_expression("happy")
	_spawn(A_SWJ, "swj", Vector3(2.6, 0, -3.4), -30.0)
	actors["swj"].play_action("idle")
	actors["swj"].set_expression("happy")
	_cut(Vector3(0, 1.9, -0.6), Vector3(0, 1.7, -4.0))

func _upd_s5() -> void:
	## 悟空金箍棒伸缩→八戒钉耙展演→沙僧宝杖展演 / rod demo → rake → staff
	var tl := t - scene_start
	# 金箍棒如意伸缩（缩放呼吸）/ the rod breathes longer and shorter
	var rod: Variant = props.get("rod", null)
	if rod != null:
		rod.scale.y = 1.0 + 0.4 * (0.5 + 0.5 * sin(tl * 1.6))
	if tl < 4.0:
		# 悟空云上演棒（人+云全貌 4.2m）/ Wukong+cloud full at 4.2 m
		_cam(Vector3(0, 2.0, 0.2), Vector3(0, 1.9, -4.0))
		if _once("s5_wk"):
			actors["wk"].play_action("attack", 0.5)
			_fx(FX_HIT, Vector3(1.1, 2.0, -4.0))
	elif tl < 8.0:
		# 八戒钉耙展演（4.0m）/ Bajie's rake showcase at 4.0 m
		_cam(Vector3(-2.6, 1.7, 0.6), Vector3(-2.6, 1.25, -3.4))
		if _once("s5_bj"):
			actors["bj"].play_action("attack", 0.5)
			actors["bj"].start_talking()
			_fx(FX_HIT, Vector3(-2.6, 1.9, -3.2))
	else:
		# 沙僧宝杖展演（4.0m）/ Wujing's staff showcase at 4.0 m
		_cam(Vector3(2.6, 1.7, 0.6), Vector3(2.6, 1.25, -3.4))
		if _once("s5_swj"):
			actors["bj"].stop_talking()
			actors["swj"].play_action("attack", 0.5)
			_fx(FX_HIT, Vector3(2.6, 1.9, -3.2))

## ============================================================
## 第 7 场：文官方队 / Scene 6: scholar squad
## ============================================================

func _build_s6() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	_mount(A_ZGL, "zgl", Vector3(-1.8, 0, -10.0), 0.0)
	actors["zgl_rider"].set_expression("happy")
	_mount(A_ZYU, "zyu", Vector3(0, 0, -10.8), 0.0)
	actors["zyu_rider"].set_expression("happy")
	_mount(A_SM, "sm", Vector3(1.8, 0, -11.6), 0.0)
	actors["sm_rider"].set_expression("happy")
	_cut(Vector3(5.4, 1.7, -8.0), Vector3(0, 1.5, -10.5))

func _upd_s6() -> void:
	## 文官骑马缓行跟拍→诸葛亮致意→全景 / scholar tracking → Zhuge CU → wide
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	for key in ["zgl", "zyu", "sm"]:
		actors[key].position.z = lerpf(-10.5, 5.0, k)
		actors[key].play_gait("walk")
	if tl < 4.5:
		# 侧面跟拍 / side tracking
		var zz: float = lerpf(-9.0, 2.0, k)
		_cam(Vector3(5.2, 1.8, zz), Vector3(0, 1.5, zz - 1.0))
	elif tl < 8.5:
		# 诸葛亮羽扇致意 / Zhuge Liang fan salute CU
		_cam(Vector3(1.4, 1.9, 0.6), Vector3(-1.8, 1.8, 2.4))
		if _once("s6_zgl"):
			actors["zgl_rider"].start_talking()
			actors["zgl_rider"].set_expression("happy")
	else:
		# 全景通过 / wide passing
		_cam(Vector3(-5.4, 2.0, 6.0), Vector3(0, 1.5, 1.5))
		if _once("s6_stop"):
			actors["zgl_rider"].stop_talking()
			actors["zgl_rider"].play_action("cheer")

## ============================================================
## 第 8 场：张飞插曲 / Scene 7: Zhang Fei's incident
## ============================================================

func _build_s7() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_TB, "tb", Vector3(0, 1.16, 6.6), 180.0, false)
	actors["tb"].play_action("idle")
	_mount(A_TS, "ts", Vector3(0, 0, 4.6), 180.0, false, true)
	actors["ts_rider"].set_expression("happy")
	_cloud("cloud", Vector3(2.9, 1.15, 4.2))
	_spawn(A_WK, "wk", Vector3(2.9, 1.55, 4.2), 180.0)
	actors["wk"].play_action("idle")
	actors["wk"].set_expression("happy")
	_spawn(A_ZF, "zf", Vector3(-2.4, 0, 1.2), 45.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("happy")
	_cut(Vector3(0, 1.8, 5.4), Vector3(-2.4, 1.3, 1.2))

func _upd_s7() -> void:
	## 张飞吼叫→唐僧瞪眼→张飞鞠躬→悟空笑滚 / roar → glare → bow → Wukong rolls
	var tl := t - scene_start
	if tl < 4.0:
		# 张飞没忍住（3.6m 全身）/ Zhang Fei can't help it, full figure at 3.6 m
		_cam(Vector3(-2.4, 1.7, 4.8), Vector3(-2.4, 1.3, 1.2))
		if _once("s7_roar"):
			actors["zf"].play_action("cheer")
			actors["zf"].start_talking()
			actors["zf"].set_expression("angry")
	elif tl < 7.5:
		# 唐僧轻轻一瞪（人马全貌 4.9m）/ Tang Seng's glare, full mounted 4.9 m
		_cam(Vector3(2.4, 2.2, 8.8), Vector3(0, 1.8, 4.6))
		if _once("s7_glare"):
			actors["zf"].stop_talking()
			actors["ts_rider"].set_expression("angry")
			actors["ts_rider"].play_action("point")
	elif tl < 10.5:
		# 张飞秒变乖鞠躬（3.6m）/ instant apology bow at 3.6 m
		_cam(Vector3(-2.4, 1.7, 5.0), Vector3(-2.4, 1.2, 1.2))
		if _once("s7_bow"):
			actors["zf"].play_action("bow")
			actors["zf"].set_expression("sad")
			actors["zf"].start_talking()
	else:
		# 悟空笑得打滚（云上起伏，3.5m 全貌）/ Wukong rolling with laughter
		var bob: float = sin((tl - 10.5) * 6.0) * 0.25
		actors["wk"].position.y = 1.55 + bob
		actors["cloud"].position.y = 1.15 + bob
		_cam(Vector3(2.9, 2.1, 0.7), Vector3(2.9, 1.7, 4.2))
		if _once("s7_wk"):
			actors["zf"].stop_talking()
			actors["wk"].play_action("laugh")
			actors["wk"].set_expression("laugh")

## ============================================================
## 第 9 场：养生操环节 / Scene 8: calm-down exercises
## ============================================================

func _build_s8() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_mount(A_TS, "ts", Vector3(0, 0, 5.0), 180.0, false, true)
	actors["ts_rider"].set_expression("happy")
	# 全场横排跟练 / the ground squad in a line
	_spawn(A_LVBU, "lvbu", Vector3(-3.5, 0, -0.5), 0.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("pain")
	_spawn(A_YS, "ys", Vector3(-2.1, 0, -0.8), 0.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("pain")
	_spawn(A_ZF, "zf", Vector3(-0.7, 0, -1.0), 0.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(0.7, 0, -1.0), 0.0)
	actors["cc"].play_action("idle")
	_spawn(A_GY, "gy", Vector3(2.1, 0, -0.8), 0.0)
	actors["gy"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(3.5, 0, -0.5), 0.0)
	actors["mc"].play_action("idle")
	_spawn(A_HZ, "hz", Vector3(4.8, 0, -0.2), 0.0)
	actors["hz"].play_action("idle")
	_cut(Vector3(0, 1.9, 5.4), Vector3(0, 1.3, -0.8))

func _upd_s8() -> void:
	## 唐僧领操→全员行礼深呼吸→捂腰跟练特写 / led drill → bows → clutching backs
	var tl := t - scene_start
	if tl < 5.0:
		# 唐僧领操（5.2m 人马全貌）/ Tang Seng leading at 5.2 m
		_cam(Vector3(0, 2.0, 9.6), Vector3(0, 1.5, 5.0))
		if _once("s8_lead"):
			actors["ts_rider"].play_action("point")
			actors["ts_rider"].start_talking()
		if tl > 4.0:
			actors["ts_rider"].stop_talking()
	elif tl < 9.5:
		# 全员行礼（慢速抬手弯腰）/ everyone bows slowly
		_cam(Vector3(0, 1.9, 6.0), Vector3(0, 1.2, -0.8))
		if _once("s8_bow"):
			for key in ["lvbu", "ys", "zf", "cc", "gy", "mc", "hz"]:
				actors[key].play_action("bow")
	else:
		# 吕布袁绍捂腰跟练特写（3.9m）/ Lü Bu & Yuan Shao at 3.9 m
		_cam(Vector3(-2.8, 1.7, 3.2), Vector3(-2.8, 1.1, -0.6))
		if _once("s8_pain"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("pain")
			actors["lvbu"].start_talking()

## ============================================================
## 第 10 场：华佗把脉 / Scene 9: Hua Tuo's pulse check
## ============================================================

func _build_s9() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_spawn(A_HT, "ht", Vector3(0.8, 0, 0.4), -150.0, false)
	actors["ht"].play_action("idle")
	actors["ht"].set_expression("happy")
	_spawn(A_LVBU, "lvbu", Vector3(-0.8, 0, 0.0), 160.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("happy")
	_spawn(A_ZF, "zf", Vector3(-2.8, 0, -0.8), 150.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(2.8, 0, -0.8), -150.0)
	actors["cc"].play_action("idle")
	_spawn(A_YS, "ys", Vector3(4.2, 0, -1.2), -150.0)
	actors["ys"].play_action("idle")
	_cut(Vector3(1.8, 1.6, 2.8), Vector3(0, 1.2, 0.2))

func _upd_s9() -> void:
	## 把脉两人中景→吕布挺胸→众将挺胸全景 / pulse two-shot → chest out → wide
	var tl := t - scene_start
	if tl < 5.0:
		# 把脉中景 / pulse-taking two-shot
		_cam(Vector3(1.8, 1.6, 3.0), Vector3(0, 1.25, 0.2))
		if _once("s9_ht"):
			actors["ht"].start_talking()
			actors["ht"].play_action("point")
		if tl > 4.0:
			actors["ht"].stop_talking()
			actors["ht"].set_expression("happy")
			actors["ht"].play_action("idle")
	elif tl < 9.0:
		# 吕布挺胸（自豪，3.8m）/ Lü Bu's proud chest-out at 3.8 m
		_cam(Vector3(-2.6, 1.7, 3.0), Vector3(-0.8, 1.25, 0.0))
		if _once("s9_lvbu"):
			actors["lvbu"].play_action("cheer")
			actors["lvbu"].set_expression("happy")
			actors["lvbu"].start_talking()
	else:
		# 众将挺胸全景 / everyone chest-out wide
		_cam(Vector3(0, 1.9, 6.2), Vector3(0, 1.2, -0.8))
		if _once("s9_wide"):
			actors["lvbu"].stop_talking()
			for key in ["zf", "cc", "ys"]:
				actors[key].play_action("cheer")

## ============================================================
## 第 11 场：唐僧致辞 / Scene 10: Tang Seng's address
## ============================================================

func _build_s10() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	_mount(A_TS, "ts", Vector3(0, 0, -9.0), 0.0, false, true)
	actors["ts_rider"].set_expression("happy")
	_cloud("cloud", Vector3(2.2, 1.15, -8.4))
	_spawn(A_WK, "wk", Vector3(2.2, 1.55, -8.4), 0.0)
	actors["wk"].play_action("idle")
	_spawn(A_BJ, "bj", Vector3(-2.4, 0, -8.6), 0.0)
	actors["bj"].play_action("walk")
	actors["bj"].set_expression("happy")
	_spawn(A_SWJ, "swj", Vector3(-3.8, 0, -8.6), 0.0)
	actors["swj"].play_action("walk")
	actors["swj"].set_expression("happy")
	_cut(Vector3(2.6, 1.8, -5.4), Vector3(0, 1.6, -9.0))

func _upd_s10() -> void:
	## 白马缓行致辞跟拍→金光洒场→全景 / tracking address → golden dust → wide
	var tl := t - scene_start
	var k: float = clampf(tl / 10.0, 0.0, 1.0)
	# 队伍沿红毯缓行 / the column strolling along the carpet
	actors["ts"].position.z = lerpf(-9.0, 2.0, k)
	actors["cloud"].position.z = lerpf(-8.4, 2.4, k)
	actors["wk"].position.z = lerpf(-8.4, 2.4, k)
	actors["bj"].position.z = lerpf(-8.6, 1.8, k)
	actors["swj"].position.z = lerpf(-8.6, 1.8, k)
	if tl < 4.0:
		# 侧面跟拍致辞 / side tracking address
		var zz: float = lerpf(-8.0, -3.0, clampf(tl / 4.0, 0.0, 1.0))
		_cam(Vector3(3.2, 1.8, zz + 1.5), Vector3(0, 1.6, zz))
		if _once("s10_ts"):
			actors["ts_rider"].start_talking()
			actors["ts_rider"].play_action("point")
	elif tl < 8.0:
		# 金光洒场 / golden dust falls
		_cam(Vector3(0, 2.0, -1.0), Vector3(0, 1.6, -6.0))
		if _once("s10_gold"):
			actors["ts_rider"].stop_talking()
			actors["ts_rider"].set_expression("happy")
			_fx(FX_GOLD, Vector3(0, 1.2, -4.0))
	else:
		# 行进全景 / marching wide
		_cam(Vector3(-4.8, 2.0, -2.0), Vector3(0, 1.4, 1.5))
		if _once("s10_wide"):
			actors["wk"].play_action("cheer")
			actors["bj"].play_action("cheer")
			actors["swj"].play_action("cheer")

## ============================================================
## 第 12 场：圆满礼成 / Scene 11: grand finale
## ============================================================

func _build_s11() -> void:
	_parade_ground()
	_make_review_stand(world, Vector3(0, 0, 7))
	# 全员弧形列队（唐僧 C 位骑白马）/ full cast arc, Tang Seng center on horse
	_mount(A_TS, "ts", Vector3(0, 0, 1.4), 0.0, false, true)
	actors["ts_rider"].set_expression("happy")
	_spawn(A_TB, "tb", Vector3(-2.0, 0, 0.6), 15.0, false)
	actors["tb"].play_action("idle")
	_spawn(A_HT, "ht", Vector3(2.0, 0, 0.6), -15.0, false)
	actors["ht"].play_action("idle")
	_spawn(A_LVBU, "lvbu", Vector3(-4.4, 0, -0.6), 24.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("happy")
	_spawn(A_ZF, "zf", Vector3(-3.2, 0, 0.0), 18.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("happy")
	_spawn(A_GY, "gy", Vector3(-5.5, 0, -1.4), 30.0)
	actors["gy"].play_action("idle")
	_spawn(A_ZY, "zy", Vector3(-1.2, 0, -0.4), 8.0)
	actors["zy"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(4.4, 0, -0.6), -24.0)
	actors["mc"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(3.2, 0, 0.0), -18.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("happy")
	_spawn(A_YS, "ys", Vector3(5.5, 0, -1.4), -30.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("happy")
	_spawn(A_BJ, "bj", Vector3(-1.0, 0, 2.4), 6.0)
	actors["bj"].play_action("idle")
	actors["bj"].set_expression("happy")
	_spawn(A_SWJ, "swj", Vector3(1.0, 0, 2.4), -6.0)
	actors["swj"].play_action("idle")
	actors["swj"].set_expression("happy")
	_cloud("cloud", Vector3(-6.8, 1.5, -2.5))
	_spawn(A_WK, "wk", Vector3(-6.8, 1.9, -2.5), 20.0)
	actors["wk"].play_action("idle")
	actors["wk"].set_expression("happy")
	_cut(Vector3(0, 2.2, 9.0), Vector3(0, 1.4, 0.8))

func _upd_s11() -> void:
	## 全员喝彩→悟空筋斗云横飞特技→金光满屏收尾 / cheer → cloud dash → golden end
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	_cam(Vector3(0, 2.2, lerpf(9.2, 7.6, k)), Vector3(0, 1.4, 0.8))
	if _once("s11_cheer"):
		actors["ts_rider"].play_action("cheer")
		for key in ["tb", "ht", "lvbu", "zf", "gy", "zy", "mc", "cc", "ys", "bj", "swj"]:
			actors[key].play_action("cheer")
		_fx(FX_GOLD, Vector3(-3.5, 1.0, 1.2))
		_fx(FX_GOLD, Vector3(3.5, 1.0, 1.2))
	if tl > 4.0 and tl < 8.5:
		# 悟空筋斗云横飞特技 / Wukong's cloud dash across the field
		var dk: float = clampf((tl - 4.0) / 4.5, 0.0, 1.0)
		actors["cloud"].position = Vector3(lerpf(-9.0, 9.0, dk), 2.3, lerpf(-3.0, -1.0, dk))
		actors["wk"].position = actors["cloud"].position + Vector3(0, 0.4, 0)
		actors["wk"].play_action("cheer")
		if tl > 6.0 and _once("s11_slash"):
			_fx(FX_SLASH, Vector3(0, 2.6, -2.0))
	if tl > 9.0 and _once("s11_gold"):
		_fx(FX_GOLD, Vector3(0, 1.2, 1.0))
		_fx(FX_HIT, Vector3(0, 2.4, 0.8))
