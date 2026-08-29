# ============================================================================
# test_main.gd — 励志奋斗 GdUnit4 测试
# test_main.gd — Inspirational Struggle GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_characters_spawned — 角色已生成 / Characters are spawned
#   2. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   3. test_script_data_loaded — 剧本数据已加载 / Script data is loaded
#   4. test_motivational_lines_loaded — 励志金句已加载 / Motivational lines loaded
#   5. test_branches_loaded — 分支数据已加载 / Branch data loaded
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestInspirationalStruggle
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
# test_characters_spawned — 验证角色已生成
# test_characters_spawned — Verify characters are spawned
# ============================================================================
func test_characters_spawned() -> void:
	# Characters 节点应有子节点 / Characters node should have children
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("角色节点为空 / No characters spawned") \
		.is_greater(0)

	# characters_list 应有数据 / characters_list should have entries
	assert_array(_scene.characters_list) \
		.override_failure_message("角色列表为空 / characters_list is empty") \
		.is_not_empty()

	# 每个角色应有名称元数据 / Each character should have name metadata
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		var char_name: String = char_node.get_meta("name", "")
		assert_str(char_name) \
			.override_failure_message("角色 %d 无名称 / Character %d has no name" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_dialogue_displayed — 验证对话可显示
# test_dialogue_displayed — Verify dialogue can be displayed
# ============================================================================
func test_dialogue_displayed() -> void:
	# 测试显示对话 / Test showing dialogue
	var test_text: String = "测试对话 / Test dialogue"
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
# test_script_data_loaded — 验证剧本数据已加载
# test_script_data_loaded — Verify script data is loaded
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

	# 每个场景应有 tone 字段（色调转变用）/ Each scene should have tone field
	for i in range(_scene.script_data.size()):
		var scene: Dictionary = _scene.script_data[i]
		assert_bool(scene.has("tone")) \
			.override_failure_message("场景 %d 缺少 tone 字段 / Scene %d missing 'tone' field" % [i, i]) \
			.is_true()


# ============================================================================
# test_motivational_lines_loaded — 验证励志金句已加载
# test_motivational_lines_loaded — Verify motivational lines are loaded
# ============================================================================
func test_motivational_lines_loaded() -> void:
	# 励志金句列表不应为空 / Motivational lines should not be empty
	assert_array(_scene.motivational_lines) \
		.override_failure_message("励志金句为空 / Motivational lines is empty") \
		.is_not_empty()

	# 每条金句应为非空字符串 / Each line should be a non-empty string
	for i in range(_scene.motivational_lines.size()):
		var line: String = _scene.motivational_lines[i]
		assert_str(line) \
			.override_failure_message("金句 %d 为空 / Line %d is empty" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_branches_loaded — 验证分支数据已加载
# test_branches_loaded — Verify branch data is loaded
# ============================================================================
func test_branches_loaded() -> void:
	# 分支数据不应为空 / Branch data should not be empty
	assert_array(_scene.branches_data) \
		.override_failure_message("分支数据为空 / Branch data is empty") \
		.is_not_empty()

	# 每个分支应有 id 和 options / Each branch should have id and options
	for i in range(_scene.branches_data.size()):
		var branch: Dictionary = _scene.branches_data[i]
		assert_bool(branch.has("id")) \
			.override_failure_message("分支 %d 缺少 id 字段 / Branch %d missing 'id' field" % [i, i]) \
			.is_true()
		assert_bool(branch.has("options")) \
			.override_failure_message("分支 %d 缺少 options 字段 / Branch %d missing 'options' field" % [i, i]) \
			.is_true()
		# 每个分支应有 2 个选项（坚持/放弃）/ Each branch should have 2 options
		var options: Array = branch.get("options", [])
		assert_int(options.size()) \
			.override_failure_message("分支 %d 选项数不为 2 / Branch %d options not 2" % [i, i]) \
			.is_equal(2)
