class_name Cockpit
extends Node3D
## Tablero y retrovisores de la moto (espacio local del chasis, -Z delante, el piloto mira hacia -Z).
## Tablero digital (TFT) atornillado a la tija sobre el manillar: barra de rpm segmentada con zona roja
## de la ficha, velocidad grande, marcha y testigo de cambio. Retrovisores cortos anclados a los puños,
## con cristal que muestra la imagen trasera real (cámara sin la capa del piloto).

const RIDER_LAYER: int = 1 << 9      ## capa visual 10: el piloto (la cámara del retrovisor no la ve)

var mirrors: Node3D
var mirror_viewport: SubViewport
var mirror_camera: Camera3D
var _screen_mat: ShaderMaterial
var _speed: Label3D
var _gear: Label3D
var _rpm: Label3D
var _lamp_mat: StandardMaterial3D
var _max_rpm: float = 12000.0
var _shift_frac: float = 0.92
var _rpm_shown: float = 0.0
var _blink: float = 0.0
## Ojos del piloto (espacio del chasis): el tablero y los espejos se orientan hacia ellos.
var eye: Vector3 = Vector3.ZERO
var dash_pos: Vector3


static var _screen_shader: Shader
static var _mirror_shader: Shader


## Tablero digital pegado a la tija: `bars` es el centro del manillar.
func build_dash(bars: Vector3, moto: MotoData) -> void:
	_max_rpm = maxf(moto.max_rpm, 1000.0)
	_shift_frac = clampf(moto.rev_limit_rpm / _max_rpm * 0.97, 0.5, 0.99)
	var plastic := _mat(Color(0.02, 0.02, 0.024), 0.0, 0.5)
	var alu := _mat(Color(0.3, 0.31, 0.33), 0.85, 0.35)
	# Manillar bajo (deportivas/drag): el tablero sube en un soporte sobre la pipa, como en las motos reales.
	var pos: Vector3 = bars + Vector3(0, 0.075, -0.05)
	if eye != Vector3.ZERO:
		# Manillar alto (ape/chopper): el tablero va en la tija, por debajo de los ojos.
		pos.y = minf(pos.y, eye.y - 0.33)
		# Manillar muy cerca del piloto (cruiser/scooter): adelanta el tablero sobre la pipa.
		pos.z = minf(pos.z, eye.z - 0.5)
	dash_pos = pos
	var dash := Node3D.new()
	dash.position = pos
	dash.basis = Basis.looking_at(pos - eye, Vector3.UP) if eye != Vector3.ZERO else Basis.from_euler(Vector3(deg_to_rad(-40), 0, 0))
	add_child(dash)
	# Soporte: placa corta desde la tija hasta la carcasa (queda unido a la moto).
	# Base atornillada a la tija: la carcasa apoya directamente sobre ella (sin poste).
	_mi(self, _box(Vector3(0.08, 0.06, 0.06)), alu, pos + Vector3(0, -0.05, -0.012))
	# Carcasa con visera.
	var shell := _mi(dash, _capsule_x(0.042, 0.17), plastic, Vector3(0, 0, -0.018), Vector3(0, 0, 90))
	shell.scale = Vector3(1.0, 1.0, 0.5)
	_mi(dash, _box(Vector3(0.15, 0.006, 0.03)), plastic, Vector3(0, 0.041, -0.002), Vector3(-20, 0, 0))
	# Pantalla TFT.
	var screen := QuadMesh.new()
	screen.size = Vector2(0.136, 0.064)
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = _screen()
	_screen_mat.set_shader_parameter("red_from", moto.rev_limit_rpm / _max_rpm * 0.97)
	_mi(dash, screen, _screen_mat, Vector3(0, 0, 0.0035))
	_speed = _label(dash, "0", 150, Vector3(-0.012, -0.008, 0.005))
	_speed.modulate = Color(0.92, 0.97, 1.0)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label(dash, "km/h", 34, Vector3(0.002, -0.018, 0.005)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gear = _label(dash, "N", 120, Vector3(0.045, -0.006, 0.005))
	_gear.modulate = Color(1.0, 0.62, 0.1)
	_rpm = _label(dash, "0", 30, Vector3(-0.05, -0.022, 0.005))
	_rpm.modulate = Color(0.55, 0.75, 0.82)
	# Testigo de cambio sobre la pantalla.
	_lamp_mat = _mat(Color(0.25, 0.03, 0.02), 0.0, 0.3)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.08, 0.03)
	_lamp_mat.emission_energy_multiplier = 0.0
	_mi(dash, _box(Vector3(0.03, 0.004, 0.004)), _lamp_mat, Vector3(0, 0.036, 0.003))


