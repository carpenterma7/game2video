extends "res://assets/wp_base.gd"
## @id   wp_iron_whip
## @name 铁鞭 / Iron Whip
## @category weapon
## @tags 三国,短兵,鞭,节鞭,硬鞭,铁鞭,iron whip
## @desc 十六节硬铁鞭：鞭身多段圆柱微错位起伏、节间箍环、梢端圆锤，缠绳握把配腕环。/ Sixteen-segment iron whip: knobby offset cylinder segments with joint rings and a rounded tip knob, wrapped grip with a wrist loop.
## @usage preload("res://assets/wp_iron_whip.gd").new()

const SEGS := 16       ## 鞭身节数 / whip segment count
const SEG_H := 0.062   ## 每节高 / segment height
const Y0 := 0.16       ## 鞭身起始高 / whip body start height

func _ready() -> void:
	var iron := Color(0.30, 0.29, 0.33)   ## 黑铁 / dark iron
	var hi := Color(0.55, 0.55, 0.60)     ## 箍环亮铁 / brighter joint rings
	# ===== 握把与镦 / grip and pommel
	_grip(self, 0.03, 0.3, Vector3.ZERO)
	_sph(self, 0.042, Vector3(0, -0.2, 0), iron, Vector3.ONE, 0.7, 0.45)
	_torus(self, 0.03, 0.01, Vector3(0, -0.15, 0), hi, Vector3.ZERO, 0.8, 0.4)
	# 腕环 / wrist loop
	_torus(self, 0.026, 0.007, Vector3(0, -0.27, 0), hi, Vector3(90, 0, 0), 0.8, 0.4)
	# 鞭根箍座 / root collar where whip meets grip
	_cyl(self, 0.038, 0.034, 0.09, Vector3(0, 0.1, 0), hi, Vector3.ZERO, 0.8, 0.4, 10)
	# ===== 十六节鞭身（微错位起伏）/ sixteen knobby offset segments
	for i in range(SEGS):
		var k := i / float(SEGS - 1)   # 向梢收细 / taper toward tip
		var r := 0.034 * (1.0 - k * 0.45)
		var ox := sin(i * 2.399) * 0.007
		var oz := cos(i * 1.7 + 1.0) * 0.005
		_cyl(self, r, r, SEG_H, Vector3(ox, Y0 + (i + 0.5) * SEG_H, oz), iron, Vector3.ZERO, 0.7, 0.45, 10)
		# 节间箍环 / joint ring between segments
		if i < SEGS - 1:
			_torus(self, r * 0.92, 0.006, Vector3(ox, Y0 + (i + 1) * SEG_H, oz), hi, Vector3.ZERO, 0.8, 0.4)
	# ===== 梢端锤头 / tip knob
	_sph(self, 0.028, Vector3(0, Y0 + SEGS * SEG_H + 0.005, 0), iron, Vector3.ONE, 0.7, 0.45)
	_cap(self, 0.012, 0.05, Vector3(0, Y0 + SEGS * SEG_H + 0.05, 0), hi, Vector3.ZERO, 0.8, 0.4)
