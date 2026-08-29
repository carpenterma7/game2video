# ============================================================================
# test_main.gd — 悬疑反转 GdUnit4 测试
# test_main.gd — Suspense Twist GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_characters_spawned — 角色已生成 / Characters are spawned
#   2. test_clues_spawned — 线索已生成 / Clues are spawned
#   3. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   4. test_script_data_loaded — 剧本数据已加载 / Script data is loaded
#   5. test_twist_text_set — 反转文本已设置 / Twist text is set
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestSuspenseTwist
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

	# 每个角色应有名称和身份元数据 / Each character should have name & identity metadata
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		var char_name: String = char_node.get_meta("name", "")
		assert_str(char_name) \
			.override_failure_message("角色 %d 无名称 / Character %d has no name" % [i, i]) \
			.is_not_empty()
		var surface_id: String = char_node.get_meta("surface_identity", "")
		assert_str(surface_id) \
			.override_failure_message("角色 %d 无表面身份 / Character %d has no surface identity" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_clues_spawned — 验证线索已生成
# test_clues_spawned — Verify clues are spawned
# ============================================================================
func test_clues_spawned() -> void:
	# Clues 节点应有子节点 / Clues node should have children
	var clue_count: int = _scene.clues_node.get_child_count()
	assert_int(clue_count) \
		.override_failure_message("线索节点为空 / No clues spawned") \
		.is_greater(0)

	# clues_list 应有数据 / clues_list should have entries
	assert_array(_scene.clues_list) \
		.override_failure_message("线索列表为空 / clues_list is empty") \
		.is_not_empty()

	# 每个线索应有名称和描述 / Each clue should have name and description
	for i in range(_scene.clues_list.size()):
		var clue_node: Node3D = _scene.clues_list[i]
		var clue_name: String = clue_node.get_meta("name", "")
		assert_str(clue_name) \
			.override_failure_message("线索 %d 无名称 / Clue %d has no name" % [i, i]) \
			.is_not_empty()
		var clue_desc: String = clue_node.get_meta("description", "")
		assert_str(clue_desc) \
			.override_failure_message("线索 %d 无描述 / Clue %d has no description" % [i, i]) \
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
# test_twist_text_set — 验证反转文本已设置
# test_twist_text_set — Verify twist text is set
# ============================================================================
func test_twist_text_set() -> void:
	# 反转真相文本不应为空 / Twist text should not be empty
	assert_str(_scene.twist_text) \
		.override_failure_message("反转文本为空 / Twist text is empty") \
		.is_not_empty()

	# 误导信息文本不应为空 / Red herring text should not be empty
	assert_str(_scene.red_herring_text) \
		.override_failure_message("误导信息为空 / Red herring text is empty") \
		.is_not_empty()
