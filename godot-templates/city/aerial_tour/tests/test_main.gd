class_name TestAerialTourMain extends GdUnitTestSuite
## 城市航拍主脚本测试 / Aerial tour main script tests
## 使用 GdUnit4 测试框架 / Uses GdUnit4 test framework
## 测试建筑生成和地标标记 / Tests building generation and landmark marking

# 测试用城市配置 / Test city configuration
const TEST_CITY_CONFIG: Dictionary = {
	"grid_size": 6,
	"spacing": 6.0,
	"min_height": 3.0,
	"max_height": 15.0,
	"road_width": 2.0,
	"road_interval": 3,
	"seed": 42,
	"building_colors": [
		Color(0.6, 0.6, 0.65),
		Color(0.5, 0.5, 0.55)
	]
}

# 测试用地标数据 / Test landmark data
const TEST_LANDMARKS: Array = [
	{"name": "中央塔 / Central Tower", "position": Vector3(0, 20, 0), "desc": "城市最高建筑 / Tallest building"},
	{"name": "广场 / Plaza", "position": Vector3(15, 0, 15), "desc": "城市中心广场 / Central plaza"},
	{"name": "体育馆 / Stadium", "position": Vector3(-15, 3, -10), "desc": "体育场馆 / Sports venue"}
]


## 测试建筑生成 / Test buildings generated
func test_buildings_generated() -> void:
	## 加载并实例化场景 / Load and instantiate scene
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 注入测试数据 / Inject test data
	main.set("city_config", TEST_CITY_CONFIG)

	## 添加到场景树（触发 _ready）/ Add to scene tree (triggers _ready)
	add_child(main)

	## 等待一帧确保 _ready 执行 / Wait a frame to ensure _ready runs
	await wait_seconds(0.1)

	## 验证建筑节点已生成 / Verify building nodes are generated
	var buildings_node: Node = main.get_node("Buildings")
	## 至少应该有一些建筑（减去道路和地面）/ Should have at least some buildings (minus roads and ground)
	assert_int(buildings_node.get_child_count()).is_greater(1)

	## 验证有地面节点 / Verify ground node exists
	var has_ground: bool = false
	var has_building: bool = false
	for child in buildings_node.get_children():
		if child.name == "Ground":
			has_ground = true
		if child is MeshInstance3D and child.get_meta("building", false):
			has_building = true

	assert_bool(has_ground).is_true()
	assert_bool(has_building).is_true()

	## 清理 / Cleanup
	main.queue_free()


## 测试地标标记 / Test landmarks marked
func test_landmarks_marked() -> void:
	## 加载并实例化场景 / Load and instantiate scene
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 注入测试数据 / Inject test data
	main.set("city_config", TEST_CITY_CONFIG)
	main.set("landmarks", TEST_LANDMARKS)

	## 添加到场景树 / Add to scene tree
	add_child(main)
	await wait_seconds(0.1)

	## 验证地标节点已生成 / Verify landmark nodes are generated
	var landmarks_node: Node = main.get_node("Landmarks")
	## 每个地标应生成一个 Label3D 和一个 MeshInstance3D / Each landmark generates a Label3D and a MeshInstance3D
	assert_int(landmarks_node.get_child_count()).is_equal(TEST_LANDMARKS.size() * 2)

	## 验证地标标签内容 / Verify landmark label content
	var label_count: int = 0
	var marker_count: int = 0
	for child in landmarks_node.get_children():
		if child is Label3D:
			label_count += 1
			## 验证标签有元数据 / Verify label has metadata
			assert_str(child.get_meta("landmark_name", "")).is_not_empty()
		elif child is MeshInstance3D:
			marker_count += 1

	assert_int(label_count).is_equal(TEST_LANDMARKS.size())
	assert_int(marker_count).is_equal(TEST_LANDMARKS.size())

	## 清理 / Cleanup
	main.queue_free()


## 测试默认城市配置 / Test default city configuration
func test_default_city_config() -> void:
	## 测试不提供配置时使用默认值 / Test using defaults when no config provided
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 不注入 city_config，使用默认值 / Don't inject city_config, use defaults
	add_child(main)
	await wait_seconds(0.1)

	## 验证建筑已生成 / Verify buildings are generated
	var buildings_node: Node = main.get_node("Buildings")
	assert_int(buildings_node.get_child_count()).is_greater(0)

	## 清理 / Cleanup
	main.queue_free()
