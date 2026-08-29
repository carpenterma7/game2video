extends Node3D
## @id char_base
## @name 角色基类（表情/口型/动作引擎）/ Character Base (expression/mouth/action engine)
## @category character
## @tags base,framework,角色,基类,表情,动作
## @desc 所有角色的基类：完整骨骼枢轴（髋/膝/肩/肘/头/眉/眼/嘴）、表情系统（10种）、说话口型、动作状态机（走/跑/攻击/受击/闪避/阵亡/骑乘/大笑等14种）。子类通过 _define() 配置体型与容貌、_extra_costume() 添加专属部件。
## @usage 不要直接使用；由具体角色继承。子类示例：extends "res://assets/char_base.gd"

## ==================== 子类配置 / subclass config ====================
## 中文：子类在 _define() 中返回覆盖项；未提供的使用默认值。
## English: subclasses return overrides from _define(); defaults used otherwise.

var weapon_anchor: Node3D   ## 右手武器挂点 / right-hand weapon anchor
var weapon_anchor_l: Node3D ## 左手武器挂点（双持用）/ left-hand weapon anchor (dual wield)
var rig := {}               ## 骨骼枢轴表 / joint pivot table

var C := {}                 ## 合并后的配置 / merged config
var _DEF := {
	"height": 1.85, "bulk": 1.0, "head_scale": 1.0, "shoulder_w": 1.0,
	"skin": Color(0.89, 0.71, 0.57), "robe": Color(0.22, 0.22, 0.32),
	"robe2": Color(0.16, 0.16, 0.24), "armor": Color(0.36, 0.34, 0.31),
	"metal": 0.65, "hair": Color(0.09, 0.07, 0.06),
	"beard": "none", "brow": "thick", "eye": "normal",
	"headwear": "none", "cape": false, "armor_on": true,
	"belt_metal": Color(0.78, 0.60, 0.22),
}

## ---------- 表情状态 / expression state ----------
var face := {"brow_ang": 0.0, "brow_raise": 0.0, "eye_open": 1.0, "pupil_x": 0.0,
	"mouth_w": 1.0, "mouth_open": 0.06, "smile": 0.0, "blush": 0.0, "sweat": 0.0}
var face_t := {}            ## 表情目标（插值去向）/ expression targets
var talking := false        ## 说话口型开关 / talking mouth flag
var _talk_seed := 0.0
var _blink_timer := 2.0
var _blink := 0.0

## ---------- 动作状态 / action state ----------
var action := "idle"        ## 当前动作 / current action
var act_t := 0.0            ## 动作计时 / action clock
var act_speed := 1.0        ## 动作速度倍率 / action speed multiplier
var action_loops := true    ## 循环动作标记 / looping action flag
var idle_animate := true    ## 兼容旧 API：待机微动 / legacy idle flag
var _lock_expr := ""        ## 动作锁定的表情 / action-locked expression

## ==================== 生命周期 / lifecycle ====================

func _ready() -> void:
	C = _DEF.duplicate()
	var ov := _define()
	for k in ov:
		C[k] = ov[k]
	_build_rig()
	_extra_costume(rig)
	_pose_weapon()
	_apply_expression(["neutral"])
	face_t = face.duplicate()

func _pose_weapon() -> void:
	## 中文：立械姿势——武器竖起、刃尖朝上略后倾（-25°）。
	##      之前用 -150° 实际把刃尖转到下方（+Y 为刃尖方向，
	##      旋转 -150° 后 +Y 指向下后方）——用户反馈"兵器头朝下"。
	##      -25° 让刃尖明显朝上，任何机位都能看到兵器全貌。
	## English: weapon-at-rest pose — blade UP with a slight back tilt
	##          (-25°). The old -150° actually flipped the tip DOWNWARD
	##          (+Y is the tip; rotating -150° sends it down-back),
	##          which users reported as "weapons point down". -25° keeps
	##          the tip clearly up and the whole weapon readable.
	for anchor in [weapon_anchor, weapon_anchor_l]:
		if anchor == null:
			continue
		for wp in anchor.get_children():
			wp.rotation_degrees.x = -25.0   # 刃尖朝上略后倾 / tip up, tilted back
			wp.position = Vector3(0, 0.02, 0.05)

func _process(d: float) -> void:
	act_t += d * act_speed
	_update_face(d)
	_pose(d)

## ==================== 子类接口 / subclass hooks ====================

func _define() -> Dictionary:
	## 子类覆盖：返回配置覆盖项 / Override: config overrides
	return {}

func _extra_costume(r: Dictionary) -> void:
	## 子类覆盖：添加专属部件（羽毛/披风/挂件等）/ Override: signature costume parts
	pass

## ==================== 公共 API / public API ====================

func set_expression(e: String) -> void:
	## 设置表情 / set expression: neutral/happy/angry/surprised/pain/think/laugh/sad/determined/contempt
	if _lock_expr != "":
		return
	_apply_expression([e])

func start_talking() -> void:
	talking = true
	_talk_seed = randf() * 10.0

func stop_talking() -> void:
	talking = false

func play_action(a: String, speed := 1.0) -> void:
	## 播放动作 / play action:
	## idle/walk/run/attack/attack_heavy/hit/dodge/die/ride/laugh/point/salute/bow/cheer
	action = a
	act_t = 0.0
	act_speed = speed
	_lock_expr = ""
	match a:
		"attack", "attack_heavy", "dodge", "hit":
			action_loops = false
		"die":
			action_loops = false
			_lock_expr = "pain"
			_apply_expression(["pain"])
		"laugh":
			_lock_expr = "laugh"
			_apply_expression(["laugh"])
		"ride":
			_lock_expr = ""
		_:
			action_loops = true
			_apply_expression(["neutral"])

func set_ride(on: bool) -> void:
	## 骑乘姿态 / riding posture
	if on:
		play_action("ride")
	elif action == "ride":
		play_action("idle")

## 兼容旧 API：ride_pose 赋值即生效 / legacy compat: assign ride_pose
var ride_pose := false:
	set(v):
		ride_pose = v
		set_ride(v)

func look_at_dir(deg: float) -> void:
	## 头部转向 / head turn
	if rig.has("neck"):
		rig["neck"].rotation_degrees.y = clamp(deg, -70.0, 70.0)

## ==================== 表情引擎 / expression engine ====================