func update(t: MotoTelemetry, delta: float) -> void:
	if _screen_mat == null:
		return
	var frac: float = clampf(t.rpm / _max_rpm, 0.0, 1.0)
	_rpm_shown = lerpf(_rpm_shown, frac, 1.0 - exp(-delta * 25.0))
	_screen_mat.set_shader_parameter("rpm", _rpm_shown)
	_speed.text = str(roundi(t.speed * 3.6))
	_gear.text = "N" if t.gear <= 0 else str(t.gear)
	_rpm.text = "%d rpm" % (roundi(t.rpm / 100.0) * 100)
	_blink += delta
	var on: bool = frac >= _shift_frac and fmod(_blink, 0.12) < 0.07
	_lamp_mat.emission_energy_multiplier = 6.0 if on else 0.0


## Retrovisores cortos anclados junto a los puños. `grip_half` es la mitad del ancho de puños.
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
		var glass := ShaderMaterial.new()
		glass.shader = _mirror()
		glass.set_shader_parameter("view_tex", mirror_viewport.get_texture())
		glass.set_shader_parameter("shift", side * 0.2)
		# Abrazadera junto al puño y brazo mínimo (~5 cm): el espejo queda pegado al manillar.
		# Con manillar bajo los espejos van en anclajes de carenado más altos y adelantados.
		var clamp_pos: Vector3 = bars + Vector3(side * (grip_half - 0.09), 0.01, -0.005)
		var head: Vector3 = clamp_pos + Vector3(side * 0.075, 0.05, -0.01)
		if eye != Vector3.ZERO and eye.z - head.z < 0.5:
			# Manillar cerca del piloto: brazo corto inclinado hacia delante (como en cruiser/scooter).
			head = clamp_pos + Vector3(side * 0.05, 0.075, -0.1)
		if eye != Vector3.ZERO:
			# Que no se salga de pantalla por los lados: se mete hacia dentro con su abrazadera (brazo siempre corto).
			var max_x: float = maxf(eye.z - head.z, 0.2) * 0.55
			if absf(head.x) > max_x:
				var dx: float = side * (absf(head.x) - max_x)
				head.x -= dx
				clamp_pos.x -= dx
		_mi(mirrors, _cyl(0.013, 0.026), stalk_mat, clamp_pos, Vector3(0, 0, 90))
		_rod(mirrors, clamp_pos, head - Vector3(side * 0.04, 0.0, 0.0), 0.007, stalk_mat)
		var pod := Node3D.new()
		pod.position = head
		var look: Vector3 = head - eye if eye != Vector3.ZERO else Vector3(0, 0, -1)
		pod.basis = Basis.looking_at(look, Vector3.UP)
		mirrors.add_child(pod)
		var shell := _mi(pod, _capsule_x(0.033, 0.125), housing, Vector3(0, 0, -0.012), Vector3(0, 0, 90))
		shell.scale = Vector3(1.0, 1.0, 0.5)
		var face := QuadMesh.new()
		face.size = Vector2(0.118, 0.06)
		_mi(pod, face, glass, Vector3(0, 0, 0.0055))


## Coloca la cámara del retrovisor (llamar cada vez que se actualiza la imagen).
func aim_mirror(body: Node3D, bars: Vector3) -> void:
	mirror_camera.global_transform = body.global_transform * Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-4), PI, 0)), bars + Vector3(0, 0.22, 0.25))


## Pone todo el piloto en su capa (no aparece en el retrovisor).
static func tag_rider(rider: Node) -> void:
	for n in rider.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = RIDER_LAYER


static func _screen() -> Shader:
	if _screen_shader == null:
		_screen_shader = Shader.new()
		_screen_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float rpm = 0.0;
uniform float red_from = 0.9;
void fragment() {
	vec2 uv = UV;
	// Esquinas redondeadas.
	vec2 q = abs(uv - 0.5) * vec2(0.136, 0.064) - vec2(0.062, 0.026);
	if (length(max(q, 0.0)) > 0.006) discard;
	vec3 col = mix(vec3(0.01, 0.02, 0.03), vec3(0.03, 0.06, 0.08), uv.y);
	// Barra de rpm segmentada (fila superior): 30 segmentos que crecen en altura.
	if (uv.y < 0.3 && uv.x > 0.05 && uv.x < 0.95) {
		float x = (uv.x - 0.05) / 0.9;
		float seg = floor(x * 30.0);
		float f = (seg + 0.5) / 30.0;
		float in_seg = fract(x * 30.0);
		float h = 0.08 + 0.17 * f;
		if (in_seg > 0.15 && in_seg < 0.85 && uv.y > 0.28 - h) {
			vec3 lit = f >= red_from ? vec3(1.0, 0.1, 0.06) : (f > red_from - 0.2 ? vec3(1.0, 0.7, 0.1) : vec3(0.2, 0.85, 1.0));
			col = f <= rpm ? lit * 1.6 : lit * 0.12;
		}
	}
	// Línea separadora.
	if (abs(uv.y - 0.34) < 0.008 && uv.x > 0.05 && uv.x < 0.95) col = vec3(0.15, 0.25, 0.3);
	ALBEDO = col;
}
"""
	return _screen_shader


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
