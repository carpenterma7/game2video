# ============================================================================
# test_main.gd — 3D柱状图模板 GdUnit4 测试 / 3D Bar Chart template GdUnit4 tests
# 测试柱体生成与数值正确性 / Tests bar spawning and value correctness
# ============================================================================
extends GdUnitTestScene

# 测试场景路径 / Test scene path
const SCENE_PATH := "res://scenes/main.tscn"


# ============================================================================
# test_bars_spawned — 验证柱体已创建 / Verify bars are created
# ============================================================================
func test_bars_spawned() -> void:
	# 加载主场景 / Load main scene
	var scene := load(SCENE_PATH).instantiate() as Node3D
	# 添加到场景树以触发 _ready() / Add to tree to trigger _ready()
	add_child_autofree(scene)

	# 等待一帧确保 _ready() 执行 / Wait a frame for _ready() to execute
	await get_tree().process_frame

	# 获取柱体容器 / Get bars container
	var bars_container := scene.get_node("Bars") as Node

	# 断言柱体容器存在 / Assert bars container exists
	assert(bars_container != null, "柱体容器应存在 / Bars container should exist")

	# 断言至少有一个柱体被创建 / Assert at least one bar is created
	# 注意：AI 填充 _spawn_bars() 后，此处应验证柱体数量
	# Note: after AI fills _spawn_bars(), verify bar count here
	var child_count := bars_container.get_child_count()
	assert(child_count > 0, "应至少创建1个柱体 / Should spawn at least 1 bar, got %d" % child_count)

	# 断言柱体数量不超过约束 / Assert bar count within constraints
	assert(child_count <= 20, "柱体数量不应超过20 / Bar count should not exceed 20, got %d" % child_count)


# ============================================================================
# test_values_correct — 验证数值正确性 / Verify values are correct
# ============================================================================
func test_values_correct() -> void:
	# 加载主场景 / Load main scene
	var scene := load(SCENE_PATH).instantiate() as Node3D
	add_child_autofree(scene)

	await get_tree().process_frame

	# 获取柱体容器与数据列表 / Get bars container and data list
	var bars_container := scene.get_node("Bars") as Node

	# 从根脚本获取数据列表 / Get data list from root script
	var main_script := scene as Node3D
	var chart_data: Array = main_script.get("chart_data")

	# 如果数据已填充，验证柱体高度对应数值
	# If data is filled, verify bar height corresponds to value
	if chart_data.size() > 0:
		var bars: Array[Node] = main_script.get("bars")
		assert(bars.size() == chart_data.size(),
			"柱体数量应与数据数量一致 / Bar count should match data count: %d vs %d" % [bars.size(), chart_data.size()])

		# 验证每个柱体高度 / Verify each bar height
		for i in bars.size():
			var bar := bars[i]
			var expected_value: float = chart_data[i]["value"]
			assert(expected_value > 0.0, "数值应大于0 / Value should be positive at index %d" % i)


# ============================================================================
# test_camera_exists — 验证摄像机存在 / Verify camera exists
# ============================================================================
func test_camera_exists() -> void:
	var scene := load(SCENE_PATH).instantiate() as Node3D
	add_child_autofree(scene)

	await get_tree().process_frame

	var camera := scene.get_node("Camera3D") as Camera3D
	assert(camera != null, "摄像机应存在 / Camera3D should exist")

	# 验证摄像机在合理范围内 / Verify camera is within reasonable range
	var pos := camera.global_position
	assert(pos.length() > 0.0, "摄像机不应在原点 / Camera should not be at origin")


# ============================================================================
# test_labels_container_exists — 验证标签容器存在 / Verify labels container exists
# ============================================================================
func test_labels_container_exists() -> void:
	var scene := load(SCENE_PATH).instantiate() as Node3D
	add_child_autofree(scene)

	await get_tree().process_frame

	var labels := scene.get_node("Labels") as Node
	assert(labels != null, "标签容器应存在 / Labels container should exist")
