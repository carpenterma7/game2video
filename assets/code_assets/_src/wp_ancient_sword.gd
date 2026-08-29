extends "res://assets/wp_base.gd"
## @id   wp_ancient_sword
## @name 古锭刀 / Ring-Hilt Saber
## @category weapon
## @tags 三国,短兵,刀,孙权,周瑜,环首
## @desc 古锭刀：单弯刀身（多段渐偏）、厚刀背、环首（弧带环）、木柄缠绳挂穗。/ Ring-hilt saber: curved blade from progressively offset segments, thick spine, ring pommel (arc band), rope-wrapped wood grip with tassel.
## @usage preload("res://assets/wp_ancient_sword.gd").new()

func _ready() -> void:
	var steel := Color(0.56, 0.57, 0.62)      ## 刀钢 / saber steel
	var spine := Color(0.4, 0.41, 0.46)       ## 刀背 / dark spine
	var brass := Color(0.75, 0.58, 0.22)      ## 铜件 / brass
	var wood := Color(0.4, 0.26, 0.14)        ## 木柄 / wood
	# ===== 弯刀身（四段渐偏 8°）/ curved blade: 4 segments each offset 8 deg
	var widths := [0.05, 0.044, 0.036, 0.026]
	var cur := Node3D.new()
	cur.position = Vector3(0, 0.14, 0)
	add_child(cur)
	for i in range(4):
		var w: float = widths[i]
		_taper_blade(cur, 0.185, w, w * 0.45, 0.016, steel, Vector3(0, 0.0925, 0))
		# 厚刀背条 / thick spine strip on the back edge
		_box(cur, Vector3(0.016, 0.165, 0.022), Vector3(-(w * 0.5 + 0.004), 0.0925, 0), spine)
		var nxt := Node3D.new()
		nxt.position = Vector3(0, 0.185, 0)
		nxt.rotation_degrees.z = -8.0
		cur.add_child(nxt)
		cur = nxt
	# 刀锋收尖 / final tip
	_taper_blade(cur, 0.1, 0.014, 0.002, 0.01, steel, Vector3(0, 0.05, 0))
	# ===== 盘形护手 / disc guard
	_cyl(self, 0.052, 0.052, 0.012, Vector3(0, 0.125, 0), brass, Vector3.ZERO, 0.85, 0.3, 14)
	_torus(self, 0.05, 0.007, Vector3(0, 0.125, 0), brass, Vector3.ZERO, 0.9, 0.25)
	# ===== 木柄缠绳 / rope-wrapped wood grip
	_cyl(self, 0.021, 0.023, 0.22, Vector3(0, -0.005, 0), wood, Vector3.ZERO, 0.0, 0.85, 10)
	_grip(self, 0.024, 0.2, Vector3(0, -0.005, 0))
	# ===== 环首（330° 弧带环+连接梁）/ ring pommel: 330-deg arc band + lug
	_box(self, Vector3(0.024, 0.05, 0.026), Vector3(0, -0.135, 0), brass, Vector3.ZERO, 0.85, 0.3)
	_arc_band(self, 0.048, 0.013, 0.016, 330.0, brass, Vector3(0, -0.215, 0), Vector3(90, 0, 0), 18)
	# ===== 环上绳穗 / rope loop & tassels through the ring
	_torus(self, 0.016, 0.007, Vector3(0, -0.268, 0), Color(0.55, 0.4, 0.2), Vector3(90, 0, 0), 0.0, 0.9)
	for j in range(3):
		var off := (j - 1.0) * 0.012
		_cap(self, 0.005, 0.13, Vector3(off * 0.6, -0.32, off), Color(0.6, 0.12, 0.1), Vector3.ZERO, 0.0, 0.95)
