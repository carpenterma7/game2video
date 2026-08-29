extends "res://assets/wp_base.gd"
## @id   wp_straight_sword
## @name 长剑 / Long Sword
## @category weapon
## @tags 三国,剑,长剑,宝石剑格,剑穗,long sword
## @desc 笔直长剑：四面锥收锋剑身衬血槽线、嵌宝剑格、缠绳柄与红剑穗。/ Straight long sword: four-sided tapered blade with a fuller line, a jeweled guard, wrapped grip and a red tassel.
## @usage preload("res://assets/wp_straight_sword.gd").new()

func _ready() -> void:
	var steel := Color(0.78, 0.80, 0.85)   ## 刃钢 / blade steel
	var brass := Color(0.76, 0.58, 0.22)   ## 铜装 / brass fittings
	var red := Color(0.78, 0.12, 0.1)      ## 剑穗红 / tassel red
	# ===== 剑身（四面锥收锋）/ blade
	_taper_blade(self, 0.9, 0.055, 0.005, 0.011, steel, Vector3(0, 0.66, 0))
	# 血槽线（深色细条微凸两面）/ fuller line strip
	_box(self, Vector3(0.008, 0.78, 0.013), Vector3(0, 0.6, 0), Color(0.55, 0.58, 0.64))
	# 剑锋座箍 / blade collar
	_cyl(self, 0.018, 0.024, 0.045, Vector3(0, 0.2, 0), brass, Vector3.ZERO, 0.9, 0.3, 10)
	# ===== 剑格（横梁+双端球+嵌宝）/ guard: bar, tip knobs and a gem
	_box(self, Vector3(0.2, 0.024, 0.036), Vector3(0, 0.165, 0), brass, Vector3(0, 0, 4), 0.9, 0.3)
	_sph(self, 0.019, Vector3(0.1, 0.175, 0), brass, Vector3.ONE, 0.9, 0.3)
	_sph(self, 0.019, Vector3(-0.1, 0.155, 0), brass, Vector3.ONE, 0.9, 0.3)
	var gem := _sph(self, 0.017, Vector3(0, 0.185, 0), Color(0.85, 0.1, 0.15), Vector3.ONE, 0.2, 0.25)
	gem.material_override = _glow(Color(0.85, 0.1, 0.15))
	# ===== 柄与首 / grip and pommel
	_grip(self, 0.028, 0.26, Vector3(0, -0.01, 0))
	_torus(self, 0.03, 0.008, Vector3(0, 0.1, 0), brass, Vector3.ZERO, 0.9, 0.3)
	_sph(self, 0.032, Vector3(0, -0.155, 0), brass, Vector3.ONE, 0.9, 0.3)
	_torus(self, 0.02, 0.006, Vector3(0, -0.19, 0), brass, Vector3.ZERO, 0.9, 0.3)
	# ===== 剑穗（首下垂缨）/ tassel strands below the pommel
	for i in range(6):
		var ang := i / 6.0 * TAU
		var tp := _cap(self, 0.006, 0.16, Vector3(cos(ang) * 0.014, -0.27, sin(ang) * 0.014), red, Vector3.ZERO, 0.0, 0.95)
		tp.rotate(Vector3(-sin(ang), 0, cos(ang)), deg_to_rad(10))
