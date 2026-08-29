# ============================================================================
# gameplay.gd — 交互逻辑脚本（游戏模式）
# gameplay.gd — Interactive Logic Script (Game Mode)
# ============================================================================
# 仅在游戏模式（Engine.is_in_movie_maker_mode() == false）下激活
# Active only in game mode (Engine.is_in_movie_maker_mode() == false)
#
# 职责 / Responsibilities:
#   1. 交互式剧本播放（到分支点暂停）/ Interactive script playback (pause at branches)
#   2. 前进/后退/查看分支选择 / Forward/back/inspect branch choices
#   3. 选择跳转到对应惊吓场景 / Jump to scare scene based on choice
#   4. 惊吓点触发（调用 main._trigger_scare）/ Scare point triggering
#   5. 真相揭示结局 / Reveal truth ending
#   6. 点击加速对话 / Click to speed up dialogue
#   7. ESC 退出 / ESC to quit
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 交互参数 / Interaction Parameters ===
var dialogue_speed: float = 0.05        # 打字机每字延迟(秒) / Typewriter char delay (sec)
var fast_dialogue_speed: float = 0.015   # 加速时每字延迟 / Fast typewriter char delay
var camera_transition: float = 1.5      # 摄像机切换时长 / Camera transition duration
var dialogue_pause: float = 1.2         # 对话行间暂停 / Pause between dialogue lines

# === 目标场景映射 / Target Scene Mapping ===
# 分支 next 值 → 剧本场景索引 / Branch next value → script scene index
# AI 可根据实际剧本调整映射 / AI can adjust mapping based on actual script
var _scene_targets: Dictionary = {
	"scare_light": 1,       # 灯光惊吓场景 / Light scare scene
	"scare_mirror": 2,      # 镜子惊吓场景 / Mirror scare scene
	"scare_footsteps": 3,   # 脚步声惊吓场景 / Footsteps scare scene
	"scare_door": 4,        # 门后黑影场景 / Door shadow scene
	"ending_reveal": -1,    # 真相揭示（最后一个场景）/ Reveal (last scene)
}

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _is_typing: bool = false             # 是否正在打字 / Is typing
var _skip_typing: bool = false           # 是否跳过打字 / Skip typing
var _waiting_for_choice: bool = false    # 是否等待选择 / Waiting for choice
var _selected_next: Variant = null       # 用户选择结果 / User selection result
var _choice_buttons: Array = []          # 选择按钮列表 / Choice button list
var _tween_data: Dictionary = {}


# ============================================================================
# enable_interaction(main_node) — 启用交互（由 main.gd 调用）
# enable_interaction(main_node) — Enable interaction (called by main.gd)
# ============================================================================
func enable_interaction(main_node: Node3D) -> void:
	main = main_node
	_camera = main.camera
	_camera.current = true
	set_process_input(true)

	# 设置交互参数 / Setup interaction parameters
	_setup_interaction()

	# 播放剧本（交互模式）/ Play script (interactive mode)
	await _play_scenes_interactive()

	# 剧本结束，退出 / Script complete, quit
	print("[gameplay] 剧本结束，退出 / Script complete, quitting")
	get_tree().quit()


# ============================================================================
# _setup_interaction() — 设置交互参数 / Setup interaction parameters
# ============================================================================
# BLOCK: branches
func _setup_interaction() -> void:
	# AI_FILL: branches
	# AI 可调整交互参数或修改目标场景映射
	# AI can adjust interaction params or modify scene target mapping

	dialogue_speed = 0.05              # 正常打字机速度 / Normal typewriter speed
	fast_dialogue_speed = 0.015        # 加速打字机速度 / Fast typewriter speed
	camera_transition = 1.5            # 摄像机切换时长 / Camera transition duration
	dialogue_pause = 1.2               # 对话行间暂停 / Pause between dialogue lines

	# 目标场景映射（next 值 → 场景索引）/ Target scene mapping (next → scene index)
	# -1 表示最后一个场景 / -1 means last scene
	_scene_targets = {
		"scare_light": 1,
		"scare_mirror": 2,
		"scare_footsteps": 3,
		"scare_door": 4,
		"ending_reveal": -1,
	}
# END BLOCK: branches


# ============================================================================
# _play_scenes_interactive() — 交互式播放剧本
# _play_scenes_interactive() — Play script interactively
# ============================================================================
func _play_scenes_interactive() -> void:
	var script_data: Array = main.script_data
	var i: int = 0

	while i >= 0 and i < script_data.size():
		var scene: Dictionary = script_data[i]
		print("[gameplay] 场景 %d: %s / Scene %d: %s" % [i, scene.get("scene", ""), i, scene.get("scene", "")])

		# 播放场景（含惊吓触发与揭示）/ Play scene (incl. scare trigger & reveal)
		await _play_scene_interactive(scene)

		# 检查分支点 / Check for branch point
		var branch_id: String = scene.get("branch", "")
		if not branch_id.is_empty():
			# 显示选择按钮 / Show choice buttons
			var next: Variant = await _show_choices(branch_id)
			# 根据选择跳转 / Jump based on selection
			var target_idx: int = _resolve_target(next)
			if target_idx >= 0:
				i = target_idx
				continue
		i += 1


