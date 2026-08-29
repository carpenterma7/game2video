# ============================================================================
# test_main.gd — 恐怖氛围 GdUnit4 测试
# test_main.gd — Horror Atmosphere GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_characters_spawned — 角色已生成 / Characters are spawned
#   2. test_scare_points_spawned — 惊吓点已生成 / Scare points are spawned
#   3. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   4. test_script_data_loaded — 剧本数据已加载 / Script data is loaded
#   5. test_reveal_text_set — 真相揭示文本已设置 / Reveal text is set
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestHorrorAtmosphere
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

	# 每个角色应有名称和角色类型元数据 / Each character should have name & role metadata
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		var char_name: String = char_node.get_meta("name", "")
		assert_str(char_name) \
			.override_failure_message("角色 %d 无名称 / Character %d has no name" % [i, i]) \
			.is_not_empty()
		var role: String = char_node.get_meta("role", "")
		assert_str(role) \
			.override_failure_message("角色 %d 无角色类型 / Character %d has no role" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_scare_points_spawned — 验证惊吓点已生成
# test_scare_points_spawned — Verify scare points are spawned
# ============================================================================
func test_scare_points_spawned() -> void:
	# ScarePoints 节点应有子节点 / ScarePoints node should have children
	var scare_count: int = _scene.scare_points_node.get_child_count()
	assert_int(scare_count) \
		.override_failure_message("惊吓点节点为空 / No scare points spawned") \
		.is_greater(0)

	# scare_points_list 应有数据 / scare_points_list should have entries
	assert_array(_scene.scare_points_list) \
		.override_failure_message("惊吓点列表为空 / scare_points_list is empty") \
		.is_not_empty()

	# 每个惊吓点应有名称和惊吓类型 / Each scare point should have name and scare type
	for i in range(_scene.scare_points_list.size()):
		var scare_node: Node3D = _scene.scare_points_list[i]
		var scare_name: String = scare_node.get_meta("name", "")
		assert_str(scare_name) \
			.override_failure_message("惊吓点 %d 无名称 / Scare point %d has no name" % [i, i]) \
			.is_not_empty()
		var scare_type: String = scare_node.get_meta("scare_type", "")
		assert_str(scare_type) \
			.override_failure_message("惊吓点 %d 无类型 / Scare point %d has no scare_type" % [i, i]) \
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
# test_reveal_text_set — 验证真相揭示文本已设置
# test_reveal_text_set — Verify reveal text is set
# ============================================================================
func test_reveal_text_set() -> void:
	# 真相揭示文本不应为空 / Reveal text should not be empty
	assert_str(_scene.reveal_text) \
		.override_failure_message("真相揭示文本为空 / Reveal text is empty") \
		.is_not_empty()

	# 闹鬼地点描述不应为空 / Haunted place description should not be empty
	assert_str(_scene.haunted_place_desc) \
		.override_failure_message("闹鬼地点描述为空 / Haunted place description is empty") \
		.is_not_empty()

	# 主角设定描述不应为空 / Protagonist description should not be empty
	assert_str(_scene.protagonist_desc) \
		.override_failure_message("主角设定为空 / Protagonist description is empty") \
		.is_not_empty()
