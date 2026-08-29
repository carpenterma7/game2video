extends "res://assets/wp_base.gd"
## @id   wp_banana_fan
## @name 芭蕉扇 / Banana-Leaf Fan
## @category weapon
## @tags 西游,铁扇公主,法宝,芭蕉扇,扇,灭火,巨扇
## @desc 芭蕉扇：多层绿色扁盒拼出巨型芭蕉叶扇面（叶脉细条+叶缘波感）、金箍扇骨、短柄缠绳；giant=true 化作丈二巨扇（整体放大 2.5 倍）。/ The Banana-Leaf Fan: layered green boxes shape a giant leaf blade with thin veins and a rippled margin, gold-hooped ribs and a rope-wrapped short handle; giant=true turns it into the 2.5x giant fan.
## @usage preload("res://assets/wp_banana_fan.gd").new()

@export var giant := false  ## 巨扇形态（丈二，整体放大 2.5 倍）/ giant form (overall 2.5x)

const LEAF := Color(0.30, 0.52, 0.20)        ## 叶面主绿 / main leaf green
const LEAF_LIGHT := Color(0.43, 0.63, 0.26)  ## 叶尖浅绿 / lighter tip green
const LEAF_DARK := Color(0.16, 0.34, 0.13)   ## 底层深绿 / dark under-layer
const VEIN := Color(0.10, 0.24, 0.09)        ## 叶脉 / leaf veins
const GOLD := Color(0.85, 0.65, 0.22)        ## 金箍扇骨 / gilded gold
const GOLD_DIM := Color(0.66, 0.50, 0.18)    ## 侧肋暗金 / dim gold side ribs
const WOOD := Color(0.30, 0.16, 0.08)        ## 柄木 / handle wood

func _ready() -> void:
	## 中文：构建芭蕉扇——短柄缠绳（原点在握把中点）+ 金箍主肋贯通叶心，
	##      多层扁盒拼出芭蕉叶形，叶脉细条与逐段交替起伏的叶缘波感。
	## English: build the fan — rope-wrapped short handle (origin at the grip
	##          midpoint), a gilded main rib through the leaf heart, layered
	##          flat boxes shaping the banana leaf, thin veins and a rippled
	##          margin via alternating segment tilt.
	# ===== 短柄（缠绳握把在原点）/ short handle, wrapped grip at origin
	_lathe(self, [
		[0.0, -0.225], [0.018, -0.215], [0.023, -0.05], [0.024, 0.16], [0.020, 0.235],
	], WOOD, Vector3.ZERO, Vector3.ZERO, 10, 0.05, 0.7)
	_grip(self, 0.026, 0.30, Vector3.ZERO)
	# 柄端金帽 / gold pommel cap
	_lathe(self, [
		[0.0, -0.245], [0.016, -0.235], [0.026, -0.218], [0.020, -0.205],
	], GOLD, Vector3.ZERO, Vector3.ZERO, 10, 0.9, 0.3)
	# 柄顶金箍扇座 / gold collar socket at handle top
	_cyl(self, 0.026, 0.028, 0.07, Vector3(0, 0.205, 0), GOLD, Vector3.ZERO, 0.9, 0.3, 12)
	_torus(self, 0.026, 0.008, Vector3(0, 0.243, 0), GOLD, Vector3.ZERO, 0.9, 0.3)
	# ===== 金箍主肋（贯通叶心，浮于叶面）/ gilded main rib through the leaf heart
	_cyl(self, 0.008, 0.011, 0.86, Vector3(0, 0.67, 0.012), GOLD, Vector3.ZERO, 0.9, 0.3, 8)
	_sph(self, 0.012, Vector3(0, 1.11, 0.012), GOLD, Vector3.ONE, 0.9, 0.3)
	# ===== 叶面：7 段扁盒拼叶形（宽度阵列）+ 底层衬叶 / leaf blade: 7 segments + under layer
	var widths: Array[float] = [0.17, 0.29, 0.39, 0.45, 0.45, 0.37, 0.23]
	var n: int = widths.size()
	var seg_h: float = 0.9 / float(n)
	for i: int in range(n):
		var yy: float = 0.24 + (i + 0.5) * seg_h
		var wave: float = 1.0 if i % 2 == 0 else -1.0
		var col := LEAF.lerp(LEAF_LIGHT, i / float(n - 1))
		# 主层（绿渐变，交替起伏）/ main layer, gradient green, alternating ripple
		_box(self, Vector3(widths[i], seg_h * 1.06, 0.010), Vector3(0, yy, wave * 0.005),
			col, Vector3(wave * 2.5, 0, 0), 0.0, 0.55)
		# 底层衬叶（更宽更深色，反向起伏成叶缘）/ wider dark under-layer, counter-ripple
		_box(self, Vector3(widths[i] * 1.12, seg_h * 1.06, 0.007), Vector3(0, yy, -wave * 0.009),
			LEAF_DARK, Vector3(-wave * 3.0, 0, 0), 0.0, 0.75)
	# 叶顶尖片 / leaf tip finish
	_box(self, Vector3(0.07, 0.11, 0.008), Vector3(0, 1.13, 0.008), LEAF_LIGHT, Vector3.ZERO, 0.0, 0.55)
	# ===== 金箍侧肋 ×2 / gilded side ribs
	_box(self, Vector3(0.010, 0.52, 0.008), Vector3(0.114, 0.594, 0.013), GOLD_DIM, Vector3(0, 0, -26), 0.85, 0.35)
	_box(self, Vector3(0.010, 0.52, 0.008), Vector3(-0.114, 0.594, 0.013), GOLD_DIM, Vector3(0, 0, 26), 0.85, 0.35)
	# ===== 叶脉细条 ×4 / thin side veins
	_box(self, Vector3(0.007, 0.30, 0.005), Vector3(0.111, 0.500, 0.014), VEIN, Vector3(0, 0, -48), 0.0, 0.8)
	_box(self, Vector3(0.007, 0.30, 0.005), Vector3(-0.111, 0.500, 0.014), VEIN, Vector3(0, 0, 48), 0.0, 0.8)
	_box(self, Vector3(0.007, 0.30, 0.005), Vector3(0.111, 0.720, 0.014), VEIN, Vector3(0, 0, -48), 0.0, 0.8)
	_box(self, Vector3(0.007, 0.30, 0.005), Vector3(-0.111, 0.720, 0.014), VEIN, Vector3(0, 0, 48), 0.0, 0.8)
	# ===== 叶缘波感饰条（最宽处）/ rippled margin accents at the widest part
	_box(self, Vector3(0.012, 0.15, 0.010), Vector3(0.222, 0.70, 0.013), LEAF_DARK, Vector3(0, 0, -8), 0.0, 0.8)
	_box(self, Vector3(0.012, 0.15, 0.010), Vector3(-0.222, 0.70, 0.013), LEAF_DARK, Vector3(0, 0, 8), 0.0, 0.8)
	# ===== 巨扇形态（丈二，整体 2.5 倍）/ giant form, overall 2.5x
	if giant:
		scale = Vector3(2.5, 2.5, 2.5)