func _apply_expression(e) -> void:
	if typeof(e) != TYPE_ARRAY:
		e = [e]
	var t := {
		"brow_ang": 0.0, "brow_raise": 0.0, "eye_open": 1.0, "pupil_x": 0.0,
		"mouth_w": 1.0, "mouth_open": 0.06, "smile": 0.0, "blush": 0.0, "sweat": 0.0,
	}
	for name in e:
		match name:
			"neutral":
				pass
			"happy":
				t["smile"] = 1.0; t["mouth_open"] = 0.18; t["brow_raise"] = 0.3
			"angry":
				t["brow_ang"] = 1.0; t["eye_open"] = 0.72; t["smile"] = -0.9
				t["mouth_w"] = 0.82; t["blush"] = 0.45
			"surprised":
				t["brow_raise"] = 1.0; t["eye_open"] = 1.35; t["mouth_open"] = 0.75
				t["mouth_w"] = 0.7
			"pain":
				t["brow_ang"] = 0.7; t["brow_raise"] = 0.45; t["eye_open"] = 0.35
				t["mouth_open"] = 0.8; t["mouth_w"] = 0.75; t["sweat"] = 1.0
			"think":
				t["brow_raise"] = 0.55; t["eye_open"] = 0.62; t["mouth_w"] = 0.7
				t["mouth_open"] = 0.03; t["pupil_x"] = 0.55
			"laugh":
				t["smile"] = 1.3; t["eye_open"] = 0.28; t["mouth_open"] = 0.9
				t["brow_raise"] = 0.5
			"sad":
				t["brow_ang"] = -0.55; t["brow_raise"] = 0.65; t["eye_open"] = 0.5
				t["smile"] = -0.55; t["mouth_w"] = 0.72
			"determined":
				t["brow_ang"] = 0.5; t["eye_open"] = 0.9; t["smile"] = -0.25
				t["mouth_w"] = 0.85; t["blush"] = 0.2
			"contempt":
				t["smile"] = 0.45; t["eye_open"] = 0.5; t["brow_raise"] = 0.4
				t["mouth_w"] = 1.15; t["pupil_x"] = 0.4
	face_t = t

func _update_face(d: float) -> void:
	# 中文：表情参数向目标插值 / ease face params toward targets
	var k: float = min(1.0, d * 10.0)
	for key in face_t:
		face[key] = lerp(face.get(key, 0.0), face_t[key], k)
	# 眨眼（自主）/ autonomous blink
	_blink_timer -= d
	if _blink_timer <= 0.0 and face["eye_open"] > 0.45:
		_blink = 0.14
		_blink_timer = 1.6 + randf() * 2.4
	if _blink > 0.0:
		_blink -= d
	var eo: float = face["eye_open"]
	if _blink > 0.0:
		eo *= 0.08
	# 说话口型：谐波叠加模拟音节开合 / talking visemes via harmonic oscillation
	var mo: float = face["mouth_open"]
	var mw: float = face["mouth_w"]
	if talking:
		var ph := Time.get_ticks_msec() * 0.012 + _talk_seed
		mo = 0.12 + abs(sin(ph)) * 0.5 + abs(sin(ph * 2.3)) * 0.22
		mw = 1.0 + sin(ph * 1.7) * 0.12
	# 应用到面部节点 / apply to face nodes
	if rig.has("eye_l"):
		var open: float = max(0.06, eo)
		rig["eye_l"].scale = Vector3(1.0, open, 1.0)
		rig["eye_r"].scale = Vector3(1.0, open, 1.0)
		var px: float = face["pupil_x"] * 0.018
		if rig.has("pupil_l"):
			rig["pupil_l"].position.x = rig["pupil_l_base"].x + px
			rig["pupil_r"].position.x = rig["pupil_r_base"].x + px
	if rig.has("brow_l"):
		# 中文：表情幅度随五官卡通放大同步增强 / stronger amplitude for the enlarged features
		var ba: float = face["brow_ang"]
		var br: float = face["brow_raise"]
		rig["brow_l"].rotation_degrees.z = -ba * 26.0
		rig["brow_r"].rotation_degrees.z = ba * 26.0
		var by: float = br * 0.032
		rig["brow_l"].position.y = rig["brow_l_base"].y + by
		rig["brow_r"].position.y = rig["brow_r_base"].y + by
	if rig.has("mouth"):
		rig["mouth"].scale = Vector3(mw, max(0.08, mo), 1.0)
		rig["mouth"].position.y = rig["mouth_base"].y - mo * 0.016
		var sm: float = face["smile"]
		# 中文：嘴角动态放大 1.5 倍 / mouth-corner dynamics boosted 1.5x
		rig["mouth_corner_l"].rotation_degrees.z = -sm * 34.0
		rig["mouth_corner_r"].rotation_degrees.z = sm * 34.0
	if rig.has("blush_l"):
		var bl: float = face["blush"]
		rig["blush_l"].visible = bl > 0.08
		rig["blush_r"].visible = bl > 0.08
		var bs: float = 0.5 + bl * 0.5
		rig["blush_l"].scale = Vector3(bs, bs * 0.6, 1.0)
		rig["blush_r"].scale = Vector3(bs, bs * 0.6, 1.0)
	if rig.has("sweat"):
		rig["sweat"].visible = face["sweat"] > 0.2
		if rig["sweat"].visible:
			var drop: float = (Time.get_ticks_msec() * 0.001) - floor(Time.get_ticks_msec() * 0.001)
			rig["sweat"].position.y = rig["sweat_base"].y - drop * 0.04

## ==================== 动作引擎 / action engine ====================

func _pose(_d: float) -> void:
	match action:
		"idle":
			_pose_idle()
		"walk":
			_pose_gait(0.55)
		"run":
			_pose_gait(1.0)
		"attack":
			_pose_attack(1.0)
		"attack_heavy":
			_pose_attack(1.8)
		"hit":
			_pose_hit()
		"dodge":
			_pose_dodge()
		"die":
			_pose_die()
		"ride":
			_pose_ride()
		"laugh":
			_pose_laugh()
		"point":
			_pose_point()
		"salute":
			_pose_bow(18.0)
		"bow":
			_pose_bow(55.0)
		"cheer":
			_pose_cheer()
		_:
			_pose_idle()

func _jp(n: String, rot := Vector3.ZERO) -> void:
	## 关节复位 / reset joint to base rotation
	if rig.has(n):
		rig[n].rotation_degrees = rot

