# ============================================================================
# test_main.gd — 童话寓言 GdUnit4 测试
# test_main.gd — Fairytale Fable GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_animals_spawned — 动物角色已生成 / Animals are spawned
#   2. test_dialogue_displayed — 对话可显示 / Dialogue can be displayed
#   3. test_script_data_loaded — 寓言剧本已加载 / Fable script loaded
#   4. test_scenery_built — 童话场景已构建 / Scenery is built
#   5. test_branch_data_ready — 帮助/无视/绕路分支已就绪 / Branch data ready
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestFairytaleFable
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
# test_animals_spawned — 验证动物角色已生成
# test_animals_spawned — Verify animals are spawned
# ============================================================================
func test_animals_spawned() -> void:
	# Characters 节点应有子节点 / Characters node should have children
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("动物角色节点为空 / No animals spawned") \
		.is_greater(0)

	# characters_list 应有数据 / characters_list should have entries
	assert_array(_scene.characters_list) \
		.override_failure_message("动物列表为空 / characters_list is empty") \
		.is_not_empty()

	# 每个动物应有名称和物种元数据 / Each animal should have name & species metadata
	for i in range(_scene.characters_list.size()):
		var char_node: Node3D = _scene.characters_list[i]
		var char_name: String = char_node.get_meta("name", "")
		assert_str(char_name) \
			.override_failure_message("动物 %d 无名称 / Animal %d has no name" % [i, i]) \
			.is_not_empty()
		var species: String = char_node.get_meta("species", "")
		assert_str(species) \
			.override_failure_message("动物 %d 无物种 / Animal %d has no species" % [i, i]) \
			.is_not_empty()


# ============================================================================
# test_dialogue_displayed — 验证对话可显示
# test_dialogue_displayed — Verify dialogue can be displayed
# ============================================================================
func test_dialogue_displayed() -> void:
	# 测试显示对话 / Test showing dialogue
	var test_text: String = "你好呀！/ Hello there!"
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
# test_script_data_loaded — 验证寓言剧本已加载
# test_script_data_loaded — Verify fable script is loaded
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
# test_scenery_built — 验证童话场景已构建
# test_scenery_built — Verify scenery is built
# ============================================================================
func test_scenery_built() -> void:
	# Scenery 节点应有子节点（草地/树木/城堡/花瓣粒子）
	# Scenery node should have children (grass/trees/castle/petals)
	var scenery_count: int = _scene.scenery_node.get_child_count()
	assert_int(scenery_count) \
		.override_failure_message("童话场景为空 / Scenery is empty") \
		.is_greater(0)

	# 花瓣粒子节点应已创建 / Petals node should be created
	assert_object(_scene.petals_node) \
		.override_failure_message("花瓣粒子节点未创建 / Petals node not created") \
		.is_not_null()


# ============================================================================
# test_branch_data_ready — 验证帮助/无视/绕路分支已就绪
# test_branch_data_ready — Verify help/ignore/detour branch data is ready
# ============================================================================
func test_branch_data_ready() -> void:
	# 分支数据不应为空 / Branch data should not be empty
	assert_array(_scene.branches_data) \
		.override_failure_message("分支数据为空 / Branch data is empty") \
		.is_not_empty()

	# 应包含 choice_encounter 分支 / Should contain choice_encounter branch
	var branch: Dictionary = _scene._get_branch("choice_encounter")
	assert_bool(branch.is_empty()) \
		.override_failure_message("未找到 choice_encounter 分支 / choice_encounter branch not found") \
		.is_false()

	# 分支应有 3 个选项（帮助/无视/绕路）/ Branch should have 3 options
	var options: Array = branch.get("options", [])
	assert_int(options.size()) \
		.override_failure_message("分支选项数不为 3 / Branch option count is not 3") \
		.is_equal(3)
