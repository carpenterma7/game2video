class_name TestEcosystemMain extends GdUnitTestSuite
## 生态系统主脚本测试 / Ecosystem main script tests
## 使用 GdUnit4 测试框架 / Uses GdUnit4 test framework
## 测试生物生成和食物链有效性 / Tests creature spawning and food chain validity

# 测试用生物数据 / Test creature data
const TEST_CREATURES: Array = [
	{"name": "Grass", "model": "plane", "level": 1, "position": Vector3(0, 0, 0), "desc": "生产者 / Producer"},
	{"name": "Rabbit", "model": "box", "level": 2, "position": Vector3(3, 0, 2), "desc": "初级消费者 / Primary consumer"},
	{"name": "Fox", "model": "box", "level": 3, "position": Vector3(-2, 0, -3), "desc": "次级消费者 / Secondary consumer"}
]

# 测试用食物链数据 / Test food chain data
const TEST_FOOD_CHAIN: Array = [
	{"predator": "Rabbit", "prey": "Grass"},
	{"predator": "Fox", "prey": "Rabbit"}
]


## 测试生物生成 / Test creatures spawned
func test_creatures_spawned() -> void:
	## 加载并实例化场景 / Load and instantiate scene
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 注入测试数据 / Inject test data
	main.set("creatures", TEST_CREATURES)

	## 添加到场景树（触发 _ready）/ Add to scene tree (triggers _ready)
	add_child(main)

	## 等待一帧确保 _ready 执行 / Wait a frame to ensure _ready runs
	await wait_seconds(0.1)

	## 验证生物节点已生成 / Verify creature nodes are spawned
	var creatures_node: Node = main.get_node("Creatures")
	assert_int(creatures_node.get_child_count()).is_equal(TEST_CREATURES.size())

	## 验证每个生物有正确的名称 / Verify each creature has correct name
	for i in range(TEST_CREATURES.size()):
		var creature: Node3D = creatures_node.get_child(i)
		assert_str(creature.name).is_equal(TEST_CREATURES[i]["name"])

	## 验证生物元数据 / Verify creature metadata
	var grass: Node3D = creatures_node.get_node("Grass")
	assert_int(grass.get_meta("food_chain_level")).is_equal(1)
	assert_str(grass.get_meta("description")).is_equal("生产者 / Producer")

	## 清理 / Cleanup
	main.queue_free()


## 测试食物链有效性 / Test food chain validity
func test_food_chain_valid() -> void:
	## 加载并实例化场景 / Load and instantiate scene
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 注入测试数据 / Inject test data
	main.set("creatures", TEST_CREATURES)
	main.set("food_chain", TEST_FOOD_CHAIN)

	## 添加到场景树 / Add to scene tree
	add_child(main)
	await wait_seconds(0.1)

	## 验证食物链关系已建立 / Verify food chain relationships are established
	var rabbit: Node3D = main.get_node("Creatures/Rabbit")
	var rabbit_preys: Array = rabbit.get_meta("preys", [])
	assert_array(rabbit_preys).contains(["Grass"])

	var fox: Node3D = main.get_node("Creatures/Fox")
	var fox_preys: Array = fox.get_meta("preys", [])
	assert_array(fox_preys).contains(["Rabbit"])

	## 验证生产者没有猎物 / Verify producers have no preys
	var grass: Node3D = main.get_node("Creatures/Grass")
	var grass_preys: Array = grass.get_meta("preys", [])
	assert_array(grass_preys).is_empty()

	## 验证 get_creature_info 方法 / Verify get_creature_info method
	var info: Dictionary = main.get_creature_info("Fox")
	assert_str(info["name"]).is_equal("Fox")
	assert_int(info["level"]).is_equal(3)
	assert_array(info["preys"]).contains(["Rabbit"])

	## 清理 / Cleanup
	main.queue_free()


## 测试场景参数应用 / Test scene parameters applied
func test_scene_params_applied() -> void:
	## 测试场景参数正确应用到光照 / Test scene parameters applied to lighting
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()

	## 注入测试参数 / Inject test parameters
	main.set("scene_params", {
		"light_energy": 2.5,
		"light_color": Color(1, 0.5, 0.3)
	})

	add_child(main)
	await wait_seconds(0.1)

	## 验证光照参数 / Verify lighting parameters
	var light: DirectionalLight3D = main.get_node("DirectionalLight3D")
	assert_float(light.light_energy).is_equal_approx(2.5, 0.01)
	assert_color(light.light_color).is_equal(Color(1, 0.5, 0.3))

	## 清理 / Cleanup
	main.queue_free()