func _pose_idle() -> void:
	# 中文：呼吸起伏 + 重心微移 / breathing + weight sway
	var t := Time.get_ticks_msec() * 0.001
	var br := sin(t * 1.9) * 2.2
	_jp("hips"); _jp("spine", Vector3(br * 0.35, sin(t * 0.7) * 1.5, 0))
	_jp("chest", Vector3(br * 0.6, 0, 0))
	_jp("neck", Vector3(-br * 0.3, sin(t * 0.5) * 3.0, 0))
	_jp("leg_l", Vector3(0, 0, -1.5)); _jp("leg_r", Vector3(0, 0, 1.5))
	_jp("knee_l"); _jp("knee_r")
	_jp("arm_l", Vector3(0, 0, 7 + sin(t * 1.9) * 2.0))
	_jp("arm_r", Vector3(0, 0, -7 - sin(t * 1.9 + 1.0) * 2.0))
	_jp("elbow_l", Vector3(0, 0, -8)); _jp("elbow_r", Vector3(0, 0, 8))
	if rig.has("root"):
		rig["root"].position.y = rig["root_base"].y + sin(t * 1.9) * 0.008

func _pose_gait(power: float) -> void:
	# 中文：走路/跑步——腿部摆动+屈膝+摆臂+身体起伏 / walk & run cycle
	var ph := act_t * (3.4 + power * 3.6)
	var leg := sin(ph) * (26.0 + power * 24.0)
	var knee: float = max(0.0, -cos(ph)) * (30.0 + power * 40.0)
	var arm := -sin(ph) * (18.0 + power * 26.0)
	var lean := 2.0 + power * 11.0
	_jp("hips"); _jp("spine", Vector3(lean, sin(ph) * 2.5, 0))
	_jp("chest", Vector3(lean * 0.5, -sin(ph) * 3.0, 0))
	_jp("neck", Vector3(-lean * 0.4, 0, 0))
	_jp("leg_l", Vector3(leg, 0, -1.0)); _jp("leg_r", Vector3(-leg, 0, 1.0))
	_jp("knee_l", Vector3(knee if sin(ph) < 0.0 else knee * 0.3, 0, 0))
	_jp("knee_r", Vector3(knee if sin(ph) > 0.0 else knee * 0.3, 0, 0))
	_jp("arm_l", Vector3(arm * 0.9, 0, 8.0)); _jp("arm_r", Vector3(-arm * 0.9, 0, -8.0))
	_jp("elbow_l", Vector3(0, 0, -14.0 - power * 20.0))
	_jp("elbow_r", Vector3(0, 0, 14.0 + power * 20.0))
	if rig.has("root"):
		rig["root"].position.y = rig["root_base"].y + abs(cos(ph)) * (0.02 + power * 0.05)

func _pose_attack(power: float) -> void:
	# 中文：攻击三段式——蓄力→猛击→收势 / 3-phase attack: windup → strike → recover
	var dur := 0.92 / (0.7 + power * 0.3)
	var t := act_t
	if not action_loops and t > dur:
		play_action("idle")
		return
	var wu: float = clamp(t / (dur * 0.38), 0.0, 1.0)
	var st: float = clamp((t - dur * 0.38) / (dur * 0.14), 0.0, 1.0)
	var rc: float = clamp((t - dur * 0.52) / (dur * 0.48), 0.0, 1.0)
	var wind: float = -wu * (40.0 + power * 30.0)
	var swing: float = -st * (150.0 + power * 60.0)
	var rec: float = -rc * (60.0 + power * 20.0)
	var arm_x := 0.0
	if st <= 0.0:
		arm_x = wind
	elif rc <= 0.0:
		arm_x = wind * (1.0 - st) + swing * st
	else:
		arm_x = (wind + swing) * (1.0 - rc) + rec * rc
	var torso_y := -arm_x * 0.22
	_jp("hips"); _jp("spine", Vector3(4.0, torso_y * 0.6, 0))
	_jp("chest", Vector3(-3.0, torso_y, 0))
	_jp("neck", Vector3(3.0, -torso_y * 0.3, 0))
	_jp("leg_l", Vector3(-8.0, 0, -2.0)); _jp("leg_r", Vector3(10.0, 0, 2.0))
	_jp("knee_l", Vector3(6.0, 0, 0)); _jp("knee_r", Vector3(14.0, 0, 0))
	_jp("arm_l", Vector3(-arm_x * 0.35, 0, 16.0))
	_jp("arm_r", Vector3(arm_x, 0, -10.0))
	_jp("elbow_l", Vector3(0, 0, -30.0)); _jp("elbow_r", Vector3(0, 0, 30.0))
	if rig.has("root"):
		rig["root"].position.y = rig["root_base"].y
		var lunge := 0.16 if (st > 0.0 and rc <= 0.0) else 0.0
		rig["root"].position.z = rig["root_base"].z + lunge

func _pose_hit() -> void:
	# 中文：受击后仰+踉跄 / hit recoil
	var dur := 0.55
	if act_t > dur:
		play_action("idle")
		return
	var k := act_t / dur
	var back := sin(k * PI) * 16.0
	_jp("hips", Vector3(-4.0, 0, 0)); _jp("spine", Vector3(-back * 0.6, 0, 2.0))
	_jp("chest", Vector3(-back, 0, -2.0)); _jp("neck", Vector3(-back * 0.7, 0, 0))
	_jp("leg_l", Vector3(-10.0, 0, -3.0)); _jp("leg_r", Vector3(14.0, 0, 3.0))
	_jp("knee_l", Vector3(18.0, 0, 0)); _jp("knee_r", Vector3(6.0, 0, 0))
	_jp("arm_l", Vector3(-back, 0, 26.0)); _jp("arm_r", Vector3(-back, 0, -26.0))
	_jp("elbow_l", Vector3(0, 0, -40.0)); _jp("elbow_r", Vector3(0, 0, 40.0))

func _pose_dodge() -> void:
	# 中文：侧闪 / sidestep dodge
	var dur := 0.4
	if act_t > dur:
		play_action("idle")
		return
	var k := act_t / dur
	var lean := sin(k * PI) * 22.0
	_jp("hips"); _jp("spine", Vector3(10.0, 0, lean))
	_jp("chest", Vector3(8.0, 0, lean * 0.7)); _jp("neck", Vector3(-6.0, 0, -lean * 0.4))
	_jp("leg_l", Vector3(0, 0, -lean * 0.8)); _jp("leg_r", Vector3(0, 0, -lean * 0.5))
	_jp("knee_l", Vector3(26.0, 0, 0)); _jp("knee_r", Vector3(20.0, 0, 0))
	_jp("arm_l", Vector3(0, 0, 34.0)); _jp("arm_r", Vector3(0, 0, -30.0))

