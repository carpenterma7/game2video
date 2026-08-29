extends "res://assets/fx_base.gd"
## @id   fx_clash_spark
## @name 兵器碰撞火花 / Weapon Clash Sparks
## @category fx
## @tags fx,battle,spark,clash,特效,打斗,碰撞,火花
## @desc 兵器碰撞特效：白金色密集火花迸射 + 中心白闪 + 竖直小冲击环 + 金色铁屑缓落；new()+add_child 即播放，约1.1秒自动销毁。
## @usage var fx := preload("res://assets/fx_clash_spark.gd").new(); fx.position = clash_point; add_child(fx)

@export var spark_col := Color(1.0, 0.97, 0.86)  ## 火花主色 / main spark color
@export var gold_col := Color(1.0, 0.76, 0.32)   ## 金屑色 / gold-fleck color
@export var power := 1.0                          ## 碰撞强度（缩放粒子量与半径）/ clash power scale

func _ready() -> void:
	life = 1.15
	# 中文：主火花群——密集、速度快、受重力下坠 / dense fast main spark burst with gravity
	_sparks(self, Vector3.ZERO, int(40 * power), spark_col, 9.0 * power, Vector3(0, -11, 0), 0.55, 0.045)
	# 中文：高速细碎白火花（第二层爆发）/ second layer of tiny high-speed white sparks
	_sparks(self, Vector3.ZERO, int(14 * power), Color(1.0, 1.0, 0.95), 14.0 * power, Vector3(0, -14, 0), 0.38, 0.028)
	# 中文：中心白闪 / core white flash
	_flash(self, Vector3.ZERO, 0.5 * power, Color(1.0, 1.0, 0.96), 0.22)
	# 中文：竖直小冲击环（正对镜头平面）/ small vertical shock ring facing camera
	_ring(self, Vector3.ZERO, 1.3 * power, Color(1.0, 0.94, 0.78), 0.42, Vector3(0, 0, 1), 0.09)
	# 中文：金屑缓落——低速+长寿命 / slow-falling golden flecks, low speed & long life
	_sparks(self, Vector3(0, 0.12, 0), int(12 * power), gold_col, 1.7, Vector3(0, -3.2, 0), 1.0, 0.05)
