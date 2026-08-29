extends "res://assets/wp_base.gd"
## @id   wp_zhandao
## @name 大环刀 / Nine-Ring Broad Blade
## @category weapon
## @tags 三国,刀,大环刀,九环,铜环,nine-ring dao
## @desc 大环刀：宽背厚脊单刃锥收锋，刀背扣九枚铜环微晃作响，缠绳柄环首。/ Nine-ring broad dao: thick-backed single-edge tapered blade with nine swaying brass rings on the spine, wrapped grip and ring pommel.
## @usage preload("res://assets/wp_zhandao.gd").new()

var _rings: Array[Node3D] = []     ## 铜环摆动组 / swaying ring group
var _ring_phase: Array[float] = []
var _t := 0.0

func _ready() -> void:
	var steel := Color(0.72, 0.74, 0.78)   ## 刃钢 / blade steel
	var brass := Color(0.75, 0.56, 0.2)    ## 铜环 / brass rings
	# ===== 宽刃（四面锥收锋）+ 厚脊 / broad tapered blade with thick spine
	_taper_blade(self, 0.78, 0.17, 0.02, 0.02, steel, Vector3(0, 0.62, 0))
	_box(self, Vector3(0.032, 0.74, 0.03), Vector3(-0.07, 0.58, 0), steel * 0.85)
	# 刀口亮边 / bright cutting edge strip
	_box(self, Vector3(0.014, 0.62, 0.013), Vector3(0.082, 0.55, 0), Color(0.87, 0.89, 0.92))
	# 刀尖上翘角 / upturned tip cap
	_box(self, Vector3(0.05, 0.16, 0.016), Vector3(0.05, 1.0, 0), steel, Vector3(0, 0, -20))
	# ===== 刀背九枚铜环（环孔套住刀脊，_process 微晃）/ nine brass rings around the spine
	for i in range(9):
		var ry := 0.3 + i * 0.075
		var rg := _torus(self, 0.03, 0.008, Vector3(-0.072, ry, 0), brass, Vector3.ZERO, 0.9, 0.3)
		_rings.append(rg)
		_ring_phase.append(i * 0.9)
	# ===== 护手与柄 / guard and grip
	_cyl(self, 0.055, 0.07, 0.035, Vector3(0, 0.2, 0), brass, Vector3.ZERO, 0.9, 0.3, 12)
	_torus(self, 0.05, 0.012, Vector3(0, 0.21, 0), brass, Vector3.ZERO, 0.9, 0.3)
	_grip(self, 0.03, 0.28, Vector3(0, -0.02, 0))
	# 环首 / ring pommel
	_torus(self, 0.034, 0.01, Vector3(0, -0.22, 0), brass, Vector3(90, 0, 0), 0.9, 0.3)
	_sph(self, 0.024, Vector3(0, -0.17, 0), brass, Vector3.ONE, 0.9, 0.3)

func _process(d: float) -> void:
	## 中文：铜环微晃（绕刀脊轻摆作响）/ rings jingle slightly around the spine
	## English: rings jingle slightly around the spine
	_t += d
	for i in range(_rings.size()):
		var rg: Node3D = _rings[i]
		rg.rotation_degrees.x = sin(_t * 6.0 + _ring_phase[i]) * 5.0
		rg.rotation_degrees.z = cos(_t * 4.5 + _ring_phase[i] * 1.3) * 4.0
