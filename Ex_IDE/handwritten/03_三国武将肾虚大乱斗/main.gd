extends Node3D
## ============================================================
## 《三国武将肾虚大乱斗》电影时间线 / Cinematic timeline
## 中文：10 场 × 12 秒 = 120 秒。爆笑恶搞：华佗义诊把出武将肾虚，
##      肾虚队 vs 肾气十足队大乱斗，肾虚队惨败举白旗，
##      结尾华佗开方提示补肾。打斗+特效密集（火花/冲击波/刀光/
##      箭矢/烟雾/金光）。
## English: 10 scenes × 12 s = 120 s. Hilarious parody: Hua Tuo's free
##          clinic exposes kidney-deficient generals; the Deficiency
##          Squad brawls the Robust-Qi Squad and loses; ends with a
##          kidney-care prescription. Fight- and FX-heavy.
## ============================================================

## ---------- 素材 / Assets（渲染管线已全部导出到 res://assets/）----------
const A_SKY := preload("res://assets/scene_sky_env.gd")          # 天空 / sky
const A_CAMP := preload("res://assets/scene_army_camp.gd")       # 军营 / army camp
const A_GRASS := preload("res://assets/scene_grassland.gd")      # 草原战场 / grassland
const A_MTN := preload("res://assets/scene_mountain_range.gd")   # 山川 / mountains
const A_HT := preload("res://assets/char_huatuo.gd")             # 华佗 / Hua Tuo
const A_LVBU := preload("res://assets/char_lvbu.gd")             # 吕布 / Lü Bu
const A_ZF := preload("res://assets/char_zhangfei.gd")           # 张飞 / Zhang Fei
const A_CC := preload("res://assets/char_caocao.gd")             # 曹操 / Cao Cao
const A_DZ := preload("res://assets/char_dongzhuo.gd")           # 董卓 / Dong Zhuo
const A_YS := preload("res://assets/char_yuanshao.gd")           # 袁绍 / Yuan Shao
const A_ZY := preload("res://assets/char_zhaoyun.gd")            # 赵云 / Zhao Yun
const A_GY := preload("res://assets/char_guanyu.gd")             # 关羽 / Guan Yu
const A_MC := preload("res://assets/char_machao.gd")             # 马超 / Ma Chao
const A_HZ := preload("res://assets/char_huangzhong.gd")         # 黄忠 / Huang Zhong
const A_SHU := preload("res://assets/soldier_shu.gd")            # 蜀兵 / Shu soldier
const FX_CLASH := preload("res://assets/fx_clash_spark.gd")      # 火花 / clash spark
const FX_HIT := preload("res://assets/fx_hit_burst.gd")          # 星芒 / hit burst
const FX_AURA := preload("res://assets/fx_aura_force.gd")        # 气场 / aura
const FX_GOLD := preload("res://assets/fx_golden_light.gd")      # 金光 / golden light
const FX_SLASH := preload("res://assets/fx_slash_arc.gd")        # 刀光 / slash arc
const FX_DUEL := preload("res://assets/fx_duel_shockwave.gd")    # 单挑冲击波 / duel shockwave
const FX_PUFF := preload("res://assets/fx_transform_puff.gd")    # 烟雾 / smoke puff
const FX_DUST := preload("res://assets/fx_horse_dust.gd")        # 尘暴 / dust
const FX_ARROW := preload("res://assets/fx_arrow_shot.gd")       # 箭矢 / arrow shot

## 中文：分场时长数组（打斗场加长到 16s，总长 142s——不强行凑 2 分钟）
## English: per-scene durations (fight scenes extended to 16 s, total 142 s)
const SCENE_DURS := [12.0, 12.0, 12.0, 12.0, 12.0, 16.0, 16.0, 12.0, 14.0, 12.0]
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
	# 中文：fov=38 长焦压缩 + 电影黑边 / telephoto look + letterbox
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

## ============================================================
## 转场与场景规范化 / Transitions & scene normalization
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
	## 中文：关闭全场景动态阴影——Movie Maker 离屏渲染下球体角色的
	##      自阴影会剧烈闪烁 / disable all shadows: sphere-limb self-shadow
	##      flickers badly in offscreen Movie Maker rendering
	for n in p.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l:
			l.shadow_enabled = false

## ============================================================
## 相机与生成工具 / Camera & spawn helpers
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

## ---------- 道具 / Props ----------

