# ============================================================================
# main.gd — 流程图动效根脚本 / Workflow Flow root script
# 双输出骨架：构建流程图 → 视频模式依次高亮 / 游戏模式点击查看
# Dual-output skeleton: build flowchart → video mode sequential highlight / game mode click to view
# ============================================================================

extends Node3D

# --- 节点引用 / Node references ---
# 流程节点容器 / Flow nodes container
@onready var flow_nodes: Node = $FlowNodes
# 连线容器 / Connections container
@onready var connections_node: Node = $Connections
# 旁白文字 / Narration label
@onready var narration_label: Label3D = $NarrationLabel
# 节点详情文字 / Node detail label
@onready var detail_label: Label3D = $DetailLabel
# 动画播放器 / Animation player
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# --- 节点方块网格（预加载）/ Node box mesh (preload) ---
var _node_mesh: BoxMesh

# --- 配置（AI 可覆盖）/ Config (AI overridable) ---

# AI_FILL: nodes - 流程节点（名称/描述/图标）/ Flow nodes (name/desc/icon)
# BLOCK: nodes - 节点定义可整体替换 / Node definitions replaceable
var nodes: Array = [
	{"id": "start", "name": "开始 / Start", "desc": "流程起点 / Process start", "color": Color(0.3, 0.7, 0.4)},
	{"id": "step1", "name": "步骤1 / Step 1", "desc": "第一步：准备 / Step 1: prepare"},
	{"id": "step2", "name": "步骤2 / Step 2", "desc": "第二步：执行 / Step 2: execute"},
	{"id": "end", "name": "结束 / End", "desc": "流程终点 / Process end", "color": Color(0.8, 0.3, 0.3)}
]

# AI_FILL: connections - 连线关系（源节点/目标节点）/ Connections (from/to)
# BLOCK: connections - 连线定义可整体替换 / Connection definitions replaceable
var connections: Array = [
	{"from": "start", "to": "step1"},
	{"from": "step1", "to": "step2"},
	{"from": "step2", "to": "end"}
]

# AI_FILL: layout - 布局参数（方向/间距）/ Layout parameters (direction/spacing)
# BLOCK: layout - 布局参数可整体替换 / Layout parameters replaceable
var layout: Dictionary = {
	"direction": "horizontal",
	"spacing": 3.0,
	"start_pos": Vector3(-4.5, 0, 0)
}

# --- 运行时数据 / Runtime data ---
# 节点实例字典 {id: MeshInstance3D} / Node instance dict
var _node_instances: Dictionary = {}
# 节点位置字典 {id: Vector3} / Node position dict
var _node_positions: Dictionary = {}
# 节点标签字典 {id: Label3D} / Node label dict
var _node_labels: Dictionary = {}
# 连线实例列表 / Connection instance list
var _connection_instances: Array = []
# 视频编排器与游戏逻辑器 / Cinematic & gameplay controllers
var _cinematic: Node
var _gameplay: Node


# ============================================================================
# _ready — 入口：构建流程图并按模式分支 / Entry: build flowchart and branch by mode
# ============================================================================
func _ready() -> void:
	# 预加载节点网格 / Preload node mesh
	_node_mesh = BoxMesh.new()
	_node_mesh.size = Vector3(1.6, 0.9, 0.9)
	# 构建流程图 / Build flowchart
	_create_flowchart()
	# 双输出分支 / Dual-output branch
	if Engine.is_in_movie_maker_mode():
		# 视频模式：依次高亮 + 旁白 / Video mode: sequential highlight + narration
		_run_cinematic()
	else:
		# 游戏模式：点击查看详情 / Game mode: click to view details
		_enable_gameplay()


# ============================================================================
# _create_flowchart — 创建流程图（节点 + 连线）/ Create flowchart (nodes + connections)
# ============================================================================
func _create_flowchart() -> void:
	# 布局并创建节点 / Layout and create nodes
	_layout_nodes()
	# 创建连线 / Create connections
	_create_connections()
	# 隐藏文字标签 / Hide text labels
	narration_label.visible = false
	detail_label.visible = false


