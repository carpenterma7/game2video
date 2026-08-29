extends "res://assets/wp_base.gd"
## @id   wp_vase_willow
## @name 杨柳玉净瓶 / Willow Jade Vase
## @category weapon
## @tags 西游,观音,法宝,玉净瓶,杨柳枝,甘露,白玉
## @desc 杨柳玉净瓶：白玉净瓶（_lathe 束颈+鼓腹+圈足）+瓶口弯垂柳枝绿叶+瓶身微光；原点在手持瓶腹处。/ Guanyin's Willow Jade Vase: white-jade lathe body (slim neck, bulging belly, ring foot), a bent willow sprig with green leaves at the mouth and a faint glow on the body; origin at the hand-hold on the belly.
## @usage preload("res://assets/wp_vase_willow.gd").new()

const JADE := Color(0.87, 0.91, 0.87)     ## 白玉 / white jade
const GOLD := Color(0.82, 0.64, 0.24)     ## 金圈足金缘口 / gold rim & foot
const WATER := Color(0.42, 0.66, 0.78)    ## 瓶口甘露 / dew water
const STEM := Color(0.40, 0.44, 0.20)     ## 柳枝 / willow stem
const LEAF_G := Color(0.24, 0.54, 0.17)   ## 柳叶深 / dark willow leaf
const LEAF_G2 := Color(0.36, 0.63, 0.22)  ## 柳叶浅 / light willow leaf

func _ready() -> void:
	## 中文：构建杨柳玉净瓶——原点在手持的瓶腹处；白玉旋转体瓶身
	##      （圈足+鼓腹+束颈+盘口），金圈足金缘口，瓶口甘露与弯垂柳枝，
	##      瓶身覆一层淡淡的玉色微光。
	## English: origin at the hand-hold on the belly; a white-jade lathe body
	##          (ring foot, bulging belly, slim neck, flared mouth) with gold
	##          foot and rim, dew water in the mouth, a bent willow sprig with
	##          leaves, and a faint jade glow wrapping the body.
	# ===== 瓶身（旋转体曲线）/ vase body lathe
	_lathe(self, [
		[0.0, -0.165], [0.030, -0.162], [0.036, -0.150], [0.034, -0.136],
		[0.050, -0.106], [0.061, -0.056], [0.055, -0.002], [0.045, 0.044],
		[0.027, 0.084], [0.020, 0.114], [0.025, 0.136], [0.040, 0.156], [0.041, 0.164],
	], JADE, Vector3.ZERO, Vector3.ZERO, 16, 0.06, 0.22)
	# 圈足金箍 / gold foot ring
	_torus(self, 0.034, 0.007, Vector3(0, -0.147, 0), GOLD, Vector3.ZERO, 0.9, 0.28)
	# 肩线金丝 / thin gold shoulder line
	_torus(self, 0.050, 0.0035, Vector3(0, 0.018, 0), GOLD, Vector3.ZERO, 0.9, 0.28)
	# 盘口金缘 / gold mouth rim
	_torus(self, 0.041, 0.006, Vector3(0, 0.160, 0), GOLD, Vector3.ZERO, 0.9, 0.28)
	# 瓶口甘露 / dew water at the mouth
	_cyl(self, 0.034, 0.034, 0.006, Vector3(0, 0.152, 0), WATER, Vector3.ZERO, 0.0, 0.15, 12)
	# ===== 瓶身微光（贴身玉晕）/ faint jade aura hugging the belly
	var au := _lathe(self, [
		[0.056, -0.100], [0.067, -0.056], [0.061, -0.002], [0.050, 0.044],
	], JADE, Vector3.ZERO, Vector3.ZERO, 16, 0.0, 0.5)
	au.material_override = _glow(Color(0.72, 0.90, 0.82))
	au.transparency = 0.85
	# ===== 瓶口柳枝（三段细弯柱）/ bent willow sprig in three segments
	var ang := 0.0
	var tip := Vector3(0, 0.165, 0)
	var lens: Array[float] = [0.10, 0.09, 0.08]
	var tilts: Array[float] = [8.0, 16.0, 20.0]
	var joints: Array[Vector3] = []
	for i: int in range(3):
		ang += tilts[i]
		var d := Vector3(sin(deg_to_rad(ang)), cos(deg_to_rad(ang)), 0.0)
		_cyl(self, 0.0042, 0.0042, lens[i], tip + d * lens[i] * 0.5, STEM,
			Vector3(0, 0, -ang), 0.0, 0.7, 8)
		tip += d * lens[i]
		joints.append(tip)
	# ===== 柳叶 ×6（细长扁盒，两侧交错下垂）/ six slender leaves, drooping out
	var m21 := (joints[0] + joints[1]) * 0.5
	var m32 := (joints[1] + joints[2]) * 0.5
	var lpos: Array[Vector3] = [
		joints[0], m21, joints[1], m32, joints[2],
		joints[0] + Vector3(-0.005, -0.014, 0.004),
	]
	var lrot: Array[Vector3] = [
		Vector3(10, 35, -88), Vector3(-8, -40, -102), Vector3(4, 30, -95),
		Vector3(-6, -35, -108), Vector3(0, 0, -55), Vector3(0, 20, 118),
	]
	for k: int in range(lpos.size()):
		var rz: float = lrot[k].z
		var dir := Vector3(-sin(deg_to_rad(rz)), cos(deg_to_rad(rz)), 0.0)
		var lc: Color = LEAF_G if k % 2 == 0 else LEAF_G2
		_box(self, Vector3(0.014, 0.095, 0.0022), lpos[k] + dir * 0.042, lc, lrot[k], 0.0, 0.5)