func _make_clinic_desk(p: Node, pos: Vector3, rot_y: float) -> void:
	## 中文：义诊摊——长案+红底金字招牌+药葫芦+脉枕
	## English: clinic stall — table + red signboard + gourds + pulse pillow
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mbox(g, Vector3(2.6, 0.10, 1.0), Vector3(0, 0.78, 0), Color(0.45, 0.30, 0.16))
	for sx in [-1.15, 1.15]:
		_mbox(g, Vector3(0.12, 0.78, 0.8), Vector3(sx, 0.39, 0), Color(0.40, 0.26, 0.14))
	# 招牌：红底金框 / signboard: red with gold frame
	_mbox(g, Vector3(1.5, 0.62, 0.05), Vector3(0, 1.55, -0.28), Color(0.72, 0.15, 0.12))
	_mbox(g, Vector3(1.56, 0.68, 0.02), Vector3(0, 1.55, -0.30), Color(0.85, 0.68, 0.25), Vector3.ZERO, 0.7, 0.4)
	_mbox(g, Vector3(1.56, 0.05, 0.02), Vector3(0, 1.55, -0.26), Color(0.85, 0.68, 0.25), Vector3.ZERO, 0.7, 0.4)
	# 药葫芦 ×2（上下双球）/ gourds x2 (stacked twin bulbs)
	for gx in [-0.85, -0.55]:
		_msph(g, 0.09, Vector3(gx, 0.92, 0.1), Color(0.62, 0.38, 0.12))
		_msph(g, 0.065, Vector3(gx, 1.06, 0.1), Color(0.68, 0.42, 0.14))
	# 号脉脉枕 / pulse pillow
	_mcyl(g, 0.07, 0.07, 0.16, Vector3(0.55, 0.86, 0.1), Color(0.85, 0.80, 0.68), Vector3(0, 0, 90), 0.0, 0.9, 10)

func _make_scroll(p: Node, pos: Vector3, rot_y: float, w: float, h: float) -> void:
	## 中文：展开的药方卷轴——木轴+纸面+金线格 / unrolled prescription scroll
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	p.add_child(g)
	_mbox(g, Vector3(w, h, 0.02), Vector3(0, 0, 0), Color(0.93, 0.88, 0.74))
	_mcyl(g, 0.025, 0.025, h + 0.1, Vector3(-w * 0.5 - 0.04, 0, 0), Color(0.42, 0.26, 0.12), Vector3(0, 0, 90), 0.2, 0.6, 8)
	_mcyl(g, 0.025, 0.025, h + 0.1, Vector3(w * 0.5 + 0.04, 0, 0), Color(0.42, 0.26, 0.12), Vector3(0, 0, 90), 0.2, 0.6, 8)
	for i in range(4):
		_mbox(g, Vector3(w * 0.7, 0.015, 0.005), Vector3(0, h * 0.3 - i * h * 0.2, 0.012), Color(0.35, 0.28, 0.18))

func _make_white_flag(p: Node, hand: Node3D) -> void:
	## 中文：白旗——旗杆+白旗面，挂到袁绍右手 / white flag on Yuan Shao's hand
	var g := Node3D.new()
	g.position = Vector3(0, -0.02, 0.01)
	hand.add_child(g)
	g.rotation_degrees = Vector3(0, 0, -12)
	_mcyl(g, 0.012, 0.012, 1.5, Vector3(0, 0.75, 0), Color(0.5, 0.38, 0.2), Vector3.ZERO, 0.2, 0.7, 6)
	_mbox(g, Vector3(0.52, 0.34, 0.015), Vector3(0.28, 1.28, 0), Color(0.95, 0.95, 0.95))
	props["flag"] = g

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
## 第 1 场：义诊开张 / Scene 0: clinic opens
## ============================================================

func _build_s0() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var camp: Variant = A_CAMP.new()
	camp.position = Vector3(0, 0, -26)   # 军营挪远作背景——帐篷不能挡诊台
	world.add_child(camp)                # camp pushed back: tents must not block
	_make_clinic_desk(world, Vector3(0, 0, -2.0), 0.0)
	# 华佗站诊桌侧面（桌后会被招牌挡住）/ Hua Tuo beside the desk (sign blocks)
	_spawn(A_HT, "ht", Vector3(1.5, 0, -2.3), -30.0, false)
	actors["ht"].play_action("idle")
	actors["ht"].set_expression("happy")
	# 排队武将 / generals queuing
	_spawn(A_LVBU, "lvbu", Vector3(2.4, 0, 0.6), -150.0)
	actors["lvbu"].play_action("idle")
	_spawn(A_ZF, "zf", Vector3(3.8, 0, 1.8), -155.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(5.0, 0, 3.0), -160.0)
	actors["cc"].play_action("idle")
	_cut(Vector3(0, 1.75, 0.4), Vector3(0, 1.6, -2.0))

