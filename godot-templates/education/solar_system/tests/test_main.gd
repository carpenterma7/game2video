# ============================================================================
# test_main.gd — 太阳系模板 GdUnit4 测试 / Solar System template GdUnit4 tests
# 测试行星生成与摄像机动画 / Tests planet spawning and camera animation
# ============================================================================
extends GdUnitTestScene

# 测试场景路径 / Test scene path
const SCENE_PATH := "res://scenes/main.tscn"


# ============================================================================
# test_planets_spawned — 验证行星已创建 / Verify planets are created
# ============================================================================
func test_planets_spawned() -> void:
	# 加载主场景 / Load main scene
	var scene := load(SCENE_PATH).instantiate() as Node3D
	# 添加到场景树以触发 _ready() / Add to tree to trigger _ready()
	add_child_autofree(scene)

	# 等待一帧确保 _ready() 执行 / Wait a frame for _ready() to execute
	await get_tree().process_frame

	# 获取行星容器 / Get planets container
	var planets_container := scene.get_node("Planets") as Node

	# 断言行星容器存在 / Assert planets container exists
	assert(planets_container != null, "行星容器应存在 / Planets container should exist")

	# 断言至少有一个行星被创建 / Assert at least one planet is created
	# 注意：AI 填充 _spawn_planets() 后，此处应验证行星数量
	# Note: after AI fills _spawn_planets(), verify planet count here
	var child_count := planets_container.get_child_count()
	assert(child_count > 0, "应至少创建1个行星 / Should spawn at least 1 planet, got %d" % child_count)

	# 断言行星数量不超过约束 / Assert planet count within constraints
	assert(child_count <= 10, "行星数量不应超过10 / Planet count should not exceed 10, got %d" % child_count)


# ============================================================================
# test_camera_animation — 验证动画存在 / Verify animation exists
# ============================================================================
func test_camera_animation() -> void:
	# 加载主场景 / Load main scene
	var scene := load(SCENE_PATH).instantiate() as Node3D
	add_child_autofree(scene)

	await get_tree().process_frame

	# 获取动画播放器 / Get animation player
	var anim_player := scene.get_node("AnimationPlayer") as AnimationPlayer

	# 断言动画播放器存在 / Assert animation player exists
	assert(anim_player != null, "动画播放器应存在 / AnimationPlayer should exist")

	# 断言摄像机存在 / Assert camera exists
	var camera := scene.get_node("Camera3D") as Camera3D
	assert(camera != null, "摄像机应存在 / Camera3D should exist")

	# 注意：AI 填充 camera_path 后，可验证动画库中的动画列表
	# Note: after AI fills camera_path, verify animation list in library
	# var anim_list := anim_player.get_animation_list()
	# assert(anim_list.size() > 0, "应至少有一个动画 / Should have at least one animation")


# ============================================================================
# test_camera_position — 验证摄像机初始位置 / Verify camera initial position
# ============================================================================
func test_camera_position() -> void:
	var scene := load(SCENE_PATH).instantiate() as Node3D
	add_child_autofree(scene)

	await get_tree().process_frame

	var camera := scene.get_node("Camera3D") as Camera3D
	assert(camera != null, "摄像机应存在 / Camera3D should exist")

	# 验证摄像机在合理范围内 / Verify camera is within reasonable range
	var pos := camera.global_position
	assert(pos.length() > 0.0, "摄像机不应在原点 / Camera should not be at origin")
