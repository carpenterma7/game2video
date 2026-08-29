extends "res://assets/scene_base.gd"
## @id   scene_village_fields
## @name 村落打谷场 / Village Threshing Ground
## @category scene
## @tags scene,village,farm,thatch,grain,chicken,场景,村落,打谷场,茅屋
## @desc 村落打谷场：茅屋两三间、金黄谷堆、石碾、篱笆菜畦与散走的白鸡群。/ Village threshing ground: a few thatched huts, golden grain stacks, a stone roller, a fenced vegetable plot and wandering white chickens.
## @usage preload("res://assets/scene_village_fields.gd").new()

func _ready() -> void:
	## 中文：场地、茅屋、谷堆、石碾、菜畦与鸡群 / yard, huts, grain stacks, roller, garden & chickens
	## English: yard, huts, grain stacks, roller, garden & chickens
	_ground(self, 52.0, 36.0, Color(0.5, 0.42, 0.28))
	# 打谷场圆坪 / circular threshing yard
	var yard := _cyl(self, 6.0, 6.4, 0.05, Vector3(-4, 0.025, 2), Color(0.62, 0.52, 0.34), Vector3.ZERO, 0.0, 0.95, 20)
	yard.scale = Vector3(1.0, 1.0, 0.8)
	# ===== 茅屋 ×3 / thatched huts
	_hut(Vector3(-14, 0, -6), 3.4)
	_hut(Vector3(-10.5, 0, -10.5), 2.8)
	_hut(Vector3(14, 0, -4), 3.0)
	# ===== 谷堆 ×3 / golden grain stacks
	_grain_stack(Vector3(-7.5, 0, 4.5))
	_grain_stack(Vector3(-1.0, 0, 6.0))
	_grain_stack(Vector3(-4.0, 0, -1.5))
	# ===== 石碾 / stone roller
	var gray := Color(0.55, 0.53, 0.5)
	_cyl(self, 0.5, 0.5, 0.85, Vector3(-8.5, 0.5, 6.5), gray, Vector3(90, 0, 0), 0.0, 0.9, 14)
	_cyl(self, 0.05, 0.05, 1.4, Vector3(-8.5, 1.1, 7.3), Color(0.4, 0.28, 0.15), Vector3(40, 0, 0), 0.0, 0.9, 8)
	_cyl(self, 0.04, 0.04, 1.0, Vector3(-8.5, 0.95, 5.9), Color(0.4, 0.28, 0.15), Vector3(-40, 0, 0), 0.0, 0.9, 8)
	# ===== 篱笆菜畦 / fenced vegetable plot
	var fence := Color(0.45, 0.32, 0.18)
	for k in range(7):
		_cyl(self, 0.03, 0.04, 0.6, Vector3(6.0 + k * 1.6, 0.3, 8.5), fence, Vector3.ZERO, 0.0, 0.9, 6)
	for k in range(5):
		_cyl(self, 0.03, 0.04, 0.6, Vector3(6.0, 0.3, 2.0 + k * 1.6), fence, Vector3.ZERO, 0.0, 0.9, 6)
	for k in range(7):
		_cyl(self, 0.03, 0.04, 0.6, Vector3(6.0 + k * 1.6, 0.3, 2.0), fence, Vector3.ZERO, 0.0, 0.9, 6)
	_box(self, Vector3(9.6, 0.05, 0.05), Vector3(10.8, 0.32, 8.5), fence)
	_box(self, Vector3(9.6, 0.05, 0.05), Vector3(10.8, 0.55, 8.5), fence)
	_box(self, Vector3(0.05, 0.05, 6.4), Vector3(6.0, 0.32, 5.3), fence)
	# 菜畦三行 / three rows of vegetables
	var greens: Array[Color] = [Color(0.3, 0.55, 0.22), Color(0.38, 0.6, 0.2)]
	for r in range(3):
		for c in range(5):
			_sph(self, 0.11, Vector3(7.2 + c * 1.5, 0.1, 3.2 + r * 1.8), greens[(r + c) % 2])
	# ===== 白鸡群 ×4 / white chickens
	_chicken(Vector3(-3.0, 0.1, 1.0))
	_chicken(Vector3(-2.2, 0.1, 2.4))
	_chicken(Vector3(-5.2, 0.1, 0.4))
	_chicken(Vector3(-4.4, 0.1, 3.4))
	# 水缸（缸身+缸沿）/ water jar — body & rim
	_cyl(self, 0.26, 0.22, 0.62, Vector3(-11.8, 0.33, -3.6), Color(0.4, 0.3, 0.24), Vector3.ZERO, 0.1, 0.7, 12)
	_torus(self, 0.26, 0.04, Vector3(-11.8, 0.66, -3.6), Color(0.36, 0.27, 0.22), Vector3.ZERO, 0.1, 0.7)

func _hut(at: Vector3, w: float) -> void:
	## 中文：一间茅屋——墙、门窗、两坡苇顶 / one hut — walls, door & window, thatched double slope
	## English: one hut — walls, door & window, thatched double slope
	var wall := Color(0.72, 0.62, 0.45)
	var straw := Color(0.76, 0.64, 0.34)
	_box(self, Vector3(w, 1.9, w * 0.8), at + Vector3(0, 0.95, 0), wall)
	_box(self, Vector3(0.7, 1.3, 0.06), at + Vector3(0, 0.65, w * 0.4), Color(0.3, 0.2, 0.12))
	_box(self, Vector3(0.5, 0.5, 0.06), at + Vector3(w * 0.28, 1.2, w * 0.4), Color(0.28, 0.2, 0.12))
	_box(self, Vector3(w * 1.15, 0.09, w * 0.62), at + Vector3(0, 2.15, w * 0.24), straw, Vector3(32, 0, 0))
	_box(self, Vector3(w * 1.15, 0.09, w * 0.62), at + Vector3(0, 2.15, -w * 0.24), straw, Vector3(-32, 0, 0))
	_cyl(self, 0.05, 0.05, w * 1.15, at + Vector3(0, 2.42, 0), Color(0.5, 0.38, 0.2), Vector3(0, 0, 90))

func _grain_stack(at: Vector3) -> void:
	## 中文：一垛谷堆 / one grain stack
	## English: one grain stack
	_cyl(self, 0.03, 0.85, 1.6, at + Vector3(0, 0.8, 0), Color(0.82, 0.68, 0.32))
	_sph(self, 0.2, at + Vector3(0, 1.66, 0), Color(0.85, 0.72, 0.38))
	_torus(self, 0.5, 0.06, at + Vector3(0, 0.5, 0), Color(0.7, 0.58, 0.28))

func _chicken(at: Vector3) -> void:
	## 中文：一只白鸡（静态）/ one white chicken, static
	## English: one white chicken, static
	var white := Color(0.94, 0.92, 0.88)
	_sph(self, 0.11, at, white, Vector3(1.25, 0.95, 1.0))
	_sph(self, 0.06, at + Vector3(0.11, 0.09, 0), white)
	_sph(self, 0.018, at + Vector3(0.11, 0.15, 0), Color(0.85, 0.2, 0.15))
	_cyl(self, 0.0, 0.012, 0.05, at + Vector3(0.17, 0.09, 0), Color(0.9, 0.6, 0.15), Vector3(0, 0, -90), 0.0, 0.6, 6)
	_box(self, Vector3(0.05, 0.08, 0.03), at + Vector3(-0.13, 0.04, 0), Color(0.85, 0.82, 0.78), Vector3(0, 0, 24))
