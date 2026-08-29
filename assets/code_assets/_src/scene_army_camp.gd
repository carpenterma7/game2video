extends "res://assets/scene_base.gd"
## @id   scene_army_camp
## @name 军营辕门 / Army Camp
## @category scene
## @tags scene,camp,tent,military,battle,bonfire,flag,场景,军营,营帐,辕门,拒马,篝火,军旗
## @desc 连排军帐（锥顶+门帘+拉索）+辕门双杆大旗（_process 飘）+拒马鹿角+中央篝火（火焰跳动+光能闪烁）。
## @usage preload("res://assets/scene_army_camp.gd").new()

## 中文：旗面顶点波动着色器（自由端摆幅更大）/ flag shader — cloth ripple growing toward the free end
## English: flag shader — cloth ripple growing toward the free end
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 flag_col : source_color = vec4(0.62, 0.12, 0.09, 1.0);
void vertex() {
	VERTEX.z += sin(VERTEX.x * 4.5 + TIME * 7.0) * 0.10 * UV.x;
	VERTEX.y += sin(VERTEX.x * 2.5 + TIME * 4.5) * 0.05 * UV.x;
}
void fragment() {
	vec3 col = flag_col.rgb;
	col += flag_col.rgb * 0.35 * smoothstep(0.82, 1.0, UV.x);
	col *= 0.92 + 0.08 * sin(UV.y * 30.0);
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""

const CANVAS := Color(0.72, 0.64, 0.50)
const CANVAS_D := Color(0.58, 0.50, 0.38)
const WOOD_D := Color(0.32, 0.22, 0.13)

var _t := 0.0
var _flag_pivots: Array[Node3D] = []
var _flag_phase: Array[float] = []
var _fires: Array[MeshInstance3D] = []
var _fire_lights: Array[OmniLight3D] = []

func _ready() -> void:
	## 中文：营地、军帐、辕门、拒马与篝火 / camp ground, tents, gate, barricades & bonfire
	## English: camp ground, tents, gate, barricades & bonfire
	_ground(self, 46.0, 30.0, Color(0.42, 0.38, 0.30))
	# 中文：踩实的主通道 / trampled main track
	_box(self, Vector3(30.0, 0.04, 3.2), Vector3(0, 0.02, 1.5), Color(0.48, 0.44, 0.34))
	# 中文：前后两排军帐（位置带随机错落）/ two rows of tents with jittered placement
	for i in range(5):
		_tent(-12.0 + i * 5.0, -2.5, 0.9 + absf(_hash_noise(i * 13, 1)) * 0.3)
	_tent(-9.0, -9.5, 1.0)
	_tent(-1.5, -9.5, 1.05)
	# 中文：辕门——双杆大旗+横枨 / camp gate — twin tall banner poles & crossbar
	for side in [-1.0, 1.0]:
		_cyl(self, 0.06, 0.08, 6.2, Vector3(side * 3.6, 3.1, 6.0), WOOD_D, Vector3.ZERO, 0.0, 0.8, 8)
		_sph(self, 0.12, Vector3(side * 3.6, 6.35, 6.0), Color(0.82, 0.65, 0.2), Vector3.ONE, 0.7, 0.3)
		_flag(side * 3.6, 5.6, 6.0, 2.2, 1.3, Color(0.62, 0.12, 0.09))
	_cyl(self, 0.045, 0.045, 7.4, Vector3(0, 5.5, 6.0), WOOD_D, Vector3(0, 0, 90.0))
	# 中文：拒马鹿角两座 / two cheval-de-frise barricades
	_barricade(-6.8, 4.6)
	_barricade(6.8, 4.6)
	# 中文：中央篝火 / central bonfire
	_bonfire(0.0, 0.0, 1.8)

func _process(d: float) -> void:
	## 中文：旗动+火跳 / banners wave & flames dance
	## English: banners wave & flames dance
	_t += d
	for fi in range(_flag_pivots.size()):
		var piv: Node3D = _flag_pivots[fi]
		var ph: float = _flag_phase[fi]
		piv.rotation_degrees.y = sin(_t * 1.2 + ph) * 15.0
	for ki in range(_fires.size()):
		var f: MeshInstance3D = _fires[ki]
		var k := 1.0 + sin(_t * 11.0 + ki * 2.0) * 0.22 + sin(_t * 17.0 + ki) * 0.12
		f.scale = Vector3(1.0, k, 1.0)
		f.rotation_degrees.y = sin(_t * 5.0 + ki * 1.7) * 6.0
	for li in range(_fire_lights.size()):
		var l: OmniLight3D = _fire_lights[li]
		l.light_energy = 1.8 + sin(_t * 9.0) * 0.5 + sin(_t * 23.0) * 0.2

func _tent(px: float, pz: float, scl: float) -> void:
	## 中文：一顶军帐——锥顶+裙边+半掀门帘+拉索地钉 / one tent — cone, skirt, half-lifted flap, guy ropes & stakes
	## English: one tent — cone, skirt, half-lifted flap, guy ropes & stakes
	var g := Node3D.new()
	g.position = Vector3(px, 0, pz)
	g.scale = Vector3.ONE * scl
	add_child(g)
	_cyl(g, 0.05, 1.35, 1.7, Vector3(0, 1.07, 0), CANVAS, Vector3.ZERO, 0.0, 0.9, 12)
	_cyl(g, 1.35, 1.42, 0.22, Vector3(0, 0.11, 0), CANVAS_D, Vector3.ZERO, 0.0, 0.95, 12)
	# 中文：帐顶尖杆 / apex spire
	_cyl(g, 0.025, 0.035, 0.55, Vector3(0, 2.1, 0), WOOD_D, Vector3.ZERO, 0.0, 0.8, 6)
	# 中文：门帘半掀 / door flap half lifted
	var fp := Node3D.new()
	fp.position = Vector3(-0.38, 0.9, 1.28)
	fp.rotation_degrees = Vector3(-38, 12, 0)
	g.add_child(fp)
	_box(fp, Vector3(0.78, 1.3, 0.05), Vector3(0, -0.4, 0), CANVAS_D)
	# 中文：左右拉索+地钉 / guy ropes to stakes
	for side in [-1.0, 1.0]:
		_cyl(g, 0.008, 0.008, 2.1, Vector3(side * 0.95, 0.95, -0.6), CANVAS_D,
			Vector3(38, side * 34.0, 0), 0.0, 0.9, 4)
		_cyl(g, 0.02, 0.02, 0.22, Vector3(side * 1.55, 0.05, -1.05), WOOD_D, Vector3(0, 0, 30.0), 0.0, 0.8, 5)

func _barricade(px: float, pz: float) -> void:
	## 中文：拒马——交叉木架+横梁+外刺如鹿角 / cheval de frise — crossed frame, beam & outward spikes
	## English: cheval de frise — crossed frame, beam & outward spikes
	var g := Node3D.new()
	g.position = Vector3(px, 0, pz)
	add_child(g)
	for side in [-1.0, 1.0]:
		_cyl(g, 0.05, 0.06, 1.6, Vector3(side * 0.28, 0.72, 0), WOOD_D, Vector3(0, 0, side * 40.0), 0.0, 0.9, 7)
	_cyl(g, 0.05, 0.05, 2.4, Vector3(0, 1.05, 0), WOOD_D, Vector3(0, 0, 90.0), 0.0, 0.9, 7)
	for si in range(6):
		var sx := -0.85 + si * 0.34
		var side := -1.0 if si % 2 == 0 else 1.0
		_cyl(g, 0.018, 0.026, 0.95, Vector3(sx, 0.92, side * 0.3), Color(0.36, 0.27, 0.17),
			Vector3(-side * 62.0, 0, 0), 0.0, 0.8, 5)

func _bonfire(px: float, pz: float, scl: float) -> void:
	## 中文：篝火——石圈+柴堆+三层火舌+余烬+点光 / bonfire — stone ring, log teepee, flames, embers & light
	## English: bonfire — stone ring, log teepee, flames, embers & light
	var g := Node3D.new()
	g.position = Vector3(px, 0, pz)
	g.scale = Vector3.ONE * scl
	add_child(g)
	# 中文：石圈 / stone ring
	for k in range(7):
		var a := k * TAU / 7.0
		_sph(g, 0.16, Vector3(cos(a) * 0.78, 0.1, sin(a) * 0.78), Color(0.46, 0.44, 0.40),
			Vector3(1.2, 0.8, 1.0))
	# 中文：柴堆（四根斜架）/ log teepee of four leaning logs
	for k in range(4):
		var a := k * TAU / 4.0 + 0.4
		var lg := _cyl(g, 0.05, 0.06, 1.15, Vector3(cos(a) * 0.28, 0.5, sin(a) * 0.28), WOOD_D,
			Vector3(0, rad_to_deg(-a), 62.0), 0.0, 0.9, 6)
		lg.scale = Vector3(1.0, 1.0, 0.9)
	# 中文：三层火舌（外橙内亮）/ three flame tongues, orange rind bright core
	var fcols: Array[Color] = [
		Color(1.0, 0.45, 0.12), Color(1.0, 0.68, 0.22), Color(1.0, 0.9, 0.55),
	]
	var fhs: Array[float] = [1.15, 0.8, 0.5]
	for k in range(3):
		var fm := _cyl(g, 0.02, 0.3 - k * 0.07, fhs[k], Vector3(0, fhs[k] * 0.5 + 0.08, 0), fcols[k])
		fm.material_override = _glow(fcols[k], 2.8)
		_fires.append(fm)
	# 中文：三点余烬 / ember dots
	for k in range(3):
		var em := _sph(g, 0.045, Vector3(-0.3 + k * 0.3, 0.12, 0.25 - k * 0.2), Color(1.0, 0.5, 0.15))
		em.material_override = _glow(Color(1.0, 0.5, 0.15), 2.2)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = 1.8
	l.omni_range = 14.0
	l.position = Vector3(0, 1.2, 0)
	g.add_child(l)
	_fire_lights.append(l)

func _flag(px: float, py: float, pz: float, fw: float, fh: float, col: Color) -> void:
	## 中文：一杆大旗——杆、缨顶与着色器旗面（可摆枢轴）/ one banner — pole, finial & shader cloth on a pivot
	## English: one banner — pole, finial & shader cloth on a pivot
	var piv := Node3D.new()
	piv.position = Vector3(px, py + fh * 0.5, pz)
	add_child(piv)
	var fm := PlaneMesh.new()
	fm.size = Vector2(fw, fh)
	fm.subdivide_width = 12
	fm.subdivide_depth = 8
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLAG_SHADER
	mat.shader = sh
	mat.set_shader_parameter("flag_col", col)
	var fmi := MeshInstance3D.new()
	fmi.mesh = fm
	fmi.rotation_degrees.x = -90.0
	fmi.position = Vector3(fw * 0.5 + 0.1, 0, 0)
	fmi.material_override = mat
	piv.add_child(fmi)
	_flag_pivots.append(piv)
	_flag_phase.append(_hash_noise(int(px * 9.0), 3) * TAU)
