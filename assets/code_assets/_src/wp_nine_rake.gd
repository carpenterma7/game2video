extends "res://assets/wp_base.gd"
## @id   wp_nine_rake
## @name 九齿钉耙 / Nine-Tooth Rake
## @category weapon
## @tags 西游,猪八戒,神兵,九齿钉耙,天蓬,上宝沁金耙
## @desc 上宝沁金耙：耙头九根弧形锥柱弯齿阵列、横梁双端金帽、乌木柄带天蓬金环铃饰与缠绳握把。The Nine-Tooth Rake: an array of nine curved taper teeth, gold-capped crossbeam, dark wood shaft with Tianpeng gold rings and bells, plus a wrapped grip.
## @usage preload("res://assets/wp_nine_rake.gd").new()

const WOOD := Color(0.20, 0.13, 0.08)      ## 乌木柄 / dark wood shaft
const GOLD := Color(0.85, 0.65, 0.22)      ## 沁金饰 / gold trims
const TEETH := Color(0.66, 0.68, 0.72)     ## 冷锻齿钢 / forged steel teeth

func _ready() -> void:
	## 中文：构建九齿钉耙——乌木柄 + 天蓬金饰 + 横梁 + 九根弯齿。
	## English: build the rake — dark wood shaft + Tianpeng gold trims +
	##          crossbeam + nine curved teeth.
	# —— 乌木长柄 / long dark shaft ——
	_cyl(self, 0.026, 0.032, 2.0, Vector3(0, 0.03, 0), WOOD, Vector3.ZERO, 0.0, 0.72, 12)
	# —— 缠绳握把 / wrapped grip ——
	_grip(self, 0.03, 0.3, Vector3(0, -0.35, 0))
	# —— 杆尾鐏 / butt cap ——
	_cyl(self, 0.03, 0.018, 0.06, Vector3(0, -0.97, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 10)
	# —— 天蓬纹饰金环 ×2 + 铃球 ×4 / Tianpeng gold rings ×2 + bells ×4 ——
	for k in range(2):
		var y := 0.58 + k * 0.2
		_torus(self, 0.031, 0.009, Vector3(0, y, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
		for s in [-1.0, 1.0]:
			_sph(self, 0.014, Vector3(s * 0.045, y, 0), GOLD, Vector3.ONE, 0.9, 0.3)
	# —— 连接座（柄接横梁）/ collar joining shaft to crossbeam ——
	_cyl(self, 0.05, 0.027, 0.09, Vector3(0, 0.99, 0), GOLD, Vector3.ZERO, 0.85, 0.3, 12)
	# —— 耙头横梁 + 端帽 / crossbeam with end caps ——
	_box(self, Vector3(0.54, 0.055, 0.075), Vector3(0, 1.03, 0), TEETH, Vector3.ZERO, 0.8, 0.35)
	_cyl(self, 0.05, 0.018, 0.05, Vector3(-0.27, 1.03, 0), GOLD, Vector3(0, 0, 90), 0.9, 0.3, 10)
	_cyl(self, 0.05, 0.018, 0.05, Vector3(0.27, 1.03, 0), GOLD, Vector3(0, 0, 90), 0.9, 0.3, 10)
	# —— 九根弯齿：根段 + 弯段 + 尖端 / nine curved teeth: root + bend + tip ——
	for i in range(9):
		var x := -0.20 + i * 0.05
		_cyl(self, 0.017, 0.015, 0.12, Vector3(x, 1.0, 0), TEETH, Vector3.ZERO, 0.8, 0.3, 8)
		_cyl(self, 0.015, 0.007, 0.10, Vector3(x, 0.885, 0.028), TEETH, Vector3(28, 0, 0), 0.8, 0.3, 8)
		_cyl(self, 0.007, 0.001, 0.05, Vector3(x, 0.815, 0.064), TEETH, Vector3(35, 0, 0), 0.85, 0.28, 6)
