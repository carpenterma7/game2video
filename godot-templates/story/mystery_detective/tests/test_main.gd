# ============================================================================
# test_main.gd — 侦探推理 GdUnit4 测试
# test_main.gd — Mystery Detective GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_characters_spawned — 角色（侦探+嫌疑人）已生成 / Characters spawned
#   2. test_evidence_spawned — 证据已生成 / Evidence spawned
#   3. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   4. test_script_data_loaded — 剧本数据已加载 / Script data loaded
#   5. test_truth_text_set — 真相文本已设置 / Truth text set
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestMysteryDetective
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
	# Characters 节点应有子节点（侦探+嫌疑人）/ Characters node should have children
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("角色节点为空 / No characters spawned") \
		.is_greater(1)

	# characters_list 应有数据 / characters_list should have entries
	assert_array(_scene.characters_list) \
		.override_failure_message("角色列表为空 / characters_list is empty") \
		.is_not_empty()

	# 第一个角色应为侦探 / First character should be detective
	var first_char: Node3D = _scene.characters_list[0]
	var role: String = first_char.get_meta("role", "")
	assert_str(role) \
		.override_failure_message("第一个角色不是侦探 / First character is not detective") \
		.is_equal("detective")

	# 至少有一个嫌疑人 / At least one suspect
	var has_suspect: bool = false
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		if char_node.get_meta("role", "") == "suspect":
			has_suspect = true
			break
	assert_bool(has_suspect) \
		.override_failure_message("没有嫌疑人 / No suspects found") \
		.is_true()


# ============================================================================
# test_evidence_spawned — 验证证据已生成
# test_evidence_spawned — Verify evidence are spawned
# ============================================================================
func test_evidence_spawned() -> void:
	# Evidence 节点应有子节点 / Evidence node should have children
	var ev_count: int = _scene.evidence_node.get_child_count()
	assert_int(ev_count) \
		.override_failure_message("证据节点为空 / No evidence spawned") \
		.is_greater(0)

	# evidence_list 应有数据 / evidence_list should have entries
	assert_array(_scene.evidence_list) \
		.override_failure_message("证据列表为空 / evidence_list is empty") \
		.is_not_empty()

	# 每个证据应有名称和描述 / Each evidence should have name and description
	for i in range(_scene.evidence_list.size()):
		var ev_node: Node3D = _scene.evidence_list[i]
		var ev_name: String = ev_node.get_meta("name", "")
		assert_str(ev_name) \
			.override_failure_message("证据 %d 无名称 / Evidence %d has no name" % [i, i]) \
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


# ============================================================================
# test_truth_text_set — 验证真相文本已设置
# test_truth_text_set — Verify truth text is set
# ============================================================================
func test_truth_text_set() -> void:
	# 真相推理文本不应为空 / Truth text should not be empty
	assert_str(_scene.truth_text) \
		.override_failure_message("真相文本为空 / Truth text is empty") \
		.is_not_empty()

	# 侦探描述不应为空 / Detective description should not be empty
	assert_str(_scene.detective_desc) \
		.override_failure_message("侦探描述为空 / Detective description is empty") \
		.is_not_empty()

	# 案发现场描述不应为空 / Crime scene description should not be empty
	assert_str(_scene.crime_scene_desc) \
		.override_failure_message("案发现场描述为空 / Crime scene description is empty") \
		.is_not_empty()