# ============================================================================
# _layout_nodes — 布局节点 / Layout nodes
# ============================================================================
func _layout_nodes() -> void:
	# BLOCK: nodes - 节点创建逻辑可整体替换 / Node creation logic replaceable
	# BLOCK: layout - 布局算法可整体替换 / Layout algorithm replaceable
	# AI_FILL: nodes - 流程节点数据 / Flow nodes data
	# AI_FILL: layout - 布局参数 / Layout parameters
	var start_pos: Vector3 = layout.get("start_pos", Vector3.ZERO)
	var spacing: float = layout.get("spacing", 3.0)
	var direction: String = layout.get("direction", "horizontal")

	for i in range(nodes.size()):
		var node_data: Dictionary = nodes[i]
		var node_id: String = node_data.get("id", str(i))
		# 创建节点方块 / Create node box
		var node_inst := MeshInstance3D.new()
		node_inst.mesh = _node_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = node_data.get("color", Color(0.3, 0.6, 0.9))
		node_inst.material_override = mat
		# 计算位置 / Compute position
		var pos: Vector3
		if direction == "horizontal":
			pos = start_pos + Vector3(i * spacing, 0, 0)
		else:
			pos = start_pos + Vector3(0, 0, i * spacing)
		node_inst.position = pos
		node_inst.name = "Node_" + node_id
		flow_nodes.add_child(node_inst)
		_node_instances[node_id] = node_inst
		_node_positions[node_id] = pos
		# 创建节点标签 / Create node label
		var label := Label3D.new()
		label.text = node_data.get("name", node_id)
		label.position = pos + Vector3(0, 0.9, 0)
		label.font_size = 48
		label.outline_size = 10
		label.outline_modulate = Color(0, 0, 0, 1)
		label.pixel_size = 0.012
		label.billboard = 1
		label.no_depth_test = true
		flow_nodes.add_child(label)
		_node_labels[node_id] = label


# ============================================================================
# _create_connections — 创建连线 / Create connections
# ============================================================================
func _create_connections() -> void:
	# BLOCK: connections - 连线创建逻辑可整体替换 / Connection creation logic replaceable
	# AI_FILL: connections - 连线关系数据 / Connections data
	for conn in connections:
		var from_id: String = conn.get("from", "")
		var to_id: String = conn.get("to", "")
		if not _node_positions.has(from_id) or not _node_positions.has(to_id):
			continue
		var from_pos: Vector3 = _node_positions[from_id]
		var to_pos: Vector3 = _node_positions[to_id]
		var line := _create_connection_line(from_pos, to_pos)
		connections_node.add_child(line)
		_connection_instances.append({"from": from_id, "to": to_id, "node": line})


# ============================================================================
# _create_connection_line — 创建两点间连线 / Create line between two points
# ============================================================================
func _create_connection_line(from: Vector3, to: Vector3) -> MeshInstance3D:
	var mid: Vector3 = (from + to) / 2.0
	var length: float = max((to - from).length() - 1.6, 0.1)  # 留出节点边距 / Leave node margin
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	# 长轴沿 Z，配合 look_at 对齐连线方向 / Long axis along Z, aligns with look_at
	box.size = Vector3(0.06, 0.06, length)
	line.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.55, 0.6)
	line.material_override = mat
	line.position = mid
	# 旋转使长轴(Z)对齐连线方向 / Rotate long axis (Z) to align with connection
	line.look_at(to, Vector3.UP)
	return line


# ============================================================================
# _highlight_node — 高亮节点 / Highlight a node
# ============================================================================
func _highlight_node(node_id: String, color: Color = Color(1, 0.85, 0.2)) -> void:
	if not _node_instances.has(node_id):
		return
	var node_inst: MeshInstance3D = _node_instances[node_id]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.8
	node_inst.material_override = mat


# ============================================================================
# _reset_node_color — 恢复节点颜色 / Reset node color
# ============================================================================
func _reset_node_color(node_id: String) -> void:
	if not _node_instances.has(node_id):
		return
	# 查找原始颜色 / Find original color
	var original: Color = Color(0.3, 0.6, 0.9)
	for nd in nodes:
		if nd.get("id") == node_id:
			original = nd.get("color", original)
			break
	var node_inst: MeshInstance3D = _node_instances[node_id]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = original
	node_inst.material_override = mat


# ============================================================================
# _run_cinematic — 视频模式入口 / Video mode entry
# ============================================================================
func _run_cinematic() -> void:
	_cinematic = preload("res://scripts/cinematic.gd").new()
	add_child(_cinematic)
	_cinematic.run(self)


# ============================================================================
# _enable_gameplay — 游戏模式入口 / Game mode entry
# ============================================================================
func _enable_gameplay() -> void:
	_gameplay = preload("res://scripts/gameplay.gd").new()
	add_child(_gameplay)
	_gameplay.enable(self)


# ============================================================================
# _get_node_data — 按 id 获取节点数据 / Get node data by id
# ============================================================================
func _get_node_data(node_id: String) -> Dictionary:
	for nd in nodes:
		if nd.get("id") == node_id:
			return nd
	return {}


# ============================================================================
# _all_node_ids — 所有节点 id / All node ids
# ============================================================================
func _all_node_ids() -> Array:
	var ids: Array = []
	for nd in nodes:
		ids.append(nd.get("id", ""))
	return ids