func _pose_die() -> void:
	# 中文：阵亡——后仰倒地并保持 / fall backward and stay
	var dur := 0.9
	var k: float = clamp(act_t / dur, 0.0, 1.0)
	var ease_k: float = 1.0 - pow(1.0 - k, 2.0)
	_jp("hips", Vector3(ease_k * -78.0, 0, 0))
	_jp("spine", Vector3(ease_k * 14.0, 0, 0))
	_jp("chest", Vector3(ease_k * 10.0, 0, 0)); _jp("neck", Vector3(ease_k * -8.0, 0, 0))
	_jp("leg_l", Vector3(ease_k * 20.0, 0, -4.0)); _jp("leg_r", Vector3(ease_k * 24.0, 0, 4.0))
	_jp("knee_l", Vector3(ease_k * 30.0, 0, 0)); _jp("knee_r", Vector3(ease_k * 26.0, 0, 0))
	_jp("arm_l", Vector3(0, 0, ease_k * 55.0)); _jp("arm_r", Vector3(0, 0, -ease_k * 55.0))
	_jp("elbow_l", Vector3(0, 0, -20.0)); _jp("elbow_r", Vector3(0, 0, 20.0))
	if rig.has("root"):
		rig["root"].position.y = rig["root_base"].y - ease_k * 0.55

func _pose_ride() -> void:
	# 中文：骑乘——双腿前屈夹马 / riding posture
	_jp("hips", Vector3(-6.0, 0, 0)); _jp("spine", Vector3(4.0, 0, 0))
	_jp("chest", Vector3(2.0, 0, 0)); _jp("neck", Vector3(-3.0, 0, 0))
	_jp("leg_l", Vector3(-72.0, 0, -6.0)); _jp("leg_r", Vector3(-72.0, 0, 6.0))
	_jp("knee_l", Vector3(78.0, 0, 0)); _jp("knee_r", Vector3(78.0, 0, 0))
	_jp("arm_l", Vector3(-38.0, 0, 12.0)); _jp("arm_r", Vector3(-38.0, 0, -12.0))
	_jp("elbow_l", Vector3(0, 0, -22.0)); _jp("elbow_r", Vector3(0, 0, 22.0))

func _pose_laugh() -> void:
	# 中文：仰头大笑，肩部抖动 / laugh with shoulder shake
	var t := act_t
	var sh: float = abs(sin(t * 9.0)) * 5.0
	_jp("hips"); _jp("spine", Vector3(-10.0 - sh, 0, 0))
	_jp("chest", Vector3(-14.0, 0, sin(t * 4.5) * 2.0)); _jp("neck", Vector3(-16.0, 0, 0))
	_jp("leg_l", Vector3(0, 0, -3.0)); _jp("leg_r", Vector3(0, 0, 3.0))
	_jp("knee_l", Vector3(4.0, 0, 0)); _jp("knee_r", Vector3(4.0, 0, 0))
	_jp("arm_l", Vector3(-20.0, 0, 30.0 + sh)); _jp("arm_r", Vector3(-20.0, 0, -30.0 - sh))
	_jp("elbow_l", Vector3(0, 0, -55.0)); _jp("elbow_r", Vector3(0, 0, 55.0))

func _pose_point() -> void:
	# 中文：抬臂指向远方 / pointing forward
	var t := act_t
	var ext: float = min(1.0, t * 4.0)
	_jp("hips"); _jp("spine", Vector3(0, -12.0 * ext, 0))
	_jp("chest", Vector3(0, -8.0 * ext, 0)); _jp("neck", Vector3(0, 8.0 * ext, 0))
	_jp("arm_l", Vector3(0, 0, 10.0)); _jp("arm_r", Vector3(-82.0 * ext, 0, -8.0))
	_jp("elbow_l", Vector3(0, 0, -12.0)); _jp("elbow_r", Vector3(0, 0, 6.0))
	_jp("leg_l", Vector3(0, 0, -2.0)); _jp("leg_r", Vector3(0, 0, 2.0))
	_jp("knee_l"); _jp("knee_r")

func _pose_bow(deg: float) -> void:
	# 中文：抱拳/鞠躬 / salute or bow
	var t := act_t
	var k: float = min(1.0, t * 3.0)
	_jp("hips", Vector3(deg * k * 0.3, 0, 0))
	_jp("spine", Vector3(deg * k * 0.5, 0, 0)); _jp("chest", Vector3(deg * k * 0.4, 0, 0))
	_jp("neck", Vector3(deg * k * 0.2, 0, 0))
	_jp("arm_l", Vector3(-55.0 * k, 0, 38.0 * k))
	_jp("arm_r", Vector3(-55.0 * k, 0, -38.0 * k))
	_jp("elbow_l", Vector3(0, 0, -68.0 * k)); _jp("elbow_r", Vector3(0, 0, 68.0 * k))
	_jp("leg_l", Vector3(0, 0, -2.0)); _jp("leg_r", Vector3(0, 0, 2.0))
	_jp("knee_l"); _jp("knee_r")

func _pose_cheer() -> void:
	# 中文：欢呼跳跃 / cheer with jump
	var t := act_t
	var hop: float = abs(sin(t * 5.0))
	_jp("hips"); _jp("spine", Vector3(-6.0, 0, 0)); _jp("chest", Vector3(-4.0, 0, 0))
	_jp("neck", Vector3(-8.0, 0, 0))
	_jp("arm_l", Vector3(-150.0 + hop * 10.0, 0, 18.0))
	_jp("arm_r", Vector3(-150.0 + hop * 10.0, 0, -18.0))
	_jp("elbow_l", Vector3(0, 0, -14.0)); _jp("elbow_r", Vector3(0, 0, 14.0))
	_jp("leg_l", Vector3(0, 0, -4.0)); _jp("leg_r", Vector3(0, 0, 4.0))
	_jp("knee_l", Vector3(hop * 24.0, 0, 0)); _jp("knee_r", Vector3(hop * 24.0, 0, 0))
	if rig.has("root"):
		rig["root"].position.y = rig["root_base"].y + hop * 0.14

## ==================== 骨骼构建 / rig building ====================

