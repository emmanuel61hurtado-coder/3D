class_name Cockpit
extends Node3D
## Tablero y retrovisores de la moto (espacio local del chasis, -Z delante, el piloto mira hacia -Z).
## Tablero: cuentarrevoluciones analógico con aguja real, zona roja según la ficha y pantalla LCD
## con velocidad y marcha; testigo de cambio. Retrovisores: carcasa ovalada, brazo con rótula y cristal
## que muestra la imagen trasera real (cámara sin la capa del piloto, para que no se vea el casco).

const RIDER_LAYER: int = 1 << 9      ## capa visual 10: el piloto (la cámara del retrovisor no la ve)
const SWEEP_DEG: float = 260.0       ## recorrido de la aguja

var mirrors: Node3D
var mirror_viewport: SubViewport
var mirror_camera: Camera3D
var _needle: Node3D
var _speed: Label3D
var _gear: Label3D
var _lamp_mat: StandardMaterial3D
var _max_rpm: float = 12000.0
var _shift_frac: float = 0.92
var _needle_angle: float = 0.0
var _blink: float = 0.0
## Ojos del piloto (espacio del chasis): tablero y espejos se encuadran igual en todas las motos.
var eye: Vector3 = Vector3.ZERO


static var _gauge_shader: Shader
static var _mirror_shader: Shader


## Tablero sobre la tija: `bars` es el centro del manillar.
func build_dash(bars: Vector3, moto: MotoData) -> void:
	_max_rpm = maxf(moto.max_rpm, 1000.0)
	_shift_frac = clampf(moto.rev_limit_rpm / _max_rpm * 0.97, 0.5, 0.99)
	var dash := Node3D.new()
	dash.position = Vector3(0, maxf(eye.y - 0.40, bars.y + 0.04), minf(eye.z - 0.5, bars.z + 0.02))
	dash.rotation_degrees.x = -38.0           # cara hacia los ojos del piloto
	dash.scale = Vector3.ONE * 1.35
	add_child(dash)
	var plastic := _mat(Color(0.025, 0.025, 0.03), 0.0, 0.55)
	var alu := _mat(Color(0.62, 0.63, 0.66), 0.9, 0.3)
	# Carcasa: cuerpo trasero redondeado + soporte a la tija.
	var shell := _mi(dash, _capsule_x(0.05, 0.2), plastic, Vector3(0.0, 0.0, -0.032), Vector3(0, 0, 90))
	shell.scale = Vector3(1.0, 1.0, 0.55)
	_mi(dash, _cyl(0.008, 0.07), alu, Vector3(0, -0.04, -0.045), Vector3(40, 0, 0))
	# Cuentarrevoluciones.
	var tach := Vector3(-0.042, 0.0, 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.043
	ring.outer_radius = 0.05
	ring.rings = 24
	ring.ring_segments = 8
	_mi(dash, ring, alu, tach + Vector3(0, 0, 0.002), Vector3(90, 0, 0))
	var face := QuadMesh.new()
	face.size = Vector2(0.088, 0.088)
	var fm := ShaderMaterial.new()
	fm.shader = _gauge()
	fm.set_shader_parameter("majors", int(ceil(_max_rpm / 1000.0)))
	fm.set_shader_parameter("max_rpm", _max_rpm)
	fm.set_shader_parameter("red_from", moto.rev_limit_rpm / _max_rpm * 0.97)
	fm.set_shader_parameter("sweep", deg_to_rad(SWEEP_DEG))
	_mi(dash, face, fm, tach + Vector3(0, 0, 0.0))
	var step: int = 2 if _max_rpm > 9000.0 else 1
	for k in range(0, int(_max_rpm / 1000.0) + 1, step):
		var a: float = deg_to_rad(-SWEEP_DEG * 0.5 + SWEEP_DEG * (k * 1000.0 / _max_rpm))
		var num := _label(dash, str(k), 40, tach + Vector3(sin(a), cos(a), 0.0) * 0.026 + Vector3(0, 0, 0.002))
		num.modulate = Color(1.0, 0.25, 0.2) if k * 1000.0 >= moto.rev_limit_rpm * 0.97 else Color(0.92, 0.93, 0.95)
	_label(dash, "x1000 r/min", 16, tach + Vector3(0, -0.018, 0.002)).modulate = Color(0.6, 0.62, 0.66)
	_needle = Node3D.new()
	_needle.position = tach + Vector3(0, 0, 0.003)
	dash.add_child(_needle)
	var needle_mat := _mat(Color(1.0, 0.35, 0.05), 0.0, 0.4)
	needle_mat.emission_enabled = true
	needle_mat.emission = Color(1.0, 0.3, 0.05)
	needle_mat.emission_energy_multiplier = 1.5
	_mi(_needle, _box(Vector3(0.0022, 0.038, 0.0012)), needle_mat, Vector3(0, 0.014, 0))
	_mi(_needle, _cyl(0.0055, 0.003), plastic, Vector3(0, 0, 0.001), Vector3(90, 0, 0))
	# Pantalla LCD (velocidad y marcha).
	var lcd := Vector3(0.045, -0.004, 0.0)
	_mi(dash, _box(Vector3(0.078, 0.056, 0.012)), alu, lcd + Vector3(0, 0, -0.005))
	var screen := QuadMesh.new()
	screen.size = Vector2(0.07, 0.048)
	var sm := _mat(Color(0.02, 0.05, 0.06), 0.0, 0.15)
	sm.emission_enabled = true
	sm.emission = Color(0.02, 0.09, 0.11)
	_mi(dash, screen, sm, lcd + Vector3(0, 0, 0.0015))
	_speed = _label(dash, "0", 64, lcd + Vector3(-0.006, 0.004, 0.003))
	_speed.modulate = Color(0.85, 0.97, 1.0)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label(dash, "km/h", 14, lcd + Vector3(0.022, -0.004, 0.003)).modulate = Color(0.55, 0.75, 0.8)
	_gear = _label(dash, "N", 40, lcd + Vector3(0.023, 0.011, 0.003))
	_gear.modulate = Color(1.0, 0.6, 0.1)
	_label(dash, "MARCHA", 9, lcd + Vector3(0.023, -0.016, 0.003)).modulate = Color(0.55, 0.75, 0.8)
	# Testigo de cambio.
	_lamp_mat = _mat(Color(0.25, 0.03, 0.02), 0.0, 0.3)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.08, 0.03)
	_lamp_mat.emission_energy_multiplier = 0.0
	_mi(dash, _sphere(0.0045), _lamp_mat, Vector3(0.0, 0.04, 0.0))


