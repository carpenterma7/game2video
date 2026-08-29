extends "res://assets/wp_base.gd"
## @id   wp_dual_swords
## @name 双股剑 / Twin Swords
## @category weapon
## @tags 三国,短兵,剑,刘备,双持,兽首
## @desc 刘备双股剑：一雌一雄两柄短剑并列成组，剑格兽首衔刃，雌剑银装绿穗、雄剑金装红穗。/ Liu Bei's twin swords: a matched pair under one node, beast-head guards; the male sword gold-hilted with red tassel, the female silver-hilted with green.
## @usage preload("res://assets/wp_dual_swords.gd").new()

func _ready() -> void:
	# 雄剑（左，稍长，金装红穗）/ male sword: left, slightly longer, gold & red
	_build_sword(self, -0.055, 0.74, Color(0.8, 0.81, 0.85), Color(0.85, 0.66, 0.2), Color(0.78, 0.1, 0.08))
	# 雌剑（右，稍短，银装绿穗）/ female sword: right, slightly shorter, silver & green
	_build_sword(self, 0.055, 0.66, Color(0.75, 0.77, 0.82), Color(0.72, 0.74, 0.78), Color(0.15, 0.5, 0.2))

## 构建单柄剑 / build one sword
func _build_sword(root: Node, x_off: float, blade_len: float,
		blade_col: Color, metal_col: Color, tassel_col: Color) -> void:
	var s := Node3D.new()
	s.position = Vector3(x_off, 0, 0)
	root.add_child(s)
	# ===== 剑刃（锥形四棱）与血槽 / tapered blade + fullers
	_taper_blade(s, blade_len, 0.042, 0.004, 0.014, blade_col, Vector3(0, 0.15 + blade_len * 0.5, 0))
	_box(s, Vector3(0.009, blade_len * 0.7, 0.004), Vector3(0, 0.15 + blade_len * 0.5, 0.009), Color(0.5, 0.52, 0.58))
	_box(s, Vector3(0.009, blade_len * 0.7, 0.004), Vector3(0, 0.15 + blade_len * 0.5, -0.009), Color(0.5, 0.52, 0.58))
	# ===== 剑格兽首（头+吻+双角+双眼）/ beast-head guard
	_box(s, Vector3(0.13, 0.016, 0.034), Vector3(0, 0.13, 0), metal_col, Vector3.ZERO, 0.85, 0.3)
	_sph(s, 0.024, Vector3(0, 0.13, 0), metal_col, Vector3(1.0, 0.85, 0.9), 0.85, 0.3)
	_box(s, Vector3(0.024, 0.012, 0.03), Vector3(0, 0.128, 0.026), metal_col, Vector3.ZERO, 0.85, 0.3)
	for side in [-1.0, 1.0]:
		_cyl(s, 0.003, 0.006, 0.03, Vector3(side * 0.013, 0.158, -0.004), metal_col,
			Vector3(-20, 0, side * 24), 0.85, 0.3, 6)
		_sph(s, 0.004, Vector3(side * 0.014, 0.14, 0.019), Color(0.05, 0.03, 0.02))
	# ===== 剑柄与柄首 / grip & pommel
	_grip(s, 0.021, 0.2, Vector3(0, 0.01, 0))
	_sph(s, 0.019, Vector3(0, -0.095, 0), metal_col, Vector3.ONE, 0.85, 0.3)
	# ===== 柄首剑穗 / sword tassel at pommel
	for j in range(5):
		var off := (j - 2.0) * 0.011
		_cap(s, 0.005, 0.14, Vector3(off * 0.5, -0.185, off), tassel_col, Vector3.ZERO, 0.0, 0.95)
