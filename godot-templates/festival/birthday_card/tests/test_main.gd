# ============================================================================
# test_main.gd — 生日贺卡 GdUnit4 测试 / Birthday Card GdUnit4 tests
# 测试：蛋糕存在 / 祝福文字显示
# Tests: cake present / blessing displayed
# ============================================================================
#
# 运行方式 / Run with:
#   gdunit4-cli -s res://tests/test_main.gd
# ============================================================================

extends GdUnitTestSuite

# 主场景路径 / Main scene path
const MAIN_SCENE := "res://scenes/main.tscn"


# ============================================================================
# test_cake_present — 蛋糕节点存在且含子节点 / Cake node exists and has children
# ============================================================================
func test_cake_present() -> void:
	# 实例化主场景 / Instantiate main scene
	var scene: Node3D = load(MAIN_SCENE).instantiate()
	add_child(scene)
	auto_free(scene)
	# 等待 _ready 完成 / Wait for _ready to complete
	await get_tree().process_frame

	# 验证蛋糕节点存在 / Assert cake node exists
	assert_that(scene.cake).is_not_null()
	# 验证蜡烛容器存在 / Assert candles container exists
	assert_that(scene.candles).is_not_null()
	# 验证蛋糕至少有一个子节点（主体/蜡烛）/ Assert cake has children (body/candles)
	assert_int(scene.cake.get_child_count()).is_greater_equal(1)
	# 验证蜡烛数量大于0 / Assert candle count > 0
	assert_int(scene.candles.get_child_count()).is_greater_equal(1)


# ============================================================================
# test_blessing_displayed — 祝福文字可显示 / Blessing text can be displayed
# ============================================================================
func test_blessing_displayed() -> void:
	# 实例化主场景 / Instantiate main scene
	var scene: Node3D = load(MAIN_SCENE).instantiate()
	add_child(scene)
	auto_free(scene)
	# 等待 _ready 完成 / Wait for _ready to complete
	await get_tree().process_frame

	# 初始祝福文字应隐藏 / Blessing text should be hidden initially
	assert_bool(scene.blessing_label.visible).is_false()

	# 调用显示祝福 / Call show blessing
	scene._show_blessing()
	# 等待淡入动画一帧 / Wait one frame for fade-in
	await get_tree().process_frame

	# 验证祝福文字可见 / Assert blessing text is visible
	assert_bool(scene.blessing_label.visible).is_true()
	# 验证祝福文字非空 / Assert blessing text is not empty
	assert_str(scene.blessing_label.text).is_not_empty()
	# 验证文字包含寿星名字占位 / Assert text contains recipient placeholder
	assert_str(scene.blessing_label.text).contains("Dear")
