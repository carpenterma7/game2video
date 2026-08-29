# ============================================================================
# cinematic.gd — 视频编排（Movie Maker 模式）/ Video orchestration (Movie Maker mode)
# 时间线：节点依次高亮 + 连线流动动画 + 旁白同步 → 录制结束
# Timeline: sequential node highlight + connection flow animation + narration sync → recording end
# ============================================================================

extends Node

# 默认总时长（秒）/ Default total duration (seconds)
const DEFAULT_DURATION := 30.0
# 每节点停留时长（秒）/ Per-node dwell time (seconds)
const NODE_DWELL := 3.0

# AI_FILL: narration - 旁白文本，按节点分段（\n\n 分隔）/ Narration text, segmented per node
# BLOCK: narration - 旁白文本可整体替换 / Narration text replaceable
var narration: String = "首先，流程从这里开始。\nFirst, the process starts here.\n\n接着进入第一步。\nThen we enter step one.\n\n然后执行第二步。\nThen we execute step two.\n\n最后流程结束。\nFinally the process ends."

var _main: Node3D
var _narration_segments: Array = []


# ============================================================================
# run — 播放完整视频时间线 / Play full video timeline
# ============================================================================
func run(main: Node3D) -> void:
	_main = main
	# 切分旁白段落 / Split narration into segments
	_narration_segments = narration.split("\n\n", false)
	# 按节点顺序依次高亮 / Highlight nodes sequentially
	var node_ids: Array = _main._all_node_ids()
	for i in range(node_ids.size()):
		var node_id: String = node_ids[i]
		# 高亮当前节点 / Highlight current node
		_main._highlight_node(node_id)
		# 显示对应旁白 / Show corresponding narration
		_show_narration(i)
		# 连线流动动画（从当前节点出发）/ Connection flow animation from current node
		_animate_connections_from(node_id)
		# 停留 / Dwell
		await get_tree().create_timer(NODE_DWELL).timeout
		# 恢复节点颜色（除最后一个）/ Reset node color (except last)
		if i < node_ids.size() - 1:
			_main._reset_node_color(node_id)
	# 录制结束前停留 / Hold before recording ends
	await get_tree().create_timer(2.0).timeout
	# 录制结束自动退出 / Recording ends, auto-quit
	get_tree().quit()


# ============================================================================
# _show_narration — 显示旁白文字 / Show narration text
# ============================================================================
func _show_narration(index: int) -> void:
	# AI_FILL: narration - 旁白文本 / Narration text
	var text: String = ""
	if index >= 0 and index < _narration_segments.size():
		text = _narration_segments[index]
	_main.narration_label.text = text
	_main.narration_label.visible = true
	# 淡入旁白 / Fade in narration
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(_main.narration_label, "modulate", Color(1, 1, 1, 1), 0.4) \
		.from(Color(1, 1, 1, 0))


# ============================================================================
# _animate_connections_from — 从指定节点出发的连线流动动画 / Connection flow animation
# ============================================================================
func _animate_connections_from(node_id: String) -> void:
	# 遍历连线，找到从当前节点出发的 / Find connections from current node
	for conn in _main._connection_instances:
		if conn.from != node_id:
			continue
		var line: MeshInstance3D = conn.node
		# 闪亮流动效果：颜色从灰到亮 / Flow effect: color from gray to bright
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.55, 0.6)
		line.material_override = mat
		var tween: Tween = get_tree().create_tween()
		tween.tween_property(mat, "albedo_color", Color(1, 0.85, 0.2), 0.8)
		tween.tween_property(mat, "albedo_color", Color(0.55, 0.55, 0.6), 0.8)
		# 连线缩放脉动（加粗 X/Y 轴，Z 为长轴不动）/ Connection scale pulse (thicken X/Y, keep Z)
		var scale_tween: Tween = get_tree().create_tween()
		scale_tween.tween_property(line, "scale", Vector3(2.5, 2.5, 1), 0.3)
		scale_tween.tween_property(line, "scale", Vector3(1, 1, 1), 0.3)