func update(t: MotoTelemetry, delta: float) -> void:
	if _needle == null:
		return
	var target: float = clampf(t.rpm / _max_rpm, 0.0, 1.0)
	_needle_angle = lerpf(_needle_angle, target, 1.0 - exp(-delta * 30.0))     # inercia de aguja
	_needle.rotation.z = -deg_to_rad(-SWEEP_DEG * 0.5 + SWEEP_DEG * _needle_angle)
	_speed.text = str(roundi(t.speed * 3.6))
	_gear.text = "N" if t.gear <= 0 else str(t.gear)
	_blink += delta
	var on: bool = target >= _shift_frac and fmod(_blink, 0.12) < 0.07
	_lamp_mat.emission_energy_multiplier = 5.0 if on else 0.0


## Retrovisores realistas a ambos lados del manillar. `grip_half` es la mitad del ancho de puños.
func build_mirrors(bars: Vector3, grip_half: float) -> void:
	mirrors = Node3D.new()
	add_child(mirrors)
	mirror_viewport = SubViewport.new()
	mirror_viewport.size = Vector2i(256, 128)
	mirror_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror_viewport.positional_shadow_atlas_size = 0
	mirror_viewport.mesh_lod_threshold = 8.0
	add_child(mirror_viewport)
	mirror_camera = Camera3D.new()
	mirror_camera.fov = 34.0
	mirror_camera.near = 0.3
	mirror_camera.far = 400.0
	mirror_camera.cull_mask = 0xFFFFF & ~RIDER_LAYER
	mirror_viewport.add_child(mirror_camera)
	var housing := _mat(Color(0.03, 0.03, 0.035), 0.2, 0.32)
	var stalk_mat := _mat(Color(0.05, 0.05, 0.055), 0.6, 0.35)
	for side in [-1.0, 1.0]:
		# Cada espejo muestra su lado de la imagen trasera.
		var glass := ShaderMaterial.new()
		glass.shader = _mirror()
		glass.set_shader_parameter("view_tex", mirror_viewport.get_texture())
		glass.set_shader_parameter("shift", side * 0.2)
		var clamp_pos: Vector3 = bars + Vector3(side * (grip_half - 0.09), 0.015, -0.01)
		# Cabeza del espejo a la vista: ~40 cm bajo los ojos y 60 cm por delante, fuera de los puños.
		var head := Vector3(side * (grip_half + 0.06), maxf(eye.y - 0.40, clamp_pos.y + 0.08), minf(eye.z - 0.6, clamp_pos.z))
		var knuckle: Vector3 = clamp_pos.lerp(head, 0.65) + Vector3(-side * 0.03, 0.0, 0.0)
		_mi(mirrors, _cyl(0.012, 0.022), stalk_mat, clamp_pos, Vector3(0, 0, 90))
		_rod(mirrors, clamp_pos, knuckle, 0.0055, stalk_mat)
		_mi(mirrors, _sphere(0.009), stalk_mat, knuckle)
		_rod(mirrors, knuckle, head + Vector3(-side * 0.035, -0.012, -0.012), 0.005, stalk_mat)
		var pod := Node3D.new()
		pod.position = head
		pod.rotation_degrees = Vector3(-4.0, side * -10.0, side * -6.0)
		mirrors.add_child(pod)
		var shell := _mi(pod, _capsule_x(0.036, 0.135), housing, Vector3(0, 0, -0.012), Vector3(0, 0, 90))
		shell.scale = Vector3(1.0, 1.0, 0.5)
		var face := QuadMesh.new()
		face.size = Vector2(0.126, 0.064)
		_mi(pod, face, glass, Vector3(0, 0, 0.0065))