func _build_rig() -> void:
	var H := float(C["height"])
	var B := float(C["bulk"])
	var root := Node3D.new()
	root.name = "Root"
	add_child(root)
	rig["root"] = root
	rig["root_base"] = Vector3.ZERO

	var hips := _pivot(root, Vector3(0, H * 0.52, 0))
	rig["hips"] = hips
	var spine := _pivot(hips, Vector3(0, H * 0.08, 0))
	rig["spine"] = spine
	var chest := _pivot(spine, Vector3(0, H * 0.12, 0))
	rig["chest"] = chest

	# 躯干网格 / torso meshes
	var robe_col: Color = C["robe"]
	var robe2_col: Color = C["robe2"]
	var armor_col: Color = C["armor"]
	var skin_col: Color = C["skin"]
	var mtl := float(C["metal"])
	# 袍摆（裙）/ skirt robe
	var skirt := _cyl(hips, H * 0.085 * B, H * 0.09 * B, H * 0.30, Vector3(0, -H * 0.13, 0), robe_col, Vector3.ZERO, 0.0, 0.8, 14)
	skirt.scale.z = 0.82
	rig["skirt"] = skirt
	# 腰封 / waist band
	_cyl(hips, H * 0.085 * B, H * 0.09 * B, H * 0.045, Vector3(0, 0, 0), robe2_col, Vector3.ZERO, 0.0, 0.8, 14)
	_box(hips, Vector3(0.055 * B, 0.05 * H, 0.014), Vector3(0, 0, H * 0.078), C["belt_metal"], Vector3.ZERO, 0.8, 0.3)
	# 胸腹 / torso
	_cap(spine, H * 0.075 * B, H * 0.15, Vector3(0, H * 0.045, 0), robe_col)
	_cap(chest, H * 0.070 * B, H * 0.14, Vector3(0, H * 0.035, 0), robe_col)
	# 胸甲 / chest armor plate
	if C["armor_on"]:
		_box(chest, Vector3(H * 0.145 * B, H * 0.10, H * 0.055), Vector3(0, H * 0.045, H * 0.028), armor_col, Vector3.ZERO, mtl, 0.45)
		_box(chest, Vector3(H * 0.15 * B, H * 0.016, H * 0.05), Vector3(0, H * 0.10, H * 0.024), armor_col, Vector3.ZERO, mtl, 0.45)

	# 肩甲 / pauldrons
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	if C["armor_on"]:
		_sph(chest, H * 0.038 * B, Vector3(-sh_x, H * 0.075, 0), armor_col, Vector3(1.2, 0.75, 1.0), mtl, 0.4)
		_sph(chest, H * 0.038 * B, Vector3(sh_x, H * 0.075, 0), armor_col, Vector3(1.2, 0.75, 1.0), mtl, 0.4)

	# ===== 腿 / legs =====
	var leg_r := H * 0.032 * B
	for side in [-1.0, 1.0]:
		var leg := _pivot(root, Vector3(side * H * 0.055 * B, H * 0.52, 0))
		var knee := _pivot(leg, Vector3(0, -H * 0.24, 0))
		var ankle := _pivot(knee, Vector3(0, -H * 0.22, 0))
		_cap(leg, leg_r, H * 0.24, Vector3(0, -H * 0.12, 0), robe2_col)
		_cap(knee, leg_r * 0.88, H * 0.22, Vector3(0, -H * 0.11, 0), robe2_col)
		# 靴 / boots
		_cyl(ankle, leg_r * 0.9, leg_r * 0.95, H * 0.05, Vector3(0, -H * 0.015, 0), Color(0.16, 0.12, 0.09), Vector3.ZERO, 0.0, 0.8, 10)
		_box(ankle, Vector3(leg_r * 2.1, H * 0.028, leg_r * 3.4), Vector3(0, -H * 0.036, leg_r * 0.9), Color(0.16, 0.12, 0.09))
		if side < 0.0:
			rig["leg_l"] = leg; rig["knee_l"] = knee
		else:
			rig["leg_r"] = leg; rig["knee_r"] = knee

	# ===== 手臂 / arms =====
	var arm_r := H * 0.026 * B
	for side in [-1.0, 1.0]:
		var arm := _pivot(chest, Vector3(side * sh_x, H * 0.065, 0))
		var elbow := _pivot(arm, Vector3(0, -H * 0.16, 0))
		var hand := _pivot(elbow, Vector3(0, -H * 0.15, 0))
		_cap(arm, arm_r, H * 0.17, Vector3(0, -H * 0.085, 0), robe_col)
		_cap(elbow, arm_r * 0.9, H * 0.16, Vector3(0, -H * 0.08, 0), skin_col)
		_sph(hand, H * 0.024 * B, Vector3(0, -H * 0.012, 0), skin_col)
		if side < 0.0:
			rig["arm_l"] = arm; rig["elbow_l"] = elbow; rig["hand_l"] = hand
		else:
			rig["arm_r"] = arm; rig["elbow_r"] = elbow; rig["hand_r"] = hand

	# 武器挂点 / weapon anchors（挂到手掌 / attach to palms）
	weapon_anchor = Node3D.new()
	weapon_anchor.name = "WeaponAnchor"
	weapon_anchor.position = Vector3(0, -H * 0.024, H * 0.012)
	rig["hand_r"].add_child(weapon_anchor)
	weapon_anchor_l = Node3D.new()
	weapon_anchor_l.name = "WeaponAnchorL"
	weapon_anchor_l.position = Vector3(0, -H * 0.024, H * 0.012)
	rig["hand_l"].add_child(weapon_anchor_l)

	# ===== 头颈与面部 / neck, head & face =====
	var neck := _pivot(chest, Vector3(0, H * 0.11, 0))
	rig["neck"] = neck
	_cyl(neck, H * 0.022, H * 0.026, H * 0.05, Vector3(0, H * 0.02, 0), skin_col, Vector3.ZERO, 0.0, 0.8, 10)
	var head := _pivot(neck, Vector3(0, H * 0.055, 0))
	rig["head"] = head
	_build_head(head, H)
	# ===== 面部补光 / face fill light =====
	# 中文：低强度正面补光——逆光黄昏与夜景中保证五官可辨（影棚人像补光做法）；
	#      照射范围仅 1.6m，只照亮本角色面部，不干扰场景氛围。
	# English: low-energy frontal fill so faces stay legible in backlit dusk and
	#          night scenes (portrait-key practice); 1.6m range lights only this
	#          character's face without washing out the scene mood.
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, H * 0.88, H * 0.38)
	fill.light_color = Color(1.0, 0.92, 0.82)
	fill.light_energy = 0.55
	fill.omni_range = 1.6
	fill.shadow_enabled = false
	add_child(fill)

	# ===== 披风 / cape =====
	if C["cape"]:
		var cape := _box(chest, Vector3(H * 0.16 * B, H * 0.34, H * 0.008),
			Vector3(0, -H * 0.10, -H * 0.055), robe2_col, Vector3(6, 0, 0), 0.0, 0.95)
		cape.scale.x = 1.25
		rig["cape"] = cape

