extends "res://assets/char_base.gd"
## @id   char_honghaier
## @name 红孩儿 / Red Boy
## @category character
## @tags 西游,圣婴大王,红孩儿,冲天鬏,红肚兜,三昧真火,火尖枪
## @desc 圣婴大王红孩儿：孩童身量、红色冲天鬏、红肚兜金边、面若傅粉，脚畔三昧真火小火苗簇簇，手持火尖枪。Red Boy the Sage Infant: child build, red topknots, red belly bib with gold trim, rosy face, samadhi fire flames flickering at his feet, wielding the Fire-Tipped Spear.
## @usage preload("res://assets/char_honghaier.gd").new()

@export var armed := true  ## 自动佩戴火尖枪 / auto-wield the Fire-Tipped Spear

func _define() -> Dictionary:
	## 中文：体型容貌——孩童身量大头、红发冲天鬏、红肚兜
	## English: body & face — child build with big head, red hair
	##          topknots, red belly bib
	return {
		"height": 1.20, "bulk": 0.85, "shoulder_w": 0.9, "head_scale": 1.20,
		"skin": Color(0.95, 0.78, 0.66),
		"robe": Color(0.72, 0.12, 0.08), "robe2": Color(0.42, 0.06, 0.05),
		"armor_on": false,
		"hair": Color(0.52, 0.13, 0.08),
		"belt_metal": Color(0.86, 0.67, 0.25),
		"beard": "none", "brow": "thin", "eye": "round",
		"headwear": "none",
	}

var _flames: Array[MeshInstance3D] = []  ## 火苗引用（闪烁用）/ flame refs for flicker

func _extra_costume(r: Dictionary) -> void:
	## 中文：专属部件——红色冲天鬏×2（鬏球+尖锥+红绳）、
	##      红肚兜金边×2 与肩带×2、脚下三昧真火火苗×3
	##      （外焰+焰心+焰尖，发光材质）。
	## English: signature parts — red topknots ×2 (bun + spike +
	##          red cord), belly-bib gold trim ×2 and straps ×2,
	##          samadhi fire flames ×3 at his feet (outer flame +
	##          core + tip, emissive).
	var H := float(C["height"])
	var hr := H * 0.062 * float(C["head_scale"])
	var hair: Color = C["hair"]
	var red := Color(0.75, 0.12, 0.08)
	var gold := Color(0.87, 0.68, 0.26)
	# —— 红色冲天鬏 ×2 / red topknots ×2 ——
	for side in [-1.0, 1.0]:
		_sph(r["head"], hr * 0.22, Vector3(side * hr * 0.28, hr * 1.5, -hr * 0.15), hair, Vector3(1.0, 0.85, 1.0))
		_cyl(r["head"], 0.012, 0.002, hr * 0.3, Vector3(side * hr * 0.28, hr * 1.72, -hr * 0.15), hair, Vector3(0, 0, side * 10), 0.0, 0.8, 6)
		_torus(r["head"], hr * 0.12, hr * 0.035, Vector3(side * hr * 0.28, hr * 1.36, -hr * 0.15), red, Vector3(90, 0, 0), 0.0, 0.85)
	# —— 红肚兜金边 ×2 + 肩带 ×2 / bib gold trim + straps ——
	_box(r["chest"], Vector3(H * 0.018, H * 0.12, 0.005), Vector3(-H * 0.028, H * 0.005, H * 0.072), gold, Vector3(0, 0, 22), 0.8, 0.4)
	_box(r["chest"], Vector3(H * 0.018, H * 0.12, 0.005), Vector3(H * 0.028, H * 0.005, H * 0.072), gold, Vector3(0, 0, -22), 0.8, 0.4)
	_box(r["chest"], Vector3(H * 0.012, H * 0.1, 0.005), Vector3(-H * 0.05, H * 0.07, H * 0.045), red, Vector3(0, 0, 30), 0.0, 0.85)
	_box(r["chest"], Vector3(H * 0.012, H * 0.1, 0.005), Vector3(H * 0.05, H * 0.07, H * 0.045), red, Vector3(0, 0, -30), 0.0, 0.85)
	# —— 脚下三昧真火火苗 ×3 / samadhi flames ×3 at the feet ——
	for k in range(3):
		var fx: float = [-0.14, 0.14, 0.02][k]
		var fz: float = [0.1, 0.09, 0.18][k]
		var outer := _sph(r["root"], 0.05, Vector3(fx, 0.045, fz), Color(1.0, 0.35, 0.08), Vector3(1.0, 0.75, 1.0))
		outer.material_override = _emissive(Color(1.0, 0.35, 0.08))
		var core := _sph(r["root"], 0.024, Vector3(fx, 0.05, fz), Color(1.0, 0.85, 0.4), Vector3(1.0, 0.75, 1.0))
		core.material_override = _emissive(Color(1.0, 0.85, 0.4))
		var tip := _cyl(r["root"], 0.018, 0.001, 0.09, Vector3(fx, 0.1, fz), Color(0.95, 0.3, 0.1), Vector3(0, 0, fx * 60), 0.0, 0.6, 6)
		tip.material_override = _emissive(Color(0.95, 0.3, 0.1))
		_flames.append(outer)
		_flames.append(core)
	# —— 武器：火尖枪（孩童持枪缩小）/ auto-wield the Fire-Tipped Spear ——
	if armed:
		var w := load("res://assets/wp_fire_spear.gd")
		if w:
			var wp: Node3D = w.new()
			wp.scale = Vector3(0.75, 0.75, 0.75)
			weapon_anchor.add_child(wp)

func _process(d: float) -> void:
	## 中文：基类姿态之上叠加火苗闪烁 / base pose plus flame flicker
	super._process(d)
	var t := Time.get_ticks_msec() * 0.001
	for i in range(_flames.size()):
		var k := 1.0 + sin(t * 6.0 + i * 1.9) * 0.15
		_flames[i].scale = Vector3(k, 1.0 / k * 0.75 + 0.25, k)

func _emissive(col: Color, energy := 2.2) -> StandardMaterial3D:
	## 中文：发光材质（char_base 无 _glow，本地实现）
	## English: emissive material (local impl; char_base has no _glow)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