## Coloca la cámara del retrovisor (llamar cada vez que se actualiza la imagen).
func aim_mirror(body: Node3D, bars: Vector3) -> void:
	mirror_camera.global_transform = body.global_transform * Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-4), PI, 0)), bars + Vector3(0, 0.22, 0.25))


## Pone todo el piloto en su capa (no aparece en el retrovisor).
static func tag_rider(rider: Node) -> void:
	for n in rider.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = RIDER_LAYER


static func _gauge() -> Shader:
	if _gauge_shader == null:
		_gauge_shader = Shader.new()
		_gauge_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform int majors = 12;
uniform float max_rpm = 12000.0;
uniform float red_from = 0.9;
uniform float sweep = 4.537;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.x, p.y);                       // 0 arriba, horario positivo
	float f = (a + sweep * 0.5) / sweep;             // 0..1 sobre el recorrido
	vec3 col = mix(vec3(0.015, 0.016, 0.02), vec3(0.05, 0.055, 0.065), smoothstep(1.0, 0.0, r));
	bool in_arc = f >= 0.0 && f <= 1.0;
	float rpm_k = f * max_rpm / 500.0;               // medios millares
	float d = abs(fract(rpm_k + 0.5) - 0.5) * 500.0 / max_rpm * sweep * r;   // distancia angular en unidades de radio
	bool major = mod(floor(rpm_k + 0.5), 2.0) < 0.5;
	float tick_w = major ? 0.022 : 0.012;
	float tick_in = major ? 0.76 : 0.84;
	if (in_arc && r > tick_in && r < 0.95 && d < tick_w) {
		col = f >= red_from ? vec3(1.0, 0.12, 0.08) : vec3(0.92, 0.93, 0.95);
	}
	if (in_arc && f >= red_from && r > 0.95 && r < 0.99) col = vec3(0.85, 0.06, 0.04);
	ALBEDO = col;
}
"""
	return _gauge_shader


static func _mirror() -> Shader:
	if _mirror_shader == null:
		_mirror_shader = Shader.new()
		_mirror_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D view_tex : source_color, filter_linear;
uniform float shift = 0.0;
void fragment() {
	// Óvalo (rectángulo de esquinas muy redondeadas) con borde cromado fino.
	vec2 p = (UV - 0.5) * vec2(2.0, 2.0);
	float e = length(max(abs(p * vec2(0.063, 0.032)) - vec2(0.031, 0.0), 0.0)) / 0.032;
	if (e > 1.0) discard;
	vec3 img = texture(view_tex, vec2(1.0 - (UV.x * 0.6 + 0.2 + shift), UV.y)).rgb * vec3(0.8, 0.83, 0.88);
	img += vec3(0.05, 0.06, 0.07) * (1.0 - UV.y);    // leve reflejo del cielo
	ALBEDO = e > 0.93 ? vec3(0.6, 0.62, 0.66) : img;
}
"""
	return _mirror_shader


func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = from.distance_to(to) + radius * 2.0
	m.radial_segments = 10
	m.rings = 2
	var mi := _mi(parent, m, mat, (from + to) * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))


func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _label(parent: Node3D, text: String, size: int, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.00018
	l.outline_size = 0
	l.position = pos
	l.double_sided = false
	parent.add_child(l)
	return l


## Cápsula (eje Y); se tumba en X girando el nodo 90° en Z.
func _capsule_x(radius: float, length: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = length
	m.radial_segments = 20
	m.rings = 6
	return m


func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cyl(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 1
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m