# ============================================================================
# _resolve_target(next_val) — 将选择结果解析为场景索引
# _resolve_target(next_val) — Resolve selection to scene index
# ============================================================================
func _resolve_target(next_val: Variant) -> int:
	if next_val is int:
		return next_val
	elif next_val is String:
		# 查找映射 / Look up mapping
		if _scene_targets.has(next_val):
			var idx: int = _scene_targets[next_val]
			if idx < 0:
				# -1 表示最后一个场景 / -1 means last scene
				return main.script_data.size() - 1
			return idx
		# 尝试按场景名查找 / Try finding by scene name
		return main._find_scene_index(next_val)
	return -1


# ============================================================================
# _play_scene_interactive(scene) — 播放单个场景（交互模式）
# _play_scene_interactive(scene) — Play single scene (interactive mode)
# ============================================================================
func _play_scene_interactive(scene: Dictionary) -> void:
	# 切换摄像机 / Switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1.6, 4))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3(0, 1.6, 0))
		var cam_fov: float = cam_data.get("fov", 60.0)
		await _switch_camera(cam_pos, cam_look, camera_transition, cam_fov)

	# 显示旁白 / Show narration
	var narration: String = scene.get("narration", "")
	if not narration.is_empty():
		main._show_narration(narration)
		await get_tree().create_timer(2.0).timeout
		await main._hide_narration()

	# 执行角色动作 / Execute character actions
	var actions: Array = scene.get("actions", [])
	for action in actions:
		_execute_action(action)

	# 触发惊吓点（如有）/ Trigger scare point (if any)
	var scare_index: int = scene.get("scare_trigger", -1)
	if scare_index >= 0 and scare_index < main.scare_points_list.size():
		# 短暂停顿后触发惊吓 / Brief pause then trigger scare
		await get_tree().create_timer(0.5).timeout
		main._trigger_scare(main.scare_points_list[scare_index])
		await get_tree().create_timer(1.5).timeout

	# 真相揭示场景：显示完整揭示文本 / Reveal scene: show full reveal text
	var is_reveal: bool = scene.get("reveal_scene", false)
	if is_reveal and not main.reveal_text.is_empty():
		main._show_narration(main.reveal_text)
		await get_tree().create_timer(3.5).timeout
		await main._hide_narration()

	# 播放对话 / Play dialogue
	var dialogues: Array = scene.get("dialogue", [])
	for line in dialogues:
		var speaker: int = line.get("speaker", 0)
		var text: String = line.get("text", "")
		await _typewriter_dialogue(speaker, text)
		await get_tree().create_timer(dialogue_pause).timeout

	# 清除对话 / Clear dialogue
	main._clear_dialogue()


# ============================================================================
# _show_choices(branch_id) — 显示分支选择按钮
# _show_choices(branch_id) — Show branch choice buttons
# ============================================================================
# 返回用户选择的 next 值 / Returns the user-selected next value
func _show_choices(branch_id: String) -> Variant:
	var branch: Dictionary = main._get_branch(branch_id)
	if branch.is_empty():
		return 0

	var prompt: String = branch.get("prompt", "选择 / Choose:")
	var options: Array = branch.get("options", [])

	# 清除之前的选择按钮 / Clear previous choice buttons
	_clear_choices()

	# 创建提示标签 / Create prompt label
	var prompt_label := Label.new()
	prompt_label.text = prompt
	prompt_label.name = "ChoicePrompt"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(560, 350)
	prompt_label.size = Vector2(800, 60)
	prompt_label.add_theme_font_size_override("font_size", 28)
	main.choice_layer.add_child(prompt_label)
	_choice_buttons.append(prompt_label)

	# 创建选择按钮 / Create choice buttons
	for i in range(options.size()):
		var option: Dictionary = options[i]
		var btn := Button.new()
		btn.text = option.get("text", "选项 / Option")
		btn.name = "ChoiceButton_%d" % i
		btn.position = Vector2(660, 430 + i * 65)
		btn.size = Vector2(600, 50)
		btn.add_theme_font_size_override("font_size", 22)
		# 连接按钮信号，传入 next 值 / Connect signal with next value
		var next_val: Variant = option.get("next", i)
		btn.pressed.connect(_on_choice_selected.bind(next_val))
		main.choice_layer.add_child(btn)
		_choice_buttons.append(btn)

	# 等待用户选择 / Wait for user selection
	_waiting_for_choice = true
	_selected_next = null
	while _waiting_for_choice:
		await get_tree().process_frame

	return _selected_next