func _upd_s0() -> void:
	## 招牌特写→华佗中景→排队全景 / sign CU → Hua Tuo medium → queue wide
	var tl := t - 0.0
	if tl < 4.0:
		# 招牌特写（无特效遮挡——星芒/金光在 3m 内都是巨型光柱）
		# sign CU bare — no FX: flares turn into giant beams up close
		_cam(Vector3(0, 1.75, 0.6), Vector3(0, 1.6, -2.0))
	elif tl < 8.0:
		# 华佗中景（诊桌侧面，不被招牌挡）/ Hua Tuo medium, clear of the sign
		_cam(Vector3(0.9, 1.6, 0.4), Vector3(1.5, 1.3, -2.3))
		if _once("s0_ht"):
			actors["ht"].start_talking()
		if tl > 7.0:
			actors["ht"].stop_talking()
	else:
		# 排队长龙全景 / the queue wide shot
		_cam(Vector3(1.8, 2.0, 6.4), Vector3(2.6, 1.2, 1.2))
		if _once("s0_queue"):
			actors["lvbu"].play_action("walk")
			actors["zf"].play_action("walk")

## ============================================================
## 第 2 场：吕布中招 / Scene 1: Lü Bu diagnosed
## ============================================================

func _build_s1() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	_make_clinic_desk(world, Vector3(0, 0, -2.0), 0.0)
	_spawn(A_HT, "ht", Vector3(1.5, 0, -2.3), -30.0, false)
	actors["ht"].play_action("point")
	_spawn(A_LVBU, "lvbu", Vector3(0, 0, -0.7), 0.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("determined")
	_cut(Vector3(1.8, 1.6, 1.8), Vector3(0.6, 1.3, -1.9))

func _upd_s1() -> void:
	## 号脉双人→举戟三秒喘气→颓然认虚 / pulse two-shot → gasping lift → slump
	var tl := t - scene_start
	if tl < 4.0:
		# 号脉双人中景 / pulse-taking two-shot
		_cam(Vector3(1.8, 1.6, 1.8), Vector3(0, 1.3, -1.8))
		if _once("s1_ht"):
			actors["ht"].start_talking()
			actors["ht"].set_expression("think")
		if tl > 1.2 and _once("s1_gold"):
			_fx(FX_HIT, Vector3(-0.5, 1.25, -2.8))
		if tl > 3.2:
			actors["ht"].stop_talking()
			actors["ht"].set_expression("happy")
	elif tl < 8.0:
		# 吕布举戟（attack 后瞬间力竭）/ Lü Bu lifts, then falters
		_cam(Vector3(2.4, 1.7, 2.2), Vector3(0, 1.6, -0.7))
		if tl > 4.2 and _once("s1_lift"):
			actors["lvbu"].play_action("attack", 0.6)
			_fx(FX_HIT, Vector3(0, 2.4, -0.7))
		if tl > 5.8 and _once("s1_gasp"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("pain")
			actors["lvbu"].start_talking()
			shake = 0.2
	else:
		# 颓然扶戟 / slumping on the halberd
		_cam(Vector3(1.4, 1.6, 1.2), Vector3(0, 1.35, -0.9))
		if _once("s1_stop"):
			actors["lvbu"].stop_talking()
			actors["lvbu"].set_expression("sad")

## ============================================================
## 第 3 场：张飞曹操 / Scene 2: Zhang Fei & Cao Cao symptoms
## ============================================================

func _build_s2() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var camp: Variant = A_CAMP.new()
	world.add_child(camp)
	_spawn(A_ZF, "zf", Vector3(-2.4, 0, -0.4), 40.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(2.4, 0, -0.4), -40.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("think")
	_cut(Vector3(0, 1.7, 4.6), Vector3(0, 1.3, -0.4))

func _upd_s2() -> void:
	## 张飞吼后扶腰→曹操擦汗嘴硬→双人全景 / roar→clutch back→sweat→two-shot
	var tl := t - scene_start
	if tl < 4.5:
		# 张飞大吼（cheer）后闪腰（hit）/ Zhang Fei roars then clutches back
		_cam(Vector3(-2.4, 1.6, 3.2), Vector3(-2.4, 1.2, -0.4))
		if _once("s2_roar"):
			actors["zf"].play_action("cheer")
			actors["zf"].start_talking()
		if tl > 2.6 and _once("s2_back"):
			actors["zf"].stop_talking()
			actors["zf"].play_action("hit")
			actors["zf"].set_expression("pain")
			_fx(FX_HIT, Vector3(-2.4, 1.2, -0.2))
			shake = 0.3
	elif tl < 8.5:
		# 曹操盗汗擦汗 / Cao Cao sweating
		_cam(Vector3(2.4, 1.6, 3.2), Vector3(2.4, 1.2, -0.4))
		if _once("s2_cc"):
			actors["cc"].start_talking()
			actors["cc"].set_expression("sad")
			_fx(FX_PUFF, Vector3(2.4, 2.0, -0.3))
		if tl > 7.4:
			actors["cc"].stop_talking()
			actors["cc"].set_expression("contempt")
	else:
		# 双人全景 / two-shot wide
		_cam(Vector3(0, 1.8, 5.6), Vector3(0, 1.2, -0.4))
		if _once("s2_wide"):
			actors["zf"].play_action("idle")
			actors["zf"].set_expression("sad")
			actors["cc"].play_action("idle")

## ============================================================
## 第 4 场：开诊断书 / Scene 3: the verdict
## ============================================================

func _build_s3() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 华佗持卷轴宣读（卷轴偏侧不挡脸）/ Hua Tuo reading, scroll off his face
	_spawn(A_HT, "ht", Vector3(0, 0, 2.2), 0.0, false)
	actors["ht"].play_action("idle")
	actors["ht"].set_expression("happy")
	_make_scroll(world, Vector3(0.55, 1.15, 1.9), 0.0, 1.4, 0.7)
	# 肾虚队（左，垂头丧气）/ Deficiency Squad (left, deflated)
	_spawn(A_LVBU, "lvbu", Vector3(-4.6, 0, -1.2), 30.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("sad")
	_spawn(A_ZF, "zf", Vector3(-3.3, 0, -1.8), 22.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("sad")
	_spawn(A_CC, "cc", Vector3(-2.0, 0, -2.2), 14.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("sad")
	_spawn(A_DZ, "dz", Vector3(-0.7, 0, -2.5), 8.0)
	actors["dz"].play_action("idle")
	actors["dz"].set_expression("sad")
	_spawn(A_YS, "ys", Vector3(0.7, 0, -2.6), 4.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("sad")
	# 肾好队（右，神采奕奕）/ Robust Squad (right, glowing)
	_spawn(A_ZY, "zy", Vector3(2.1, 0, -2.6), -4.0)
	actors["zy"].play_action("idle")
	_spawn(A_GY, "gy", Vector3(3.4, 0, -2.4), -10.0)
	actors["gy"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(4.7, 0, -2.0), -18.0)
	actors["mc"].play_action("idle")
	_spawn(A_HZ, "hz", Vector3(5.9, 0, -1.4), -26.0)
	actors["hz"].play_action("idle")
	_cut(Vector3(0.6, 1.55, 4.6), Vector3(0, 1.3, 2.2))

func _upd_s3() -> void:
	## 卷轴特写→横扫两队→全景 / scroll CU → sweep both teams → wide
	var tl := t - scene_start
	if tl < 4.0:
		# 华佗读卷中景（脸在卷轴上方可读）/ reading shot, face above scroll
		_cam(Vector3(1.2, 1.65, 4.4), Vector3(0.15, 1.45, 2.2))
		if _once("s3_ht"):
			actors["ht"].start_talking()
		if tl > 1.2 and _once("s3_gold"):
			_fx(FX_HIT, Vector3(0.55, 1.65, 1.9))
		if tl > 3.2:
			actors["ht"].stop_talking()
	elif tl < 8.5:
		# 横移扫过两队 / pan across both squads
		var k: float = clampf((tl - 4.0) / 4.5, 0.0, 1.0)
		_cam(Vector3(lerpf(-3.6, 3.6, k), 1.9, 3.4), Vector3(lerpf(-3.6, 3.6, k), 1.3, -2.0))
		if _once("s3_sweep"):
			actors["lvbu"].set_expression("sad")
			actors["zy"].play_action("cheer")
			actors["mc"].play_action("cheer")
	else:
		_cam(Vector3(0, 2.1, 7.2), Vector3(0, 1.3, -1.2))
		if _once("s3_wide"):
			actors["ht"].start_talking()
			actors["ht"].play_action("point")

## ============================================================
## 第 5 场：两队叫阵 / Scene 4: the camps face off
## ============================================================

func _build_s4() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -46)
	world.add_child(mtn)
	# 肾虚队（左，面向 +X）/ Deficiency Squad (left, facing +X)
	_spawn(A_LVBU, "lvbu", Vector3(-2.9, 0, 0.9), 78.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("determined")
	_spawn(A_ZF, "zf", Vector3(-3.4, 0, -0.9), 95.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(-2.8, 0, -2.6), 105.0)
	actors["cc"].play_action("idle")
	# 肾好队（右，面向 -X）/ Robust Squad (right, facing -X)
	_spawn(A_ZY, "zy", Vector3(2.9, 0, 0.9), -78.0)
	actors["zy"].play_action("idle")
	actors["zy"].set_expression("determined")
	_spawn(A_GY, "gy", Vector3(3.4, 0, -0.9), -95.0)
	actors["gy"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(2.9, 0, -2.6), -105.0)
	actors["mc"].play_action("idle")
	_spawn(A_HZ, "hz", Vector3(3.7, 0, -4.2), -80.0)
	actors["hz"].play_action("idle")
	_cut(Vector3(0, 1.9, 7.0), Vector3(0, 1.35, -0.8))

func _upd_s4() -> void:
	## 全景对峙→肾虚队气势虚→肾好队气场全开 / face-off wide → weak aura → strong aura
	var tl := t - scene_start
	if tl < 4.5:
		# 对峙全景 / face-off wide
		_cam(Vector3(0, 1.9, 7.4), Vector3(0, 1.35, -0.8))
		if _once("s4_face"):
			actors["lvbu"].start_talking()
			actors["lvbu"].play_action("point")
		if tl > 3.4:
			actors["lvbu"].stop_talking()
			actors["lvbu"].play_action("idle")
	elif tl < 8.5:
		# 肾虚队侧面（集体捂腰没气势）/ Deficiency side (limp aura)
		_cam(Vector3(-5.6, 1.6, 3.6), Vector3(-2.8, 1.2, -0.8))
		if _once("s4_weak"):
			actors["zf"].set_expression("pain")
			actors["cc"].set_expression("sad")
			actors["lvbu"].set_expression("sad")
	else:
		# 肾好队侧面（气势欢呼——不用 aura，其金色气柱会糊画面）
		# Robust side cheering — no aura FX: its gold column whites out
		_cam(Vector3(5.6, 1.6, 3.6), Vector3(2.8, 1.3, -0.8))
		if _once("s4_strong"):
			actors["zy"].play_action("cheer")
			actors["gy"].play_action("cheer")
			actors["mc"].play_action("cheer")

## ============================================================
## 第 6 场：吕布落败 / Scene 5: Lü Bu loses (big FX duel)
## ============================================================

func _build_s5() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	_spawn(A_LVBU, "lvbu", Vector3(1.4, 0, -0.6), -70.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("determined")
	_spawn(A_ZY, "zy", Vector3(-1.4, 0, -0.6), 70.0)
	actors["zy"].play_action("idle")
	actors["zy"].set_expression("determined")
	_cut(Vector3(0, 1.8, 4.6), Vector3(0, 1.35, -0.6))

func _upd_s5() -> void:
	## 冲刺对拼→喘气破绽→挑飞金冠（特效连发）/ charge clash → gasp gap → crown pop
	var tl := t - scene_start
	# 对冲走位 / closing in
	if tl < 1.2:
		actors["lvbu"].position.z = lerpf(-3.0, -0.6, clampf(tl / 1.2, 0.0, 1.0))
		actors["lvbu"].play_action("run")
		actors["zy"].position.z = lerpf(-3.0, -0.6, clampf(tl / 1.2, 0.0, 1.0))
		actors["zy"].play_action("run")
		_cam(Vector3(-0.2, 1.7, 1.8), Vector3(0, 1.3, -2.0))
	# 回合制慢攻（speed 0.45 大幅放慢，每次触发一次让动画完整播完）
	# round-based slow attacks: speed 0.45, triggered once, plays in full
	if tl > 1.4 and tl < 4.2 and actors["lvbu"].action != "attack":
		actors["lvbu"].play_action("attack", 0.45)
		actors["zy"].play_action("idle")
	if tl > 4.4 and tl < 7.2 and actors["zy"].action != "attack":
		actors["zy"].play_action("attack", 0.45)
		actors["lvbu"].play_action("idle")
	if tl > 2.4 and _once("s5_c1"):
		_fx(FX_CLASH, Vector3(0, 1.7, -0.6))
		_fx(FX_HIT, Vector3(0.1, 1.5, -0.7))
		shake = 0.5
	if tl > 5.4 and _once("s5_c2"):
		_fx(FX_CLASH, Vector3(0.1, 1.6, -0.5))
		shake = 0.4
	if tl < 8.0:
		# 对拼中景（4.7m 侧后位）/ clash medium at 4.7 m off the swing arc
		_cam(Vector3(-3.4, 2.0, 2.4), Vector3(0, 1.4, -0.6))
	elif tl < 11.5:
		# 吕布扶戟喘气（破绽！）/ Lü Bu gasping — the opening
		_cam(Vector3(3.0, 1.7, 2.8), Vector3(1.4, 1.4, -0.6))
		if _once("s5_gasp"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("pain")
			actors["lvbu"].start_talking()
			_fx(FX_PUFF, Vector3(1.4, 2.0, -0.6))
	else:
		# 赵云挑飞金冠（慢速重击）/ Zhao Yun flicks the crown off (slow heavy)
		_cam(Vector3(2.8, 2.0, 3.2), Vector3(1.2, 1.9, -0.6))
		if _once("s5_crown"):
			actors["zy"].play_action("attack_heavy", 0.5)
			_fx(FX_SLASH, Vector3(1.4, 2.3, -0.6))
			_fx(FX_HIT, Vector3(1.4, 2.5, -1.8))
			_fx(FX_PUFF, Vector3(1.4, 2.6, -0.6))
			actors["lvbu"].stop_talking()
			actors["lvbu"].play_action("hit")
			actors["lvbu"].set_expression("surprised")
			shake = 0.6
		if tl > 14.6 and _once("s5_end"):
			actors["lvbu"].play_action("idle")
			actors["lvbu"].set_expression("sad")

## ============================================================
## 第 7 场：全线崩溃 / Scene 6: total collapse (comedy chaos)
## ============================================================

func _build_s6() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	_spawn(A_ZF, "zf", Vector3(-2.6, 0, 0.2), 80.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("angry")
	_spawn(A_DZ, "dz", Vector3(3.0, 0, 0.4), -100.0)
	actors["dz"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(5.2, 0, 1.8), -125.0)
	actors["mc"].play_action("idle")
	actors["mc"].set_expression("determined")
	_spawn(A_HZ, "hz", Vector3(5.0, 0, -1.8), -60.0)
	actors["hz"].play_action("idle")
	_cut(Vector3(0, 1.9, 5.6), Vector3(0, 1.3, 0.2))

func _upd_s6() -> void:
	## 张飞抡空闪腰→董卓扶膝喘→马超推屁股蹲→黄忠放箭（特效喜剧连发）
	## Zhang Fei misses & throws back → Dong Zhuo pants → Ma Chao shove → Huang Zhong arrow
	var tl := t - scene_start
	if tl < 4.8:
		# 张飞抡空闪腰（侧前 4.8m 机位，慢速抡空）/ side-front 4.8 m, slow swing
		_cam(Vector3(-0.8, 1.8, 4.8), Vector3(-2.6, 1.2, 0.2))
		if _once("s6_swing"):
			actors["zf"].play_action("attack_heavy", 0.5)
			actors["zf"].set_expression("determined")
		if tl > 3.6 and _once("s6_waist"):
			actors["zf"].play_action("hit")
			actors["zf"].set_expression("pain")
			actors["zf"].start_talking()
			_fx(FX_HIT, Vector3(-2.6, 1.2, 0.3))
			_fx(FX_DUST, Vector3(-2.6, 0.3, -6.0))
			shake = 0.5
	elif tl < 10.8:
		# 董卓扶膝喘 + 马超轻推 / Dong Zhuo panting + Ma Chao's shove
		_cam(Vector3(1.6, 1.6, 4.6), Vector3(3.4, 1.2, 0.6))
		if _once("s6_dz"):
			actors["dz"].play_action("walk")
			actors["dz"].set_expression("pain")
			actors["dz"].start_talking()
		# 董卓小步挪 / tiny shuffling steps
		if tl > 5.2:
			actors["dz"].position.z = lerpf(0.4, 1.1, clampf((tl - 5.2) / 3.5, 0.0, 1.0))
		if tl > 9.6 and _once("s6_shove"):
			actors["mc"].play_action("attack", 0.6)
			actors["dz"].play_action("hit")
			actors["dz"].position.z = 1.8
			_fx(FX_PUFF, Vector3(3.0, 0.8, 1.8))
			_fx(FX_HIT, Vector3(3.0, 1.1, 1.8))
			shake = 0.45
	else:
		# 黄忠弯弓放箭（箭从头顶飞过）/ Huang Zhong's arrow whistles overhead
		_cam(Vector3(2.4, 1.7, 4.8), Vector3(5.0, 1.5, -1.8))
		if _once("s6_arrow"):
			actors["hz"].play_action("attack", 0.7)
			var arrow: Variant = FX_ARROW.new()
			world.add_child(arrow)
			arrow.shoot(Vector3(5.0, 1.6, -1.8), Vector3(-2.0, 1.2, -8.0), 26.0)
			actors["dz"].stop_talking()
			actors["dz"].play_action("idle")
			actors["dz"].set_expression("surprised")

## ============================================================
## 第 8 场：举白旗 / Scene 7: the white flag
## ============================================================

func _build_s7() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = true
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 肾虚队瘫倒一排（die 姿势=滑坐/瘫倒，喜剧化）/ the squad floored (die pose, comedic)
	_spawn(A_LVBU, "lvbu", Vector3(-2.7, 0, -0.6), 180.0)
	_spawn(A_ZF, "zf", Vector3(-0.9, 0, -0.4), 170.0)
	_spawn(A_CC, "cc", Vector3(0.9, 0, -0.5), 190.0)
	_spawn(A_DZ, "dz", Vector3(2.7, 0, -0.3), 175.0)
	# 袁绍举白旗（白旗挂右手，cheer 挥舞）/ Yuan Shao waving the white flag
	_spawn(A_YS, "ys", Vector3(0, 0, 1.4), 0.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("pain")
	_make_white_flag(world, actors["ys"].weapon_anchor)
	_cut(Vector3(0, 1.9, 6.4), Vector3(0, 1.2, -0.4))

func _upd_s7() -> void:
	## 依次瘫倒→白旗中景→全景投降 / staggered collapse → flag medium → surrender wide
	var tl := t - scene_start
	# 依次瘫倒 + 烟尘 / staggered collapse puffs
	if tl > 0.6 and _once("s7_d1"):
		actors["lvbu"].play_action("die")
		_fx(FX_PUFF, Vector3(-2.7, 0.9, -0.6))
	if tl > 1.4 and _once("s7_d2"):
		actors["zf"].play_action("die")
		_fx(FX_PUFF, Vector3(-0.9, 0.9, -0.4))
	if tl > 2.2 and _once("s7_d3"):
		actors["cc"].play_action("die")
		_fx(FX_PUFF, Vector3(0.9, 0.9, -0.5))
	if tl > 3.0 and _once("s7_d4"):
		actors["dz"].play_action("die")
		_fx(FX_PUFF, Vector3(2.7, 0.9, -0.3))
		_fx(FX_DUST, Vector3(0, 0.3, -2.5))
		shake = 0.4
	if tl < 5.0:
		# 瘤倒全景 / collapse wide
		_cam(Vector3(0, 1.9, 6.6), Vector3(0, 1.1, -0.4))
	elif tl < 8.8:
		# 袁绍举白旗中景 / Yuan Shao flag-waving medium
		_cam(Vector3(1.9, 1.6, 3.8), Vector3(0, 1.35, 1.4))
		if _once("s7_ys"):
			actors["ys"].play_action("cheer")
			actors["ys"].start_talking()
	else:
		# 全景投降 / surrender wide
		_cam(Vector3(0, 2.1, 7.4), Vector3(0, 1.1, -0.2))
		if _once("s7_stop"):
			actors["ys"].stop_talking()
			actors["ys"].set_expression("sad")

## ============================================================
## 第 9 场：华佗开方 / Scene 8: the prescription
## ============================================================

func _build_s8() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	# 华佗展开大药方（卷轴偏侧不挡脸）/ big scroll held off to the side
	_spawn(A_HT, "ht", Vector3(0, 0, -0.8), 0.0, false)
	actors["ht"].play_action("idle")
	actors["ht"].set_expression("happy")
	_make_scroll(world, Vector3(0.6, 1.15, -0.45), 0.0, 1.8, 0.8)
	# 肾虚队围观（垂头恢复中）/ the squad watching (recovering)
	_spawn(A_LVBU, "lvbu", Vector3(-3.4, 0, 2.6), 25.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("sad")
	_spawn(A_ZF, "zf", Vector3(-1.8, 0, 3.2), 15.0)
	actors["zf"].play_action("idle")
	_spawn(A_CC, "cc", Vector3(1.8, 0, 3.2), -15.0)
	actors["cc"].play_action("idle")
	_spawn(A_YS, "ys", Vector3(3.4, 0, 2.6), -25.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("sad")
	_cut(Vector3(0.5, 1.5, 2.0), Vector3(0, 1.3, -0.6))

func _upd_s8() -> void:
	## 药方特写→华佗叮嘱→众将点头 / scroll CU → advice → nodding squad
	var tl := t - scene_start
	if tl < 5.5:
		# 药方特写（星芒放远到 3.3m 外，取景含脸）/ scroll+face framing
		_cam(Vector3(0.8, 1.7, 1.6), Vector3(0.15, 1.45, -0.7))
		if _once("s8_gold"):
			_fx(FX_HIT, Vector3(0.6, 2.0, -1.6))
			actors["ht"].start_talking()
		if tl > 4.5:
			actors["ht"].stop_talking()
	elif tl < 10.0:
		# 华佗叮嘱中景 / Hua Tuo advising medium
		_cam(Vector3(1.7, 1.6, 2.4), Vector3(0, 1.3, -0.8))
		if _once("s8_ht"):
			actors["ht"].play_action("point")
			actors["ht"].start_talking()
			actors["ht"].set_expression("think")
		if tl > 9.0:
			actors["ht"].stop_talking()
			actors["ht"].set_expression("happy")
			actors["ht"].play_action("idle")
	else:
		# 众将点头全景 / the squad nodding wide
		_cam(Vector3(0, 1.9, 6.4), Vector3(0, 1.2, 1.2))
		if _once("s8_nod"):
			actors["lvbu"].play_action("bow")
			actors["zf"].play_action("bow")
			actors["cc"].play_action("bow")
			actors["ys"].play_action("bow")
			_fx(FX_HIT, Vector3(0, 1.4, -0.4))

## ============================================================
## 第 10 场：补肾要趁早 / Scene 9: finale lineup
## ============================================================

func _build_s9() -> void:
	var sky: Variant = A_SKY.new()
	sky.dusk = false
	sky.mist_on = false
	world.add_child(sky)
	var grass: Variant = A_GRASS.new()
	world.add_child(grass)
	var mtn: Variant = A_MTN.new()
	mtn.position = Vector3(0, 0, -46)
	world.add_child(mtn)
	# 全员弧形列队（华佗 C 位）/ full cast in an arc, Hua Tuo center front
	_spawn(A_HT, "ht", Vector3(0, 0, 1.8), 0.0, false)
	actors["ht"].play_action("idle")
	actors["ht"].set_expression("happy")
	_spawn(A_LVBU, "lvbu", Vector3(-4.2, 0, 0.2), 20.0)
	actors["lvbu"].play_action("idle")
	actors["lvbu"].set_expression("happy")
	_spawn(A_ZF, "zf", Vector3(-3.1, 0, 0.8), 14.0)
	actors["zf"].play_action("idle")
	actors["zf"].set_expression("happy")
	_spawn(A_CC, "cc", Vector3(-2.0, 0, 1.3), 8.0)
	actors["cc"].play_action("idle")
	actors["cc"].set_expression("happy")
	_spawn(A_DZ, "dz", Vector3(-1.0, 0, 1.6), 3.0)
	actors["dz"].play_action("idle")
	actors["dz"].set_expression("happy")
	_spawn(A_YS, "ys", Vector3(1.0, 0, 1.6), -3.0)
	actors["ys"].play_action("idle")
	actors["ys"].set_expression("happy")
	_spawn(A_ZY, "zy", Vector3(2.0, 0, 1.3), -8.0)
	actors["zy"].play_action("idle")
	_spawn(A_GY, "gy", Vector3(3.1, 0, 0.8), -14.0)
	actors["gy"].play_action("idle")
	_spawn(A_MC, "mc", Vector3(4.2, 0, 0.2), -20.0)
	actors["mc"].play_action("idle")
	_spawn(A_HZ, "hz", Vector3(5.0, 0, -0.5), -26.0)
	actors["hz"].play_action("idle")
	_cut(Vector3(0, 2.2, 8.6), Vector3(0, 1.4, 1.2))

func _upd_s9() -> void:
	## 缓推全员喝彩→金光气场收尾 / slow push over the cheering lineup
	var tl := t - scene_start
	var k: float = clampf(tl / 11.0, 0.0, 1.0)
	_cam(Vector3(0, 2.2, lerpf(8.8, 7.0, k)), Vector3(0, 1.4, 1.2))
	if _once("s9_cheer"):
		actors["ht"].play_action("cheer")
		actors["ht"].start_talking()
		for key in ["lvbu", "zf", "cc", "dz", "ys", "zy", "gy", "mc", "hz"]:
			actors[key].play_action("cheer")
		_fx(FX_GOLD, Vector3(-3.5, 1.0, 1.0))
		_fx(FX_GOLD, Vector3(3.5, 1.0, 1.0))
		shake = 0.2
	if tl > 6.0 and _once("s9_stop"):
		actors["ht"].stop_talking()
		actors["ht"].set_expression("happy")
	if tl > 9.0 and _once("s9_fx"):
		_fx(FX_SLASH, Vector3(0, 2.2, 1.6))
		_fx(FX_HIT, Vector3(0, 2.0, 1.7))