func _build_head(head: Node3D, H: float) -> void:
	## 中文：头部构建——五官按卡通比例放大（约 2 倍），确保中景/近景镜头中
	##      眉眼口鼻清晰可辨、表情变化肉眼可见；头发加厚避免"秃顶"观感。
	## English: head build — facial features enlarged to cartoon scale (~2x) so
	##          brows/eyes/mouth/nose stay legible and expressions read on
	##          camera; hair thickened to avoid the "bald" look.
	var hs := float(C["head_scale"])
	var skin: Color = C["skin"]
	var hair: Color = C["hair"]
	var hr := H * 0.062 * hs    # 头半径 / head radius
	# 颅骨（椭球）/ cranium
	_sph(head, hr, Vector3(0, hr * 0.95, 0), skin, Vector3(0.92, 1.05, 0.98))
	# 下颌 / jaw
	_sph(head, hr * 0.72, Vector3(0, hr * 0.55, hr * 0.22), skin, Vector3(0.85, 0.8, 0.9))
	# 耳朵 / ears（放大 / enlarged）
	_sph(head, hr * 0.19, Vector3(-hr * 0.92, hr * 0.9, 0), skin, Vector3(0.5, 1.0, 0.7))
	_sph(head, hr * 0.19, Vector3(hr * 0.92, hr * 0.9, 0), skin, Vector3(0.5, 1.0, 0.7))
	# 鼻子 / nose（放大 1.4 倍 / enlarged 1.4x）
	_cap(head, hr * 0.13, hr * 0.27, Vector3(0, hr * 0.86, hr * 0.92), skin, Vector3(75, 0, 0))
	# ===== 眼睛 / eyes（卡通放大 / cartoon-enlarged）=====
	var ey := hr * 0.90
	var ex := hr * 0.38
	var ez := hr * 0.80
	for side in [-1.0, 1.0]:
		var eye := _pivot(head, Vector3(side * ex, ey, ez))
		var white_col := Color(0.96, 0.93, 0.88)
		var eye_scl := Vector3(1.0, 1.0, 0.5)
		match C["eye"]:
			"phoenix":
				eye_scl = Vector3(1.35, 0.72, 0.45)  # 丹凤眼 / narrow phoenix
			"round":
				eye_scl = Vector3(1.0, 1.3, 0.5)     # 环眼 / big round
			"narrow":
				eye_scl = Vector3(1.15, 0.62, 0.45)  # 细目 / slit
		_sph(eye, hr * 0.185, Vector3.ZERO, white_col, eye_scl)
		var pupil := _sph(eye, hr * 0.085, Vector3(0, 0, hr * 0.12), Color(0.05, 0.03, 0.02), Vector3(1.0, 1.25, 0.6))
		if side < 0.0:
			rig["eye_l"] = eye; rig["pupil_l"] = pupil
			rig["pupil_l_base"] = pupil.position
		else:
			rig["eye_r"] = eye; rig["pupil_r"] = pupil
			rig["pupil_r_base"] = pupil.position
	# ===== 眉毛 / brows（加粗一倍 / doubled thickness）=====
	var by := hr * 1.18
	var bw := hr * 0.32
	var bh := hr * 0.105
	for side in [-1.0, 1.0]:
		var brow: MeshInstance3D
		match C["brow"]:
			"thick":
				brow = _box(head, Vector3(bw, bh * 1.8, bh), Vector3(side * ex, by, ez + hr * 0.04), hair)
			"thin":
				brow = _box(head, Vector3(bw, bh * 0.9, bh * 0.8), Vector3(side * ex, by, ez + hr * 0.04), hair)
			"angled":
				brow = _box(head, Vector3(bw, bh * 1.3, bh), Vector3(side * ex, by, ez + hr * 0.04), hair, Vector3(0, 0, side * -14))
			"round":
				brow = _cap(head, bh * 0.8, bw, Vector3(side * ex, by, ez + hr * 0.02), hair, Vector3(0, 0, 90))
			_:
				brow = _box(head, Vector3(bw, bh * 1.4, bh), Vector3(side * ex, by, ez + hr * 0.04), hair)
		if side < 0.0:
			rig["brow_l"] = brow; rig["brow_l_base"] = brow.position
		else:
			rig["brow_r"] = brow; rig["brow_r_base"] = brow.position
	# ===== 嘴巴 / mouth（放大 / enlarged）=====
	var mouth := _pivot(head, Vector3(0, hr * 0.40, hr * 0.86))
	rig["mouth"] = mouth
	rig["mouth_base"] = mouth.position
	_box(mouth, Vector3(hr * 0.34, hr * 0.17, hr * 0.05), Vector3.ZERO, Color(0.45, 0.16, 0.13))
	var cl := _box(head, Vector3(hr * 0.10, hr * 0.055, hr * 0.04), Vector3(-hr * 0.19, hr * 0.40, hr * 0.84), Color(0.50, 0.20, 0.16))
	var cr := _box(head, Vector3(hr * 0.10, hr * 0.055, hr * 0.04), Vector3(hr * 0.19, hr * 0.40, hr * 0.84), Color(0.50, 0.20, 0.16))
	rig["mouth_corner_l"] = cl
	rig["mouth_corner_r"] = cr
	# ===== 腮红与汗滴 / blush & sweat =====
	var blush_col := Color(0.85, 0.30, 0.24)
	var bl_l := _sph(head, hr * 0.16, Vector3(-hr * 0.55, hr * 0.52, hr * 0.62), blush_col, Vector3(1.0, 0.55, 0.3))
	var bl_r := _sph(head, hr * 0.16, Vector3(hr * 0.55, hr * 0.52, hr * 0.62), blush_col, Vector3(1.0, 0.55, 0.3))
	bl_l.visible = false; bl_r.visible = false
	bl_l.transparency = 0.35; bl_r.transparency = 0.35
	rig["blush_l"] = bl_l; rig["blush_r"] = bl_r
	var sweat := _sph(head, hr * 0.11, Vector3(hr * 0.75, hr * 1.25, hr * 0.55), Color(0.55, 0.80, 0.95), Vector3(0.7, 1.3, 0.7))
	sweat.visible = false
	rig["sweat"] = sweat
	rig["sweat_base"] = sweat.position
	# ===== 头发 / hair（加厚防秃 / thickened）=====
	_sph(head, hr * 1.06, Vector3(0, hr * 1.05, -hr * 0.08), hair, Vector3(0.98, 0.88, 1.0))
	_sph(head, hr * 0.92, Vector3(0, hr * 0.85, -hr * 0.55), hair, Vector3(0.82, 1.12, 0.62))
	# 鬓角两撮 / temple tufts（遮盖两鬓 / cover the temples）
	_sph(head, hr * 0.30, Vector3(-hr * 0.78, hr * 0.78, -hr * 0.05), hair, Vector3(0.55, 1.15, 0.7))
	_sph(head, hr * 0.30, Vector3(hr * 0.78, hr * 0.78, -hr * 0.05), hair, Vector3(0.55, 1.15, 0.7))
	# 前额发际线 / fringe line（压低头缝 / lowered hairline）
	_sph(head, hr * 0.55, Vector3(0, hr * 1.22, hr * 0.42), hair, Vector3(1.5, 0.5, 0.55))
	_build_beard(head, hr, hair)
	_build_headwear(head, hr)

