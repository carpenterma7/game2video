# ============================================================================
# test_main.gd — 产品展示 GdUnit4 测试
# test_main.gd — Product Showcase GdUnit4 Tests
# ============================================================================
# 测试内容 / Test contents:
#   1. test_product_loaded — 产品模型已加载 / Product model is loaded
#   2. test_selling_points_displayed — 卖点数据已设置 / Selling points data is set
#
# 运行方式 / How to run:
#   需安装 GdUnit4 插件 / Requires GdUnit4 addon installed
#   Godot 编辑器 → GdUnit 菜单 → 运行测试 / Editor → GdUnit menu → Run tests
# ============================================================================

class_name TestMain
extends GdUnitTestSuite

# === 测试场景引用 / Test Scene Reference ===
var _scene: Node3D = null


# ============================================================================
# before() — 每个测试前执行 / Execute before each test
# ============================================================================
func before_test() -> void:
	# 实例化主场景 / Instantiate main scene
	_scene = preload("res://scenes/main.tscn").instantiate()
	add_child(_scene)
	# 等待 _ready() 完成 / Wait for _ready() to complete
	await await_msec(300)


# ============================================================================
# after() — 每个测试后执行 / Execute after each test
# ============================================================================
func after_test() -> void:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null


# ============================================================================
# test_product_loaded — 验证产品模型已加载
# test_product_loaded — Verify product model is loaded
# ============================================================================
func test_product_loaded() -> void:
	# 产品节点不应为空 / Product node should not be null
	# 注：模板默认生成占位立方体，AI 填充后加载实际模型
	# Note: template generates placeholder cube; AI fills to load actual model
	assert_object(_scene.product_node) \
		.override_failure_message("产品节点未加载 / Product node not loaded") \
		.is_not_null()

	# 产品节点应为 ProductRoot 的子节点 / Product node should be child of ProductRoot
	var product_root: Node3D = _scene.product_root
	var has_child: bool = product_root.get_child_count() > 0
	assert_bool(has_child) \
		.override_failure_message("ProductRoot 无子节点 / ProductRoot has no children") \
		.is_true()


# ============================================================================
# test_selling_points_displayed — 验证卖点数据已设置
# test_selling_points_displayed — Verify selling points data is set
# ============================================================================
func test_selling_points_displayed() -> void:
	# 卖点列表不应为空 / Selling points list should not be empty
	assert_array(_scene.selling_points) \
		.override_failure_message("卖点列表为空 / Selling points list is empty") \
		.is_not_empty()

	# 每个卖点应包含 text 字段 / Each selling point should have text field
	for i in range(_scene.selling_points.size()):
		var sp: Dictionary = _scene.selling_points[i]
		assert_bool(sp.has("text")) \
			.override_failure_message("卖点 %d 缺少 text 字段 / Selling point %d missing 'text' field" % [i, i]) \
			.is_true()

	# 卖点文字标签应存在 / Selling point label should exist
	assert_object(_scene.selling_point_label) \
		.override_failure_message("卖点标签不存在 / Selling point label not found") \
		.is_not_null()
