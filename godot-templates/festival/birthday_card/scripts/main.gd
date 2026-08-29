# ============================================================================
# main.gd — 生日贺卡根脚本 / Birthday Card root script
# 双输出骨架：视频模式自动播放时间线，游戏模式启用交互
# Dual-output skeleton: video mode auto-plays timeline, game mode enables interaction
# ============================================================================

extends Node3D

# --- 节点引用 / Node references ---
# 蛋糕容器 / Cake container
@onready var cake: Node = $Cake
# 蜡烛容器 / Candles container
@onready var candles: Node = $Cake/Candles
# 气球容器 / Balloons container
@onready var balloons: Node = $Balloons
# 礼物容器 / Gifts container
@onready var gifts: Node = $Gifts
# 祝福文字 / Blessing text label
@onready var blessing_label: Label3D = $BlessingLabel
# 烟花粒子 / Fireworks particles
@onready var fireworks: CPUParticles3D = $Fireworks
# 动画播放器 / Animation player
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# --- 配置（AI 可覆盖）/ Config (AI overridable) ---

# AI_FILL: theme - 场景主题（颜色/装饰）/ Scene theme (colors/decorations)
# BLOCK: theme - 主题应用逻辑可整体替换 / Theme application logic can be replaced
var theme: Dictionary = {
	"cake_color": Color(1.0, 0.9, 0.85, 1.0),
	"balloon_colors": [Color(1, 0.3, 0.4), Color(0.3, 0.6, 1), Color(1, 0.9, 0.2)],
	"background_color": Color(0.08, 0.05, 0.12, 1),
	"gift_color": Color(0.2, 0.6, 0.9, 1)
}

# AI_FILL: blessing_text - 祝福语内容 / Blessing text content
# BLOCK: blessing_text - 祝福语文本可替换 / Blessing text can be replaced
var blessing_text: String = "生日快乐！愿所有美好如期而至。\nHappy Birthday! May all good things come to you."

# AI_FILL: recipient_name - 寿星名字 / Recipient name
# BLOCK: recipient_name - 寿星名字可替换 / Recipient name can be replaced
var recipient_name: String = "Friend"

# 视频编排器与游戏逻辑器 / Cinematic & gameplay controllers
var _cinematic: Node
var _gameplay: Node


# ============================================================================
# _ready — 入口：初始化场景并按模式分支 / Entry: init scene and branch by mode
# ============================================================================
func _ready() -> void:
	# 应用主题 / Apply theme
	_setup_scene()
	# 双输出分支 / Dual-output branch
	if Engine.is_in_movie_maker_mode():
		# 视频模式：自动播放时间线 / Video mode: auto-play timeline
		_run_cinematic()
	else:
		# 游戏模式：启用交互控制 / Game mode: enable interactive control
		_enable_gameplay()


# ============================================================================
# _setup_scene — 场景初始化（主题/装饰）/ Scene setup (theme/decorations)
# ============================================================================
func _setup_scene() -> void:
	# BLOCK: theme - 主题应用逻辑（颜色/装饰），AI 可整体替换
	# BLOCK: theme - Theme application (colors/decorations), AI replaceable
	RenderingServer.set_default_clear_color(theme.get("background_color", Color.BLACK))
	# 蛋糕颜色 / Cake color
	_apply_cake_color(theme.get("cake_color", Color.WHITE))
	# 气球颜色 / Balloon colors
	_apply_balloon_colors(theme.get("balloon_colors", []))
	# 礼物颜色 / Gift color
	_apply_gift_color(theme.get("gift_color", Color.WHITE))
	# 默认隐藏烟花与祝福 / Hide fireworks & blessing by default
	fireworks.emitting = false
	blessing_label.visible = false
	blessing_label.modulate = Color(1, 1, 1, 0)


# ============================================================================
# _show_blessing — 显示祝福文字 / Show blessing text
# ============================================================================
func _show_blessing() -> void:
	# BLOCK: blessing_text - 祝福语显示，AI 可替换 / Blessing display, AI replaceable
	# BLOCK: recipient_name - 寿星名字显示，AI 可替换 / Recipient name display, AI replaceable
	# AI_FILL: blessing_text - 祝福语 / Blessing text
	# AI_FILL: recipient_name - 寿星名字 / Recipient name
	var display: String = "Dear %s\n%s" % [recipient_name, blessing_text]
	blessing_label.text = display
	blessing_label.visible = true
	# 文字淡入 / Fade in text
	var tween: Tween = create_tween()
	tween.tween_property(blessing_label, "modulate", Color(1, 1, 1, 1), 1.0).from(Color(1, 1, 1, 0))


# ============================================================================
# _trigger_fireworks — 触发烟花 / Trigger fireworks
# ============================================================================
func _trigger_fireworks() -> void:
	fireworks.emitting = true


# ============================================================================
# _light_candles — 点燃蜡烛 / Light candles
# ============================================================================
func _light_candles() -> void:
	for candle in candles.get_children():
		# 点亮蜡烛点光源 / Enable candle point light
		for child in candle.get_children():
			if child is OmniLight3D:
				child.visible = true


# ============================================================================
# _blow_candles — 吹灭蜡烛 / Blow out candles
# ============================================================================
func _blow_candles() -> void:
	for candle in candles.get_children():
		# 熄灭蜡烛点光源 / Disable candle point light
		for child in candle.get_children():
			if child is OmniLight3D:
				child.visible = false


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
# 辅助方法 / Helper methods
# ============================================================================

# --- 应用蛋糕颜色 / Apply cake color ---
func _apply_cake_color(color: Color) -> void:
	var body: MeshInstance3D = cake.get_node_or_null("CakeBody")
	if body and body.mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		body.material_override = mat


# --- 应用气球颜色 / Apply balloon colors ---
func _apply_balloon_colors(colors: Array) -> void:
	if colors.is_empty():
		return
	var idx: int = 0
	for balloon in balloons.get_children():
		if balloon is MeshInstance3D:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = colors[idx % colors.size()]
			balloon.material_override = mat
			idx += 1


# --- 应用礼物颜色 / Apply gift color ---
func _apply_gift_color(color: Color) -> void:
	for gift in gifts.get_children():
		if gift is MeshInstance3D:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			gift.material_override = mat