func _build_beard(head: Node3D, hr: float, hair: Color) -> void:
	# 中文：按样式建须髯 / build beard by style
	match C["beard"]:
		"short":
			_cap(head, hr * 0.55, hr * 0.5, Vector3(0, hr * 0.35, hr * 0.5), hair, Vector3(180, 0, 0))
		"goatee":
			_cap(head, hr * 0.12, hr * 0.55, Vector3(0, hr * 0.28, hr * 0.72), hair, Vector3(165, 0, 0))
			_box(head, Vector3(hr * 0.34, hr * 0.1, hr * 0.08), Vector3(0, hr * 0.62, hr * 0.78), hair)
		"long":
			# 长髯垂胸 / long beard draping to chest
			_cap(head, hr * 0.42, hr * 1.9, Vector3(0, hr * 0.25, hr * 0.62), hair, Vector3(150, 0, 0), 0.0, 0.95, 8)
			_cap(head, hr * 0.10, hr * 0.8, Vector3(-hr * 0.32, hr * 0.35, hr * 0.6), hair, Vector3(160, 0, 10), 0.0, 0.95, 6)
			_cap(head, hr * 0.10, hr * 0.8, Vector3(hr * 0.32, hr * 0.35, hr * 0.6), hair, Vector3(160, 0, -10), 0.0, 0.95, 6)
			_box(head, Vector3(hr * 0.5, hr * 0.09, hr * 0.1), Vector3(0, hr * 0.66, hr * 0.72), hair)
		"bristly":
			# 络腮钢髯 / bristly full beard — 张飞
			_sph(head, hr * 0.85, Vector3(0, hr * 0.45, hr * 0.3), hair, Vector3(0.9, 0.75, 0.85))
			_box(head, Vector3(hr * 0.55, hr * 0.14, hr * 0.1), Vector3(0, hr * 0.62, hr * 0.74), hair)
			for i in range(5):
				var a := -0.5 + i * 0.25
				_cap(head, hr * 0.05, hr * 0.35, Vector3(a * hr, hr * 0.15, hr * 0.75), hair, Vector3(140 + i * 4, 0, a * 18), 0.0, 0.95, 4)
		"droopy":
			# 美髯垂须 / droopy mustache-beard
			_cap(head, hr * 0.3, hr * 0.9, Vector3(0, hr * 0.2, hr * 0.66), hair, Vector3(160, 0, 0), 0.0, 0.95, 8)
			_cap(head, hr * 0.06, hr * 0.5, Vector3(-hr * 0.2, hr * 0.5, hr * 0.72), hair, Vector3(150, 0, -25), 0.0, 0.95, 4)
			_cap(head, hr * 0.06, hr * 0.5, Vector3(hr * 0.2, hr * 0.5, hr * 0.72), hair, Vector3(150, 0, 25), 0.0, 0.95, 4)
		"purple":
			# 紫髯 / purple beard — 孙权
			var pc := Color(0.38, 0.16, 0.42)
			_cap(head, hr * 0.35, hr * 0.7, Vector3(0, hr * 0.22, hr * 0.66), pc, Vector3(160, 0, 0), 0.0, 0.95, 8)
			_box(head, Vector3(hr * 0.4, hr * 0.08, hr * 0.08), Vector3(0, hr * 0.6, hr * 0.72), pc)
		"five":
			# 五绺长髯 / five-strand beard
			for i in range(5):
				var fx: float = (-0.6 + i * 0.3) * hr
				var fl: float = hr * (1.6 - abs(fx) / hr * 0.6)
				_cap(head, hr * 0.07, fl, Vector3(fx, hr * 0.3, hr * 0.6), hair, Vector3(150, 0, fx * 8), 0.0, 0.95, 4)

func _build_headwear(head: Node3D, hr: float) -> void:
	# 中文：按样式建头饰 / build headwear by style
	match C["headwear"]:
		"band":
			_cyl(head, hr * 1.04, hr * 1.06, hr * 0.22, Vector3(0, hr * 1.05, 0), C["robe"], Vector3.ZERO, 0.0, 0.8, 14)
			_sph(head, hr * 0.12, Vector3(0, hr * 1.1, -hr * 0.95), C["robe"])
		"crown":
			# 进贤冠 / scholar crown
			_cyl(head, hr * 0.75, hr * 0.95, hr * 0.5, Vector3(0, hr * 1.35, -hr * 0.1), Color(0.16, 0.13, 0.10), Vector3.ZERO, 0.0, 0.8, 14)
			_box(head, Vector3(hr * 1.3, hr * 0.35, hr * 0.9), Vector3(0, hr * 1.4, -hr * 0.2), Color(0.16, 0.13, 0.10))
		"feather":
			# 双雉鸡翎盔 / helmet with pheasant feathers — 吕布
			_sph(head, hr * 1.08, Vector3(0, hr * 1.0, 0), C["armor"], Vector3(1.0, 0.95, 1.0), float(C["metal"]), 0.4)
			_cyl(head, hr * 0.18, hr * 0.28, hr * 0.3, Vector3(0, hr * 1.35, 0), Color(0.7, 0.12, 0.1), Vector3.ZERO, 0.0, 0.8, 10)
			for side in [-1.0, 1.0]:
				var f := _cap(head, hr * 0.05, hr * 2.6, Vector3(side * hr * 0.35, hr * 1.4, -hr * 0.3), Color(0.85, 0.55, 0.15), Vector3(24, 0, side * 12), 0.0, 0.8, 6)
				f.scale.z = 0.5
		"helmet":
			# 武将盔 / general helmet
			_sph(head, hr * 1.08, Vector3(0, hr * 1.02, 0), C["armor"], Vector3(1.0, 0.92, 1.0), float(C["metal"]), 0.4)
			_cyl(head, hr * 0.16, hr * 0.24, hr * 0.35, Vector3(0, hr * 1.32, 0), Color(0.72, 0.14, 0.12), Vector3.ZERO, 0.0, 0.8, 10)
			_box(head, Vector3(hr * 1.7, hr * 0.12, hr * 0.3), Vector3(0, hr * 1.0, hr * 0.75), C["armor"], Vector3.ZERO, float(C["metal"]), 0.4)
		"monk":
			# 僧帽 / monk hood
			_sph(head, hr * 1.06, Vector3(0, hr * 0.95, 0), Color(0.85, 0.68, 0.2), Vector3(1.0, 0.9, 1.0))
			_sph(head, hr * 0.9, Vector3(0, hr * 1.05, -hr * 0.15), Color(0.85, 0.68, 0.2), Vector3(1.0, 0.7, 1.0))
		"phoenix":
			# 金凤翅盔 / phoenix-wing golden crown
			_sph(head, hr * 1.06, Vector3(0, hr * 1.0, 0), Color(0.82, 0.62, 0.16), Vector3.ONE, 0.85, 0.25)
			for side in [-1.0, 1.0]:
				# 中文：金凤翅——细根宽梢的锥形翼片，压扁后成刃状 / gold phoenix wing — tapered blade, flattened
				var w := _cyl(head, hr * 0.06, hr * 1.5, hr * 1.7, Vector3(side * hr * 0.9, hr * 1.05, -hr * 0.1), Color(0.9, 0.72, 0.25), Vector3(90, 0, side * 35), 0.85, 0.25, 6)
				w.scale.z = 0.45
		"bun":
			# 发髻 / hair bun
			_sph(head, hr * 0.35, Vector3(0, hr * 1.35, -hr * 0.2), C["hair"])
			_cyl(head, hr * 0.7, hr * 0.72, hr * 0.16, Vector3(0, hr * 1.12, -hr * 0.05), Color(0.35, 0.1, 0.1), Vector3.ZERO, 0.0, 0.8, 12)

