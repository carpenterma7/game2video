# ============================================================================
# test_main.gd — 创业逆袭 GdUnit4 测试
# test_main.gd — Entrepreneur Comeback GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_characters_spawned — 角色已生成 / Characters are spawned
#   2. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   3. test_script_data_loaded — 剧本数据已加载 / Script data is loaded
#   4. test_chart_bars_built — 柱状图已构建 / Chart bars are built
#   5. test_branches_loaded — 分支数据已加载 / Branch data loaded
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestEntrepreneurComeback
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

	# 每个场景应有 valuation 字段（柱状图用）/ Each scene should have valuation field
	for i in range(_scene.script_data.size()):
		var scene: Dictionary = _scene.script_data[i]
		assert_bool(scene.has("valuation")) \
			.override_failure_message("场景 %d 缺少 valuation 字段 / Scene %d missing 'valuation' field" % [i, i]) \
			.is_true()


# ============================================================================
# test_chart_bars_built — 验证柱状图已构建
# test_chart_bars_built — Verify chart bars are built
# ============================================================================
func test_chart_bars_built() -> void:
	# 柱状图柱子列表不应为空 / Chart bars list should not be empty
	assert_array(_scene.chart_bars) \
		.override_failure_message("柱状图为空 / Chart bars is empty") \
		.is_not_empty()

	# 应有 5 根柱子 / Should have 5 bars
	assert_int(_scene.chart_bars.size()) \
		.override_failure_message("柱子数不为 5 / Bar count not 5") \
		.is_equal(5)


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
		# 每个分支应有 3 个选项（投资A/B/拒绝）/ Each branch should have 3 options
		var options: Array = branch.get("options", [])
		assert_int(options.size()) \
			.override_failure_message("分支 %d 选项数不为 3 / Branch %d options not 3" % [i, i]) \
			.is_equal(3)
