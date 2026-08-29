# ============================================================================
# test_main.gd — 科幻未来 GdUnit4 测试
# test_main.gd — Sci-Fi Future GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_protagonist_spawned — 主角已生成 / Protagonist is spawned
#   2. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   3. test_script_data_loaded — 科幻剧本已加载 / Sci-fi script is loaded
#   4. test_scenery_built — 科幻场景已构建 / Sci-fi scenery is built
#   5. test_branch_data_ready — 拥抱AI/抵抗AI分支已就绪 / Branch data ready
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestScifiFuture
extends GdUnitTestSuite

# === 测试场景引用 / Test Scene Reference ===
var _scene: Node3D = null


# ============================================================================
# before_test() — 每个测试前执行 / Execute before each test
# ============================================================================
func before_test() -> void:
	# 实例化主场景 / Instantiate main scene
	_scene = preload("res://scenes/main.tscn").instantiate()
	add_child(_scene)
	# 等待 _ready() 完成 / Wait for _ready() to complete
	await await_msec(300)


# ============================================================================
# after_test() — 每个测试后执行 / Execute after each test
# ============================================================================
func after_test() -> void:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null


# ============================================================================
# test_protagonist_spawned — 验证主角已生成
# test_protagonist_spawned — Verify protagonist is spawned
# ============================================================================
func test_protagonist_spawned() -> void:
	# Characters 节点应有子节点 / Characters node should have children
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("主角节点为空 / No protagonist spawned") \
		.is_greater(0)

	# characters_list 应有数据 / characters_list should have entries
	assert_array(_scene.characters_list) \
		.override_failure_message("主角列表为空 / characters_list is empty") \
		.is_not_empty()

	# 每个主角应有名称与角色元数据 / Each protagonist should have name & role metadata
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		var char_name: String = char_node.get_meta("name", "")
		assert_str(char_name) \
			.override_failure_message("主角 %d 无名称 / Protagonist %d has no name" % [i, i]) \
			.is_not_empty()
		# 应有角色元数据 / Should have role metadata
		var role: String = char_node.get_meta("role", "")
		assert_str(role) \
			.override_failure_message("主角 %d 无角色 / Protagonist %d has no role" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_dialogue_displayed — 验证对话可显示
# test_dialogue_displayed — Verify dialogue can be displayed
# ============================================================================
func test_dialogue_displayed() -> void:
	# 测试显示对话 / Test showing dialogue
	var test_text: String = "系统在线 / System online"
	_scene._show_dialogue(0, test_text)

	# 等待一帧确保 UI 更新 / Wait a frame for UI update
	await await_msec(50)

	# 对话框文字应匹配 / Dialogue box text should match
	assert_str(_scene.dialogue_box.text) \
		.override_failure_message("对话文字不匹配 / Dialogue text mismatch") \
		.is_equal(test_text)

	# 说话者标签应不为空 / Speaker label should not be empty
	assert_str(_scene.speaker_label.text) \
		.override_failure_message("说话者标签为空 / Speaker label is empty") \
		.is_not_empty()

	# 测试清除对话 / Test clearing dialogue
	_scene._clear_dialogue()
	await await_msec(50)
	assert_str(_scene.dialogue_box.text) \
		.override_failure_message("对话未清除 / Dialogue not cleared") \
		.is_empty()


# ============================================================================
# test_script_data_loaded — 验证科幻剧本已加载
# test_script_data_loaded — Verify sci-fi script is loaded
# ============================================================================
func test_script_data_loaded() -> void:
	# 剧本数据不应为空 / Script data should not be empty
	assert_array(_scene.script_data) \
		.override_failure_message("剧本数据为空 / Script data is empty") \
		.is_not_empty()

	# 每个场景应有 dialogue 字段 / Each scene should have dialogue field
	for i in range(_scene.script_data.size()):
		var scene: Dictionary = _scene.script_data[i]
		assert_bool(scene.has("dialogue")) \
			.override_failure_message("场景 %d 缺少 dialogue 字段 / Scene %d missing 'dialogue' field" % [i, i]) \
			.is_true()

	# 应包含命运抉择分支场景 / Should contain fateful choice branch scene
	var has_branch_scene: bool = false
	for s in _scene.script_data:
		var branch_id: String = s.get("branch", "")
		if branch_id == "choice_ai":
			has_branch_scene = true
			break
	assert_bool(has_branch_scene) \
		.override_failure_message("未找到 choice_ai 分支场景 / choice_ai branch scene not found") \
		.is_true()


# ============================================================================
# test_scenery_built — 验证科幻场景已构建
# test_scenery_built — Verify sci-fi scenery is built
# ============================================================================
func test_scenery_built() -> void:
	# Scenery 节点应有子节点（建筑/全息/飞行器/星空等）
	# Scenery node should have children (buildings/hologram/vehicle/starfield)
	var scenery_count: int = _scene.scenery_node.get_child_count()
	assert_int(scenery_count) \
		.override_failure_message("科幻场景为空 / Scenery is empty") \
		.is_greater(0)

	# 星空粒子节点应已创建 / Starfield particles node should be created
	assert_object(_scene.starfield_node) \
		.override_failure_message("星空粒子节点未创建 / Starfield node not created") \
		.is_not_null()

	# 科技元素元数据应已设置 / Tech elements metadata should be set
	assert_str(_scene.get_meta("tech_hologram", "")) \
		.override_failure_message("科技元素未设置 / Tech elements not set") \
		.is_not_empty()

	# 冲突元数据应已设置 / Conflict metadata should be set
	assert_str(_scene.get_meta("conflict_type", "")) \
		.override_failure_message("核心冲突未设置 / Conflict not set") \
		.is_not_empty()

	# 结局元数据应已设置 / Ending metadata should be set
	assert_str(_scene.get_meta("ending_utopia", "")) \
		.override_failure_message("结局未设置 / Ending not set") \
		.is_not_empty()


# ============================================================================
# test_branch_data_ready — 验证拥抱AI/抵抗AI分支已就绪
# test_branch_data_ready — Verify embrace/resist AI branch data is ready
# ============================================================================
func test_branch_data_ready() -> void:
	# 分支数据不应为空 / Branch data should not be empty
	assert_array(_scene.branches_data) \
		.override_failure_message("分支数据为空 / Branch data is empty") \
		.is_not_empty()

	# 应包含 choice_ai 分支 / Should contain choice_ai branch
	var branch: Dictionary = _scene._get_branch("choice_ai")
	assert_bool(branch.is_empty()) \
		.override_failure_message("未找到 choice_ai 分支 / choice_ai branch not found") \
		.is_false()

	# 分支应有 2 个选项（拥抱AI/抵抗AI）/ Branch should have 2 options
	var options: Array = branch.get("options", [])
	assert_int(options.size()) \
		.override_failure_message("分支选项数不为 2 / Branch option count is not 2") \
		.is_equal(2)

	# 第一个选项应跳转到乌托邦场景 / First option should lead to utopia
	var first_next: Variant = options[0].get("next", "")
	assert_str(first_next) \
		.override_failure_message("第一个选项未指向乌托邦 / First option not utopia") \
		.is_equal("scene_utopia")

	# 第二个选项应跳转到反乌托邦场景 / Second option should lead to dystopia
	var second_next: Variant = options[1].get("next", "")
	assert_str(second_next) \
		.override_failure_message("第二个选项未指向反乌托邦 / Second option not dystopia") \
		.is_equal("scene_dystopia")
