# ============================================================================
# test_main.gd — 治愈系日常 GdUnit4 测试
# test_main.gd — Healing Daily GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_character_spawned — 主角已生成 / Protagonist is spawned
#   2. test_daily_scenes_loaded — 日常场景已加载 / Daily scenes are loaded
#   3. test_narration_loaded — 旁白已加载 / Narration is loaded
#   4. test_mood_items_loaded — 情绪元素已加载 / Mood items are loaded
# ============================================================================

class_name TestHealingDaily
extends GdUnitTestSuite

# === 测试场景引用 / Test Scene Reference ===
var _scene: Node3D = null


# ============================================================================
# before_test() — 每个测试前执行 / Execute before each test
# ============================================================================
func before_test() -> void:
	_scene = preload("res://scenes/main.tscn").instantiate()
	add_child(_scene)
	await await_msec(300)


# ============================================================================
# after_test() — 每个测试后执行 / Execute after each test
# ============================================================================
func after_test() -> void:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null


# ============================================================================
# test_character_spawned — 验证主角已生成
# ============================================================================
func test_character_spawned() -> void:
	# 主角节点不应为空 / Protagonist node should not be null
	assert_object(_scene.character_node) \
		.override_failure_message("主角节点为空 / Protagonist node is null") \
		.is_not_null()

	# Characters 节点应有 1 个子节点 / Characters node should have 1 child
	var char_count: int = _scene.characters_node.get_child_count()
	assert_int(char_count) \
		.override_failure_message("角色数量不为1 / Character count is not 1") \
		.is_equal(1)


# ============================================================================
# test_daily_scenes_loaded — 验证日常场景已加载
# ============================================================================
func test_daily_scenes_loaded() -> void:
	assert_array(_scene.daily_scenes_data) \
		.override_failure_message("日常场景数据为空 / Daily scenes data is empty") \
		.is_not_empty()

	# 每个场景应有 name 和 camera 字段 / Each scene should have name and camera
	for i in range(_scene.daily_scenes_data.size()):
		var scene: Dictionary = _scene.daily_scenes_data[i]
		assert_bool(scene.has("name")) \
			.override_failure_message("场景 %d 缺少 name 字段 / Scene %d missing 'name'" % [i, i]) \
			.is_true()
		assert_bool(scene.has("camera")) \
			.override_failure_message("场景 %d 缺少 camera 字段 / Scene %d missing 'camera'" % [i, i]) \
			.is_true()


# ============================================================================
# test_narration_loaded — 验证旁白已加载
# ============================================================================
func test_narration_loaded() -> void:
	assert_array(_scene.narration_data) \
		.override_failure_message("旁白数据为空 / Narration data is empty") \
		.is_not_empty()

	# 旁白数量应与场景数量一致 / Narration count should match scene count
	assert_int(_scene.narration_data.size()) \
		.override_failure_message("旁白数量与场景数量不匹配 / Narration count doesn't match scene count") \
		.is_equal(_scene.daily_scenes_data.size())


# ============================================================================
# test_mood_items_loaded — 验证情绪元素已加载
# ============================================================================
func test_mood_items_loaded() -> void:
	assert_array(_scene.mood_items_data) \
		.override_failure_message("情绪元素数据为空 / Mood items data is empty") \
		.is_not_empty()

	# 每个情绪元素应有 type 字段 / Each mood item should have type field
	for i in range(_scene.mood_items_data.size()):
		var item: Dictionary = _scene.mood_items_data[i]
		assert_bool(item.has("type")) \
			.override_failure_message("情绪元素 %d 缺少 type 字段 / Mood item %d missing 'type'" % [i, i]) \
			.is_true()
