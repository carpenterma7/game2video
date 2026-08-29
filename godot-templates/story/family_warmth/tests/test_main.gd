# ============================================================================
# test_main.gd — 亲情温暖 GdUnit4 测试
# test_main.gd — Family Warmth GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_family_members_spawned — 家庭成员已生成 / Family members are spawned
#   2. test_memory_scenes_loaded — 回忆场景已加载 / Memory scenes are loaded
#   3. test_twist_configured — 情感反转已配置 / Twist is configured
#   4. test_emotion_lines_loaded — 情感台词已加载 / Emotion lines are loaded
# ============================================================================

class_name TestFamilyWarmth
extends GdUnitTestSuite

var _scene: Node3D = null


func before_test() -> void:
	_scene = preload("res://scenes/main.tscn").instantiate()
	add_child(_scene)
	await await_msec(300)


func after_test() -> void:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null


# ============================================================================
# test_family_members_spawned — 验证家庭成员已生成
# ============================================================================
func test_family_members_spawned() -> void:
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("家庭成员为空 / No family members spawned") \
		.is_greater(0)

	assert_array(_scene.characters_list) \
		.override_failure_message("家庭成员列表为空 / characters_list is empty") \
		.is_not_empty()

	# 亲情温暖模板最多 4 个家庭成员 / Max 4 family members
	assert_int(_scene.characters_list.size()) \
		.override_failure_message("家庭成员超过4个 / More than 4 family members") \
		.is_less_equal(4)


# ============================================================================
# test_memory_scenes_loaded — 验证回忆场景已加载
# ============================================================================
func test_memory_scenes_loaded() -> void:
	assert_array(_scene.memory_scenes_data) \
		.override_failure_message("回忆场景数据为空 / Memory scenes data is empty") \
		.is_not_empty()

	for i in range(_scene.memory_scenes_data.size()):
		var scene: Dictionary = _scene.memory_scenes_data[i]
		assert_bool(scene.has("name")) \
			.override_failure_message("场景 %d 缺少 name 字段 / Scene %d missing 'name'" % [i, i]) \
			.is_true()
		assert_bool(scene.has("dialogue")) \
			.override_failure_message("场景 %d 缺少 dialogue 字段 / Scene %d missing 'dialogue'" % [i, i]) \
			.is_true()


# ============================================================================
# test_twist_configured — 验证情感反转已配置
# ============================================================================
func test_twist_configured() -> void:
	assert_dict(_scene.twist_data) \
		.override_failure_message("反转数据为空 / Twist data is empty") \
		.is_not_empty()

	assert_bool(_scene.twist_data.has("scene_name")) \
		.override_failure_message("反转缺少 scene_name 字段 / Twist missing 'scene_name'") \
		.is_true()
	assert_bool(_scene.twist_data.has("reveal_text")) \
		.override_failure_message("反转缺少 reveal_text 字段 / Twist missing 'reveal_text'") \
		.is_true()


# ============================================================================
# test_emotion_lines_loaded — 验证情感台词已加载
# ============================================================================
func test_emotion_lines_loaded() -> void:
	assert_array(_scene.emotion_lines_data) \
		.override_failure_message("情感台词数据为空 / Emotion lines data is empty") \
		.is_not_empty()

	for i in range(_scene.emotion_lines_data.size()):
		var line: Dictionary = _scene.emotion_lines_data[i]
		assert_bool(line.has("text")) \
			.override_failure_message("台词 %d 缺少 text 字段 / Line %d missing 'text'" % [i, i]) \
			.is_true()
		assert_bool(line.has("speaker")) \
			.override_failure_message("台词 %d 缺少 speaker 字段 / Line %d missing 'speaker'" % [i, i]) \
			.is_true()