# ============================================================================
# _on_choice_selected(next_val) — 选择按钮回调 / Choice button callback
# ============================================================================
func _on_choice_selected(next_val: Variant) -> void:
	_selected_next = next_val
	_waiting_for_choice = false
	_clear_choices()
	print("[gameplay] 选择: %s / Selected: %s" % [str(next_val), str(next_val)])


# ============================================================================
# _clear_choices() — 清除选择按钮 / Clear choice buttons
# ============================================================================
func _clear_choices() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			btn.queue_free()
	_choice_buttons.clear()


# ============================================================================
# _input(event) — 处理输入事件 / Handle input events
# ============================================================================
func _input(event: InputEvent) -> void:
	# ESC 退出 / ESC to quit
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return

	# 鼠标点击：加速对话 / Mouse click: speed up dialogue
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _is_typing:
				_skip_typing = true


# ============================================================================
# _switch_camera(pos, look_at, duration, fov) — 切换摄像机
# _switch_camera(pos, look_at, duration, fov) — Switch camera
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float, fov: float = 60.0) -> void:
	var start_pos: Vector3 = _camera.global_position
	var start_basis: Basis = _camera.global_transform.basis
	var start_fov: float = _camera.fov

	var tmp := Transform3D()
	tmp.origin = target_pos
	tmp = tmp.looking_at(look_at, Vector3.UP)
	var target_basis: Basis = tmp.basis

	_tween_data = {
		"start_pos": start_pos,
		"target_pos": target_pos,
		"start_basis": start_basis,
		"target_basis": target_basis,
		"start_fov": start_fov,
		"target_fov": fov,
	}

	var tween := create_tween()
	tween.tween_method(
		_camera_tween_callback,
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished


# ============================================================================
# _camera_tween_callback(t) — 摄像机 Tween 回调 / Camera Tween callback
# ============================================================================
func _camera_tween_callback(t: float) -> void:
	if not _camera or _tween_data.is_empty():
		return
	var start_pos: Vector3 = _tween_data["start_pos"]
	var target_pos: Vector3 = _tween_data["target_pos"]
	var start_basis: Basis = _tween_data["start_basis"]
	var target_basis: Basis = _tween_data["target_basis"]
	var start_fov: float = _tween_data["start_fov"]
	var target_fov: float = _tween_data["target_fov"]
	_camera.global_position = start_pos.lerp(target_pos, t)
	_camera.global_transform.basis = start_basis.slerp(target_basis, t)
	_camera.fov = lerpf(start_fov, target_fov, t)


# ============================================================================
# _typewriter_dialogue(speaker, text) — 打字机对话（可加速）
# _typewriter_dialogue(speaker, text) — Typewriter dialogue (skippable)
# ============================================================================
func _typewriter_dialogue(speaker_index: int, text: String) -> void:
	var name: String = main._get_character_name(speaker_index)
	main.speaker_label.text = name
	main.dialogue_box.text = text
	main.dialogue_box.visible_characters = 0

	_is_typing = true
	_skip_typing = false
	var speed: float = dialogue_speed

	for i in range(text.length()):
		if _skip_typing:
			# 跳过：显示全部文字 / Skip: show all text
			main.dialogue_box.visible_characters = -1
			_skip_typing = false
			_is_typing = false
			return
		main.dialogue_box.visible_characters = i + 1
		await get_tree().create_timer(speed).timeout

	main.dialogue_box.visible_characters = -1
	_is_typing = false


# ============================================================================
# _execute_action(action) — 执行角色动作 / Execute character action
# ============================================================================
func _execute_action(action: Dictionary) -> void:
	var char_index: int = action.get("character", 0)
	var action_type: String = action.get("action", "")

	if char_index < 0 or char_index >= main.characters_list.size():
		return

	var char_node: Node3D = main.characters_list[char_index]

	match action_type:
		"walk":
			var target: Vector3 = action.get("target", Vector3.ZERO)
			var duration: float = action.get("duration", 2.0)
			var tween := create_tween()
			tween.tween_property(char_node, "position", target, duration)
		"turn":
			var target_angle: float = action.get("angle", 0.0)
			char_node.rotation.y = target_angle
		"tremble":
			# 颤抖（恐惧效果）/ Tremble (fear effect)
			var tween := create_tween()
			for j in range(6):
				tween.tween_property(char_node, "position:x", char_node.position.x + 0.06, 0.04)
				tween.tween_property(char_node, "position:x", char_node.position.x - 0.06, 0.04)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[gameplay] 清理 / Cleanup")
