# ============================================================================
# gameplay.gd — 交互逻辑脚本（游戏模式）
# gameplay.gd — Interactive Logic Script (Game Mode)
# ============================================================================
# 仅在游戏模式（Engine.is_in_movie_maker_mode() == false）下激活
# Active only in game mode (Engine.is_in_movie_maker_mode() == false)
#
# 职责 / Responsibilities:
#   1. 玩家收集线索（点击线索方块）/ Player collects clues (click clue boxes)
#   2. 收集足够线索后触发真相选择 / Trigger truth choice after enough clues
#   3. 分支选择按钮显示（相信A/相信B）/ Branch choice buttons (believe A / believe B)
#   4. 不同选择揭示不同真相层 / Different choices reveal different truth layers
#   5. 点击加速对话 / Click to speed up dialogue
#   6. ESC 退出 / ESC to quit
# ============================================================================

extends Node

# === 主控制器引用 / Main Controller Reference ===
var main: Node3D = null

# === 交互参数 / Interaction Parameters ===
var dialogue_speed: float = 0.045       # 打字机每字延迟(秒) / Typewriter char delay (sec)
var fast_dialogue_speed: float = 0.01   # 加速时每字延迟 / Fast typewriter char delay
var camera_transition: float = 1.2      # 摄像机切换时长 / Camera transition duration
var dialogue_pause: float = 1.0         # 对话行间暂停 / Pause between dialogue lines
var min_clues_for_choice: int = 2       # 触发选择所需最少线索 / Min clues to trigger choice

# === 内部状态 / Internal State ===
var _camera: Camera3D = null
var _is_typing: bool = false             # 是否正在打字 / Is typing
var _skip_typing: bool = false           # 是否跳过打字 / Skip typing
var _waiting_for_choice: bool = false    # 是否等待选择 / Waiting for choice
var _selected_next: Variant = null       # 用户选择结果 / User selection result
var _choice_buttons: Array = []          # 选择按钮列表 / Choice button list
var _tween_data: Dictionary = {}
var _clue_interaction_enabled: bool = true  # 是否允许线索交互 / Clue interaction enabled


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
	# AI 可调整交互参数或加载额外分支数据
	# AI can adjust interaction params or load additional branch data

	dialogue_speed = 0.045              # 正常打字机速度 / Normal typewriter speed
	fast_dialogue_speed = 0.01          # 加速打字机速度 / Fast typewriter speed
	camera_transition = 1.2             # 摄像机切换时长 / Camera transition duration
	dialogue_pause = 1.0                # 对话行间暂停 / Pause between dialogue lines
	min_clues_for_choice = 2            # 触发选择所需最少线索 / Min clues for choice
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

		# 跳过线索特写和反转揭示场景（游戏模式由交互处理）/ Skip close-up & twist scenes
		if scene.get("clue_focus", -1) >= 0 or scene.get("twist_reveal", false):
			i += 1
			continue

		# 播放场景 / Play scene
		await _play_scene_interactive(scene)

		# 检查分支点 / Check for branch point
		var branch_id: String = scene.get("branch", "")
		if not branch_id.is_empty():
			# 等待玩家收集足够线索 / Wait for player to collect enough clues
			await _wait_for_clues()

			# 显示选择按钮 / Show choice buttons
			var next: Variant = await _show_choices(branch_id)
			# 根据选择跳转 / Jump based on selection
			if next is int:
				i = next
				continue
			elif next is String:
				var found: int = main._find_scene_index(next)
				if found >= 0:
					i = found
					continue
				# 如果是反转结局场景名，直接跳到最后 / If twist ending, jump to last scene
				if next == "ending_twist":
					i = script_data.size() - 1
					continue
		i += 1


# ============================================================================
# _wait_for_clues() — 等待玩家收集足够线索 / Wait for player to collect enough clues
# ============================================================================
func _wait_for_clues() -> void:
	if main.collected_clues >= min_clues_for_choice:
		return

	# 显示提示 / Show prompt
	main._show_narration("收集更多线索... / Collect more clues...")
	_clue_interaction_enabled = true

	# 等待收集 / Wait for collection
	while main.collected_clues < min_clues_for_choice:
		await get_tree().process_frame

	await main._hide_narration()


# ============================================================================
# _play_scene_interactive(scene) — 播放单个场景（交互模式）
# _play_scene_interactive(scene) — Play single scene (interactive mode)
# ============================================================================
func _play_scene_interactive(scene: Dictionary) -> void:
	# 切换摄像机 / Switch camera
	var cam_data: Dictionary = scene.get("camera", {})
	if not cam_data.is_empty():
		var cam_pos: Vector3 = cam_data.get("position", Vector3(0, 1.8, 5))
		var cam_look: Vector3 = cam_data.get("look_at", Vector3.ZERO)
		var cam_fov: float = cam_data.get("fov", 55.0)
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

	# 禁用线索交互 / Disable clue interaction
	_clue_interaction_enabled = false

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

	# 根据选择显示不同真相层 / Show different truth layers based on choice
	if next_val == "ending_wrong":
		main._show_narration(main.red_herring_text)
		await get_tree().create_timer(3.0).timeout
		await main._hide_narration()
	elif next_val == "ending_twist":
		main._show_narration(main.twist_text)
		await get_tree().create_timer(3.0).timeout
		await main._hide_narration()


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

	# 鼠标点击：加速对话或收集线索 / Mouse click: speed up dialogue or collect clue
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _is_typing:
				_skip_typing = true
			elif _clue_interaction_enabled and not _waiting_for_choice:
				_try_collect_clue(event.position)


# ============================================================================
# _try_collect_clue(screen_pos) — 尝试点击收集线索 / Try to collect clue by clicking
# ============================================================================
func _try_collect_clue(screen_pos: Vector2) -> void:
	# 从摄像机发射射线检测线索 / Raycast from camera to detect clues
	var from: Vector3 = _camera.project_ray_origin(screen_pos)
	var dir: Vector3 = _camera.project_ray_normal(screen_pos)
	var space_state: PhysicsDirectSpaceState3D = _camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 20.0)
	var result: Dictionary = space_state.intersect_ray(query)

	if result.is_empty():
		return

	var collider: Object = result["collider"]
	# 向上查找线索节点 / Find clue node upward
	var node: Node = collider
	while node:
		if node is Node3D and node.has_meta("collected"):
			main._collect_clue(node as Node3D)
			return
		node = node.get_parent()


# ============================================================================
# _switch_camera(pos, look_at, duration, fov) — 切换摄像机
# _switch_camera(pos, look_at, duration, fov) — Switch camera
# ============================================================================
func _switch_camera(target_pos: Vector3, look_at: Vector3, duration: float, fov: float = 55.0) -> void:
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
			# 颤抖（悬疑效果）/ Tremble (suspense effect)
			var tween := create_tween()
			for j in range(5):
				tween.tween_property(char_node, "position:x", char_node.position.x + 0.05, 0.05)
				tween.tween_property(char_node, "position:x", char_node.position.x - 0.05, 0.05)


# ============================================================================
# _exit_tree() — 清理 / Cleanup
# ============================================================================
func _exit_tree() -> void:
	print("[gameplay] 清理 / Cleanup")
