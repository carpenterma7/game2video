extends "res://assets/wp_base.gd"
## @id   wp_fangtian_halberd
## @name 方天画戟 / Sky-Piercing Halberd
## @category weapon
## @tags 三国,长柄,戟,吕布,月牙枝,缨穗
## @desc 吕布方天画戟：直刺矛尖+侧月牙枝（小弧刃带）、戟杆缠绳描金、枝端双缨穗。/ Lü Bu's halberd: straight piercing tip, side crescent branch (small arc band), rope-wrapped gilded shaft, twin tassels at the branch ends.
## @usage preload("res://assets/wp_fangtian_halberd.gd").new()

const SHAFT_TOP := 1.62    ## 杆顶 / shaft top
const SHAFT_BOT := -1.32   ## 杆底 / shaft bottom
const CREST_Y := 1.58      ## 月牙枝圆心高度 / crescent branch center height

func _ready() -> void:
	var lacquer := Color(0.45, 0.18, 0.12)    ## 朱漆杆 / vermilion shaft
	var gold := Color(0.82, 0.64, 0.2)        ## 描金 / gold
	var steel := Color(0.76, 0.78, 0.83)      ## 刃钢 / steel
	var rope_col := Color(0.55, 0.42, 0.24)   ## 缠绳 / rope
	var red := Color(0.8, 0.12, 0.08)         ## 缨穗 / tassel red
	# ===== 戟杆（旋转体）/ shaft
	_lathe(self, [
		[0.0, 0.0], [0.017, 0.0], [0.021, 0.7], [0.022, 1.7],
		[0.018, 2.9], [0.0, 2.92],
	], lacquer, Vector3(0, SHAFT_BOT, 0), Vector3.ZERO, 10, 0.05, 0.7)
	# ===== 缠绳段（上/中/下三段）/ three rope-wrapped sections
	_grip(self, 0.027, 0.2, Vector3(0, -0.9, 0))
	_grip(self, 0.029, 0.34, Vector3.ZERO)
	_grip(self, 0.027, 0.2, Vector3(0, 0.9, 0))
	# 描金箍 ×2 / gold decor rings
	_torus(self, 0.026, 0.009, Vector3(0, 0.5, 0), gold, Vector3.ZERO, 0.9, 0.3)
	_torus(self, 0.026, 0.009, Vector3(0, -0.5, 0), gold, Vector3.ZERO, 0.9, 0.3)
	# ===== 刃座铜套 / steel socket
	_cyl(self, 0.028, 0.033, 0.22, Vector3(0, SHAFT_TOP - 0.06, 0), gold, Vector3.ZERO, 0.88, 0.3, 10)
	# ===== 直刺矛尖 / straight piercing tip
	_taper_blade(self, 0.5, 0.052, 0.004, 0.022, steel, Vector3(0, SHAFT_TOP + 0.4, 0))
	# 血槽 / fullers
	_box(self, Vector3(0.01, 0.34, 0.005), Vector3(0, SHAFT_TOP + 0.36, 0.012), Color(0.45, 0.47, 0.52))
	_box(self, Vector3(0.01, 0.34, 0.005), Vector3(0, SHAFT_TOP + 0.36, -0.012), Color(0.45, 0.47, 0.52))
	# ===== 横枝梁（月牙枝安装梁）/ crossbar branch beam
	_box(self, Vector3(0.2, 0.028, 0.05), Vector3(0.06, CREST_Y, 0), gold, Vector3.ZERO, 0.88, 0.3)
	# ===== 侧月牙枝（小弧刃带，约115°）/ side crescent branch ~115 deg
	_arc_band(self, 0.15, 0.026, 0.17, 115.0, steel, Vector3(0, CREST_Y, 0), Vector3(90, 0, 0), 16)
	# 枝端回勾尖 / small barbs at branch tips
	for side in [-1.0, 1.0]:
		var tip_a := deg_to_rad(side * 57.5)
		var tip_pos := Vector3(cos(tip_a) * 0.15, CREST_Y - sin(tip_a) * 0.15, 0)
		_taper_blade(self, 0.09, 0.024, 0.003, 0.012, steel, tip_pos, Vector3(0, 0, side * 40))
		# ===== 缨穗（枝端双缨）/ twin tassels at barbs
		_torus(self, 0.014, 0.008, tip_pos + Vector3(side * 0.01, -0.02, 0), red, Vector3.ZERO, 0.0, 0.95)
		for j in range(5):
			var off := (j - 2.0) * 0.012
			_cap(self, 0.006, 0.16, tip_pos + Vector3(side * 0.012 + off * 0.4, -0.11, off), red, Vector3.ZERO, 0.0, 0.95)
	# ===== 杆末镦 / butt cap
	_lathe(self, [
		[0.0, -0.1], [0.017, -0.09], [0.025, -0.03], [0.018, 0.01], [0.0, 0.01],
	], gold, Vector3(0, SHAFT_BOT + 0.1, 0), Vector3.ZERO, 10, 0.88, 0.3)