## ==================== 网格工具 / mesh helpers ====================

func _big_cape(r: Dictionary, col: Color) -> void:
	## 中文：剪影级大披风——及膝大氅 + 肩部披领 + 金肩扣，4m 外可辨。
	##      用于强化角色辨识度（人物远看首先读到的就是外轮廓）。
	## English: a silhouette-grade big cape — knee-length mantle + shoulder
	##          capelet + gold clasps, legible at 4 m. Used to boost
	##          character identity (silhouette is what reads from afar).
	var H := float(C["height"])
	var B := float(C["bulk"])
	var sh_x := H * 0.105 * B * float(C["shoulder_w"])
	# 主披风：从肩到膝的宽幅大氅（随胸枢轴微仰）/ main mantle, shoulders to knees
	var cape := _box(r["chest"], Vector3(H * 0.30 * B, H * 0.52, H * 0.010),
		Vector3(0, -H * 0.16, -H * 0.078), col, Vector3(4, 0, 0), 0.0, 0.92)
	rig["big_cape"] = cape
	# 肩部披领：围颈一圈的小披肩（锥口朝下）/ shoulder capelet around the neck
	_cap(r["chest"], H * 0.125 * B, H * 0.095, Vector3(0, H * 0.070, -H * 0.028), col, Vector3(-162, 0, 0), 0.0, 0.92, 10)
	# 金肩扣 ×2 / gold clasps
	_sph(r["chest"], H * 0.013, Vector3(-sh_x * 0.70, H * 0.068, -H * 0.034), C["belt_metal"], Vector3.ONE, 0.9, 0.3)
	_sph(r["chest"], H * 0.013, Vector3(sh_x * 0.70, H * 0.068, -H * 0.034), C["belt_metal"], Vector3.ONE, 0.9, 0.3)

func _mianliu(r: Dictionary, n_strand := 5) -> void:
	## 中文：天子冕旒——冠前金梁 + 垂珠帘（默认前 5 后 5 串），帝王专属剪影。
	## English: the emperor's mianliu — gold beam across the crown with
	##          hanging bead strands (5 front + 5 rear), a regal silhouette.
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.85, 0.68, 0.22)
	var jade := Color(0.55, 0.75, 0.62)
	# 冠前/冠后金梁 / gold beams front & rear
	_box(r["head"], Vector3(hr * 1.60, hr * 0.10, hr * 0.12), Vector3(0, hr * 1.50, hr * 0.60), gold, Vector3.ZERO, 0.85, 0.3)
	_box(r["head"], Vector3(hr * 1.60, hr * 0.10, hr * 0.12), Vector3(0, hr * 1.50, -hr * 0.60), gold, Vector3.ZERO, 0.85, 0.3)
	# 垂珠串（大颗珠子，4m 外可读）/ hanging bead strands (chunky, reads at 4 m)
	for zsign in [1.0, -1.0]:
		for i in range(n_strand):
			var bx := (i - (n_strand - 1) * 0.5) * hr * 0.34
			for k in range(5):
				_sph(r["head"], hr * 0.075, Vector3(bx, hr * (1.38 - k * 0.21), zsign * hr * 0.66), jade, Vector3.ONE, 0.2, 0.4)

func _tall_crown_beams(r: Dictionary, n := 2) -> void:
	## 中文：高冠叠梁——在现有冠顶之上叠加 n 道金梁与两侧立柱，
	##      抬高冠体轮廓（袁绍/曹操等权臣的"高冠"剪影）。
	## English: stacked crown beams — n gold bars with side posts above the
	##          existing crown, raising the hat silhouette (Yuan Shao / Cao
	##          Cao style "tall crown").
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var gold := Color(0.85, 0.68, 0.22)
	for i in range(n):
		var yy := hr * (1.72 + i * 0.18)
		_box(r["head"], Vector3(hr * (1.42 - i * 0.14), hr * 0.11, hr * 0.13),
			Vector3(0, yy, -hr * 0.16), gold, Vector3.ZERO, 0.85, 0.3)
	# 两侧立柱 / twin side posts
	_box(r["head"], Vector3(hr * 0.09, hr * 0.52, hr * 0.09), Vector3(-hr * 0.66, hr * 1.72, -hr * 0.16), gold, Vector3.ZERO, 0.85, 0.3)
	_box(r["head"], Vector3(hr * 0.09, hr * 0.52, hr * 0.09), Vector3(hr * 0.66, hr * 1.72, -hr * 0.16), gold, Vector3.ZERO, 0.85, 0.3)

func _pivot(p: Node, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n

func _mat(col: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.12
	return m

func _part(p: Node, mesh: Mesh, pos: Vector3, col: Color, rot := Vector3.ZERO,
		scl := Vector3.ONE, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.material_override = _mat(col, metal, rough)
	p.add_child(mi)
	return mi

func _box(p: Node, sz: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _sph(p: Node, r: float, pos: Vector3, col: Color, scl := Vector3.ONE, metal := 0.0, rough := 0.55) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return _part(p, m, pos, col, Vector3.ZERO, scl, metal, rough)

func _cap(p: Node, r: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, _seg := 12) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _cyl(p: Node, rt: float, rb: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.8, seg := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)

func _torus(p: Node, r: float, thick: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.5) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r
	m.outer_radius = r + thick
	return _part(p, m, pos, col, rot, Vector3.ONE, metal, rough)
