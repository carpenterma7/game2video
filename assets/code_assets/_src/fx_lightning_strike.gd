extends "res://assets/fx_base.gd"
## @id   fx_lightning_strike
## @name 雷电霹雳 / Lightning Strike
## @category fx
## @tags fx,lightning,thunder,storm,特效,雷电,霹雳,闪电
## @desc 锯齿闪电自天而降，落雷白闪、电弧残枝斜出、紫光电环扩散、地面灼痕。/ A jagged bolt strikes from the sky with a white impact flash, branch arcs, an expanding violet ring and a scorch mark.
## @usage var fx := preload("res://assets/fx_lightning_strike.gd").new(); fx.position = strike_point; add_child(fx)

func _ready() -> void:
	life = 1.3
	var white := Color(0.92, 0.94, 1.0)
	var pale := Color(0.85, 0.88, 1.0)
	var violet := Color(0.72, 0.5, 1.0)
	# ===== 主闪电折线（天降 6 段）/ main jagged bolt from the sky (6 segments)
	var pts: Array[Vector3] = [Vector3(0, 6.5, 0)]
	var zig := [0.55, -0.7, 0.45, -0.5, 0.3]
	for i in range(5):
		var off: float = zig[i]
		pts.append(Vector3(off, 6.5 - (i + 1) * 1.15, 0))
	pts.append(Vector3(0, 0, 0))
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := b - a
		var ln := seg.length()
		var bx := _box(self, Vector3(0.07, ln, 0.07), (a + b) * 0.5, white)
		bx.material_override = _glow(white, 4.0)
		bx.rotation.z = atan2(-seg.x, seg.y)
	# ===== 电弧残枝 ×2 / two branch arcs
	_branch(Vector3(0.55, 5.35, 0), 1.0)
	_branch(Vector3(0.3, 0.75, 0), -1.0)
	# ===== 落雷白闪 / ground white flash
	_flash(self, Vector3(0, 0.4, 0), 1.1, Color(1.0, 1.0, 1.0), 0.3)
	# ===== 冲击环（白+紫错峰）/ shock rings, white then violet
	_ring(self, Vector3(0, 0.05, 0), 3.2, white, 0.45, Vector3(0, 1, 0), 0.14)
	var pr := _torus(self, 0.2, 0.1, Vector3(0, 0.05, 0), violet)
	pr.material_override = _glow(violet, 2.2)
	pr.scale = Vector3.ONE * 0.4
	var tw := create_tween()
	tw.tween_interval(0.18)
	tw.tween_property(pr, "scale", Vector3.ONE * 8.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pr.material_override, "albedo_color:a", 0.0, 0.6)
	# ===== 灼痕 / scorch mark
	var sc := _cyl(self, 0.5, 0.62, 0.02, Vector3(0, 0.01, 0), Color(0.08, 0.07, 0.06))
	_fade_out(sc, 1.0, 0.3)
	# ===== 白色细火花 / white flecks
	_sparks(self, Vector3(0, 0.3, 0), 20, pale, 8.0, Vector3(0, -12, 0), 0.5, 0.035)

func _branch(from: Vector3, sdir: float) -> void:
	## 中文：一段电弧残枝（两节细折线）/ a two-segment branch arc
	## English: a two-segment branch arc
	var pale := Color(0.85, 0.88, 1.0)
	var p1 := from + Vector3(sdir * 0.9, -0.7, 0)
	var p2 := p1 + Vector3(sdir * 0.5, -0.75, 0)
	var all_pts: Array[Vector3] = [from, p1, p2]
	for i in range(all_pts.size() - 1):
		var a: Vector3 = all_pts[i]
		var b: Vector3 = all_pts[i + 1]
		var seg := b - a
		var ln := seg.length()
		var bx := _box(self, Vector3(0.045, ln, 0.045), (a + b) * 0.5, pale)
		bx.material_override = _glow(pale, 3.0)
		bx.rotation.z = atan2(-seg.x, seg.y)
