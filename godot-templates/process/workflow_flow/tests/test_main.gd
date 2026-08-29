# ============================================================================
# test_main.gd — 流程图动效 GdUnit4 测试 / Workflow Flow GdUnit4 tests
# 测试：节点已创建 / 连线有效
# Tests: nodes created / connections valid
# ============================================================================
#
# 运行方式 / Run with:
#   gdunit4-cli -s res://tests/test_main.gd
# ============================================================================

extends GdUnitTestSuite

# 主场景路径 / Main scene path
const MAIN_SCENE := "res://scenes/main.tscn"


# ============================================================================
# test_nodes_created — 流程节点已创建且含标签 / Flow nodes created with labels
# ============================================================================
func test_nodes_created() -> void:
	# 实例化主场景 / Instantiate main scene
	var scene: Node3D = load(MAIN_SCENE).instantiate()
	add_child(scene)
	auto_free(scene)
	# 等待 _ready 完成（含流程图构建）/ Wait for _ready (incl. flowchart build)
	await get_tree().process_frame

	# 验证流程节点容器有子节点 / Assert flow nodes container has children
	assert_int(scene.flow_nodes.get_child_count()).is_greater_equal(1)
	# 验证每个节点都有对应实例 / Assert each node has an instance
	var node_ids: Array = scene._all_node_ids()
	assert_int(node_ids.size()).is_greater_equal(1)
	for node_id in node_ids:
		assert_bool(scene._node_instances.has(node_id)).is_true()
	# 验证节点数不超过约束 / Assert node count within constraint
	assert_int(node_ids.size()).is_less_equal(20)


# ============================================================================
# test_connections_valid — 连线引用的节点均存在 / Connections reference valid nodes
# ============================================================================
func test_connections_valid() -> void:
	# 实例化主场景 / Instantiate main scene
	var scene: Node3D = load(MAIN_SCENE).instantiate()
	add_child(scene)
	auto_free(scene)
	# 等待 _ready 完成 / Wait for _ready to complete
	await get_tree().process_frame

	# 收集所有节点 id / Collect all node ids
	var node_ids: Array = scene._all_node_ids()
	# 验证每条连线的 from/to 都引用存在的节点 / Assert each connection references existing nodes
	for conn in scene.connections:
		# conn 为字典 {from, to} / conn is a dict {from, to}
		var from_id: String = conn.get("from", "")
		var to_id: String = conn.get("to", "")
		assert_bool(node_ids.has(from_id)).is_true() \
			.push_error("连线 from 节点不存在 / Connection 'from' node not found: " + from_id)
		assert_bool(node_ids.has(to_id)).is_true() \
			.push_error("连线 to 节点不存在 / Connection 'to' node not found: " + to_id)
