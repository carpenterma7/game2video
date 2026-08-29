# ============================================================================
# cinematic.gd — 视频编排（Movie Maker 模式）/ Video orchestration (Movie Maker mode)
# 时间线：蛋糕出现 → 点蜡烛 → 烟花 → 祝福文字 → 录制结束
# Timeline: cake appear → candle light → fireworks → blessing → recording end
# ============================================================================

extends Node

# 默认总时长（秒）/ Default total duration (seconds)
const DEFAULT_DURATION := 15.0

# AI_FILL: music - 背景音乐路径 / Background music path
# BLOCK: music - 背景音乐播放逻辑可替换 / BGM playback logic replaceable
var music_path: String = ""

var _main: Node3D
var _bgm_player: AudioStreamPlayer


# ============================================================================
# run — 播放完整视频时间线 / Play full video timeline
# ============================================================================
func run(main: Node3D) -> void:
	_main = main
	# 播放背景音乐 / Play background music
	_play_bgm()
	# 执行时间线步骤 / Execute timeline steps
	await _step_cake_appear()
	await _step_candle_light()
	await _step_fireworks()
	await _step_blessing()
	# 录制结束前停留 / Hold before recording ends
	await get_tree().create_timer(2.5).timeout
	# 录制结束自动退出 / Recording ends, auto-quit
	get_tree().quit()


# ============================================================================
# _play_bgm — 播放背景音乐 / Play background music
# ============================================================================
func _play_bgm() -> void:
	# BLOCK: music - 背景音乐播放，AI 可替换 / BGM playback, AI replaceable
	# AI_FILL: music - 背景音乐路径 / Background music path
	if music_path != "" and ResourceLoader.exists(music_path):
		var stream = load(music_path)
		_bgm_player = AudioStreamPlayer.new()
		add_child(_bgm_player)
		_bgm_player.stream = stream
		_bgm_player.volume_db = -6.0
		_bgm_player.play()


# ============================================================================
# 步骤1：蛋糕出现 / Step 1: cake appear
# ============================================================================
func _step_cake_appear() -> void:
	var cake: Node = _main.cake
	# 蛋糕从零缩放出现 / Cake scales in from zero
	cake.scale = Vector3.ZERO
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(cake, "scale", Vector3.ONE, 2.0) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	# 短暂停顿 / Brief pause
	await get_tree().create_timer(0.5).timeout


# ============================================================================
# 步骤2：点燃蜡烛 / Step 2: candle light
# ============================================================================
func _step_candle_light() -> void:
	var candles: Node = _main.candles
	# 逐个点亮蜡烛 / Light candles one by one
	for candle in candles.get_children():
		for child in candle.get_children():
			if child is OmniLight3D:
				child.visible = false
	# 依次点亮 / Light sequentially
	for candle in candles.get_children():
		for child in candle.get_children():
			if child is OmniLight3D:
				child.visible = true
				# 蜡烛点亮闪烁 / Candle flicker on light
				var tween: Tween = get_tree().create_tween()
				tween.tween_property(child, "light_energy", 2.0, 0.1).from(0.0)
		await get_tree().create_timer(0.4).timeout
	await get_tree().create_timer(0.8).timeout


# ============================================================================
# 步骤3：烟花 / Step 3: fireworks
# ============================================================================
func _step_fireworks() -> void:
	# 触发烟花粒子 / Trigger fireworks particles
	_main._trigger_fireworks()
	await get_tree().create_timer(1.8).timeout


# ============================================================================
# 步骤4：祝福文字浮现 / Step 4: blessing text emerge
# ============================================================================
func _step_blessing() -> void:
	# 显示祝福（调用主脚本）/ Show blessing (call main script)
	_main._show_blessing()
	await get_tree().create_timer(2.0).timeout
