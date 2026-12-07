class_name MotorcycleView
extends Node3D
## Representación 3D: solo refleja la simulación (posición, wheelie, suspensión, vibración).

const TIRE_WIDTH: float = 0.13
const SPOKES: int = 5
const PAINT_SHADER: Shader = preload("res://shaders/vehicle_paint.gdshader")

var first_person_anchor: Node3D
var third_person_anchor: Node3D
var _pivot: Node3D
var _body: Node3D
var _wheels: Array[Node3D] = []
var _hidden_in_fp: Array[Node3D] = []
var _dash: Node3D
var _bars_pos: Vector3
var _tft: DashTFT
var _mirror_vp: SubViewport
var _needle: Node3D
var _speed_label: Label3D
var _gear_label: Label3D
var _shift_lamp: MeshInstance3D
var _moto: MotoData
var _paint: StandardMaterial3D
var _rim: StandardMaterial3D
var _exhaust: StandardMaterial3D
var _naked: Node3D
var _sport: Node3D
var _model_material: ShaderMaterial
var _grip_half_width: float = 0.27
var telemetry := MotoTelemetry.new()      ## estado para animación (solo lectura de la física)
var _animator := MotoAnimator.new()
var _rider: RiderRig


func build(moto: MotoData, look: MotoLook, catalog: CustomizationCatalog, rider_color: Color, rival_variant: bool = false) -> void:
	_moto = moto
	var r: float = moto.wheel_radius_m
	var wb: float = moto.wheelbase_m
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, r, wb * 0.5)
	add_child(_pivot)
	_body = Node3D.new()
	_pivot.add_child(_body)
	_paint = _mat(Color.WHITE, 0.55, 0.22)
	_paint.clearcoat_enabled = true
	_rim = _mat(Color.WHITE, 0.8, 0.3)
	_exhaust = _mat(Color.WHITE, 0.9, 0.2)
	var dark := _mat(Color(0.04, 0.04, 0.05), 0.1, 0.8)
	var metal := _mat(Color(0.55, 0.56, 0.6), 0.9, 0.35)
	var chrome := _mat(Color(0.85, 0.85, 0.88), 1.0, 0.1)
	var suit := _mat(rider_color, 0.0, 0.75)
	var glass := _mat(Color(0.1, 0.12, 0.15, 0.45), 0.0, 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not moto.model_path.is_empty():
		_build_model(moto, moto.rival_model_path if rival_variant and not moto.rival_model_path.is_empty() else moto.model_path, dark, suit, glass)
		apply_look(look, catalog)
		return
	var steer := Vector3(0, 0.6, -wb * 0.8)
	var front := Vector3(0, 0, -wb)
	var swing := Vector3(0, 0.12, -wb * 0.4)
	# Ruedas: neumático toroidal, llanta con radios, disco y pinza
	for i in 2:
		var wheel := Node3D.new()
		wheel.position = Vector3.ZERO if i == 0 else front
		(_pivot if i == 0 else _body).add_child(wheel)
		var tire := TorusMesh.new()
		tire.inner_radius = r - TIRE_WIDTH * 0.55
		tire.outer_radius = r
		tire.rings = 40
		tire.ring_segments = 14
		_part(wheel, tire, dark, Vector3.ZERO, Vector3(0, 0, 90))
		_part(wheel, _cyl(r - TIRE_WIDTH * 0.5, 0.04), _rim, Vector3.ZERO, Vector3(0, 0, 90))
		_part(wheel, _cyl(0.045, 0.14), metal, Vector3.ZERO, Vector3(0, 0, 90))
		for k in SPOKES:
			_part(wheel, _box(Vector3(0.03, r * 1.6, 0.025)), _rim, Vector3(0.025, 0, 0), Vector3(180.0 / SPOKES * k, 0, 0))
		_part(wheel, _cyl(r * 0.55, 0.008), chrome, Vector3(0.07, 0, 0), Vector3(0, 0, 90))
		_wheels.append(wheel)
		_part(_pivot if i == 0 else _body, _box(Vector3(0.05, 0.09, 0.07)), _mat(UITheme.RED, 0.3, 0.4), wheel.position + Vector3(0.09, r * 0.45, 0.1))
	# Basculante, cadena, chasis, horquilla
	for x in [-0.09, 0.09]:
		_beam(_pivot, Vector3(x, 0, 0), swing + Vector3(x, 0, 0), 0.028, metal)
		_beam(_body, swing + Vector3(x, 0, 0), steer + Vector3(x * 0.6, 0, 0), 0.03, metal)
		_beam(_body, swing + Vector3(x, 0.05, 0), Vector3(x, 0.58, -wb * 0.15), 0.022, metal)
		_beam(_body, steer + Vector3(x * 0.9, 0.08, 0), front + Vector3(x * 0.9, 0, 0), 0.028, chrome)
	_beam(_pivot, Vector3(-0.1, 0.03, 0), Vector3(-0.1, 0.1, -wb * 0.4), 0.012, dark)
	_part(_body, _box(Vector3(0.24, 0.04, 0.1)), metal, steer + Vector3(0, 0.1, 0))
	_part(_body, _box(Vector3(0.24, 0.04, 0.1)), metal, steer + Vector3(0, -0.02, 0.0))
	_beam(_body, swing + Vector3(0, 0.02, 0.15), Vector3(0, 0.5, -wb * 0.3), 0.03, _mat(UITheme.ORANGE, 0.5, 0.4))
	# Motor
	var engine := Vector3(0, 0.22, -wb * 0.55)
	_part(_body, _box(Vector3(0.28, 0.24, 0.34)), metal, engine)
	_part(_body, _cyl(0.1, 0.24), metal, engine + Vector3(0, 0.12, -0.08), Vector3(-20, 0, 0))
	for k in 4:
		_part(_body, _cyl(0.125, 0.012), dark, engine + Vector3(0, 0.08 + k * 0.035, -0.07 - k * 0.012), Vector3(-20, 0, 0))
	_part(_body, _cyl(0.09, 0.02), chrome, engine + Vector3(0.15, -0.02, 0.05), Vector3(0, 0, 90))
	# Escape
	_beam(_body, engine + Vector3(0.05, 0.1, -0.2), engine + Vector3(0.12, -0.15, 0), 0.03, _exhaust)
	_beam(_body, engine + Vector3(0.12, -0.15, 0), Vector3(0.16, 0.05, -wb * 0.12), 0.03, _exhaust)
	_part(_body, _cyl(0.065, 0.38), _exhaust, Vector3(0.17, 0.12, 0.02), Vector3(-75, 0, 0))
	# Depósito, asiento, colín, guardabarros
	_part(_body, _sphere(0.2), _paint, Vector3(0, 0.6, -wb * 0.55)).scale = Vector3(1.0, 0.75, 1.5)
	_part(_body, _capsule(0.1, 0.55), dark, Vector3(0, 0.56, -wb * 0.2), Vector3(90, 0, 0)).scale = Vector3(1.15, 1.0, 0.45)
	_part(_body, _sphere(0.15), _paint, Vector3(0, 0.58, 0.05)).scale = Vector3(0.8, 0.55, 1.9)
	_part(_body, _box(Vector3(0.12, 0.04, 0.02)), _mat(UITheme.RED, 0.0, 0.3, true), Vector3(0, 0.6, 0.33))
	_part(_body, _sphere(r + 0.03), _paint, front + Vector3(0, 0.04, 0)).scale = Vector3(0.45, 0.25, 1.0)
	# Carenados intercambiables
	_naked = Node3D.new()
	_body.add_child(_naked)
	_part(_naked, _sphere(0.1), dark, steer + Vector3(0, 0.0, -0.12)).scale = Vector3(1, 1, 0.7)
	_part(_naked, _cyl(0.08, 0.02), _mat(Color("fff6d8"), 0.0, 0.1, true), steer + Vector3(0, 0.0, -0.19), Vector3(90, 0, 0))
	_sport = Node3D.new()
	_body.add_child(_sport)
	_part(_sport, _sphere(0.26), _paint, steer + Vector3(0, -0.06, -0.05)).scale = Vector3(1.05, 1.0, 1.3)
	for x in [-0.07, 0.07]:
		_part(_sport, _sphere(0.045), _mat(Color("fff6d8"), 0.0, 0.1, true), steer + Vector3(x, -0.02, -0.37)).scale = Vector3(1.2, 0.7, 0.5)
	_part(_sport, _box(Vector3(0.3, 0.26, 0.01)), glass, steer + Vector3(0, 0.22, -0.2), Vector3(-35, 0, 0))
	for x in [-0.17, 0.17]:
		_part(_sport, _box(Vector3(0.02, 0.34, 0.5)), _paint, Vector3(x, 0.32, -wb * 0.6), Vector3(-10, 0, 0))
	# Manillar, retrovisores, tablero
	var bars := steer + Vector3(0, 0.13, 0.08)
	_part(_body, _cyl(0.014, 0.62), dark, bars, Vector3(0, 0, 90))
	for x in [-0.27, 0.27]:
		_part(_body, _cyl(0.02, 0.12), dark, bars + Vector3(x, 0, 0), Vector3(0, 0, 90))
		_beam(_body, bars + Vector3(x * 0.8, 0, 0), bars + Vector3(x * 1.15, 0.2, 0.0), 0.006, dark)
		_part(_body, _sphere(0.05), chrome, bars + Vector3(x * 1.15, 0.22, 0)).scale = Vector3(1.4, 0.8, 0.3)
	_rider_and_dash(bars, Vector3(0, 0.66, -wb * 0.14), suit, dark, glass)
	apply_look(look, catalog)


func _rider_and_dash(bars: Vector3, hips: Vector3, suit: StandardMaterial3D, dark: StandardMaterial3D, glass: StandardMaterial3D) -> void:
	var wb: float = _moto.wheelbase_m
	var dash := Node3D.new()
	dash.position = bars + Vector3(0, 0.06, -0.06)
	dash.rotation_degrees.x = -40
	_body.add_child(dash)
	_dash = dash
	_bars_pos = bars
	_part(dash, _box(Vector3(0.26, 0.13, 0.03)), dark, Vector3(0, 0, -0.005))
	_part(dash, _cyl(0.058, 0.01), _mat(Color("101214"), 0.0, 0.3), Vector3(-0.06, 0, 0.012), Vector3(90, 0, 0))
	_needle = Node3D.new()
	_needle.position = Vector3(-0.06, 0, 0.02)
	dash.add_child(_needle)
	_part(_needle, _box(Vector3(0.005, 0.05, 0.003)), _mat(UITheme.ORANGE, 0.0, 0.5, true), Vector3(0, 0.024, 0))
	_speed_label = _label3d(dash, Vector3(0.06, 0.015, 0.02), 40)
	_gear_label = _label3d(dash, Vector3(0.06, -0.032, 0.02), 32)
	_gear_label.modulate = UITheme.ORANGE
	_shift_lamp = _part(dash, _sphere(0.008), _mat(UITheme.RED, 0.0, 0.5), Vector3(0, 0.05, 0.02))
	_rider = RiderRig.new()
	_body.add_child(_rider)
	_rider.build(hips, bars, _grip_half_width, wb, suit, dark, _paint, glass)
	_hidden_in_fp.append_array(_rider.fp_hidden)
	# Cámara de 1.ª persona en los ojos del casco: hereda agachado, inercia y estabilización de la cabeza.
	first_person_anchor = Node3D.new()
	first_person_anchor.position = Vector3(0, 0.12, 0.24)
	first_person_anchor.rotation_degrees.x = -16
	_rider.head.add_child(first_person_anchor)
	var r: float = _moto.wheel_radius_m
	_animator.setup(self, _pivot, _body, _wheels[0], _wheels[1], hips + Vector3(0, -0.04, 0.55),
		Vector3(0.17, 0.05, 0.12), bars + Vector3(0, -0.1, -0.22), r)
	third_person_anchor = Node3D.new()
	third_person_anchor.position = Vector3(0, 1.5, 3.4)
	third_person_anchor.rotation_degrees.x = -12
	_pivot.add_child(third_person_anchor)


func _build_model(moto: MotoData, path: String, dark: StandardMaterial3D, suit: StandardMaterial3D, glass: StandardMaterial3D) -> void:
	var rig: Dictionary = ModelRig.get_rig(path)
	var scale: float = moto.wheelbase_m / rig["wheelbase"]
	_contact_shadow(moto.wheelbase_m)
	_pivot.position = Vector3(0, rig["radius"] * scale, moto.wheelbase_m * 0.5)
	_model_material = ShaderMaterial.new()
	_model_material.shader = PAINT_SHADER
	var source: BaseMaterial3D = rig["material"]
	_model_material.set_shader_parameter("albedo_tex", source.albedo_texture)
	_model_material.set_shader_parameter("normal_tex", source.normal_texture)
	_model_material.set_shader_parameter("orm_tex", source.roughness_texture)
	var body := MeshInstance3D.new()
	body.mesh = rig["body"]
	body.material_override = _model_material
	body.scale = Vector3.ONE * scale
	_body.add_child(body)
	for i in 2:
		var wheel := Node3D.new()
		wheel.position = Vector3.ZERO if i == 0 else Vector3(0, 0, -moto.wheelbase_m)
		(_pivot if i == 0 else _body).add_child(wheel)
		var mi := MeshInstance3D.new()
		mi.mesh = rig["wheel_rear"] if i == 0 else rig["wheel_front"]
		mi.material_override = _model_material
		mi.scale = Vector3.ONE * scale
		wheel.add_child(mi)
		_wheels.append(wheel)
	var grip: Vector3 = rig["grip"] * scale
	var bars := Vector3(0, grip.y - 0.02, grip.z + 0.04)
	_grip_half_width = absf(grip.x) - 0.04
	var seat: Vector3 = rig["seat"] * scale
	_rider_and_dash(bars, seat + Vector3(0, 0.06, 0), suit, dark, glass)


func apply_look(look: MotoLook, catalog: CustomizationCatalog) -> void:
	if _model_material:
		_model_material.set_shader_parameter("paint_color", catalog.paint(look))
		_model_material.set_shader_parameter("paint_amount", 1.0 if _moto.paintable and look.paint_index > 0 else 0.0)
		_paint.albedo_color = catalog.paint(look)
		return
	_paint.albedo_color = catalog.paint(look)
	_rim.albedo_color = catalog.rim(look)
	_exhaust.albedo_color = catalog.exhaust(look)
	_naked.visible = look.fairing_index == CustomizationCatalog.Fairing.NAKED
	_sport.visible = look.fairing_index == CustomizationCatalog.Fairing.SPORT


func set_first_person(enabled: bool) -> void:
	for node in _hidden_in_fp:
		node.visible = not enabled
	if _mirror_vp:
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED


func update_from(sim: MotoSimulation, start_z: float, delta: float, input: DriverInput = null, finished: bool = false) -> void:
	position.z = start_z - sim.distance
	telemetry.sample(sim, input, finished, delta)
	_animator.animate(telemetry, delta)
	_rider.animate(telemetry, _animator.pitch, delta)
	_needle.rotation.z = lerpf(deg_to_rad(120), deg_to_rad(-120), telemetry.rpm_frac)
	_speed_label.text = "%d" % roundi(sim.speed * 3.6)
	_gear_label.text = str(sim.transmission.gear)
	(_shift_lamp.material_override as StandardMaterial3D).emission_enabled = sim.engine.rpm >= _moto.auto_shift_rpm
	if _tft:
		_tft.feed(roundi(sim.speed * 3.6), sim.engine.rpm, sim.transmission.gear, sim.distance)
	if _mirror_vp:
		var cam: Camera3D = _mirror_vp.get_meta(&"cam")
		cam.global_transform = _body.global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-3), PI, 0)), _bars_pos + Vector3(0, 0.3, 0.1))


## Cabina realista para la moto del jugador: pantalla TFT dibujada en un SubViewport sobre el tablero
## y retrovisores con imagen real (cámara trasera de baja resolución, solo activa en 1.ª persona).
func enable_cockpit() -> void:
	for n in _dash.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			n.visible = false
		elif n is MeshInstance3D:
			(n as MeshInstance3D).material_override = _mat(Color(0.015, 0.015, 0.018), 0.2, 0.35)
	for n in [_needle, _speed_label, _gear_label, _shift_lamp]:
		n.visible = false
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 256)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_tft = DashTFT.new()
	_tft.size = Vector2(512, 256)
	_tft.max_rpm = _moto.max_rpm
	_tft.redline_rpm = _moto.rev_limit_rpm * 0.94
	_tft.shift_rpm = _moto.auto_shift_rpm
	vp.add_child(_tft)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_mat.albedo_texture = vp.get_texture()
	screen_mat.albedo_color = Color(1.25, 1.25, 1.25)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.1)
	_part(_dash, quad, screen_mat, Vector3(0, 0, 0.0125))
	# Cristal del cuadro: capa brillante que recoge reflejos del cielo.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.6, 0.7, 0.8, 0.08)
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	_part(_dash, quad, glass, Vector3(0, 0, 0.014))
	# Retrovisores.
	_mirror_vp = SubViewport.new()
	_mirror_vp.size = Vector2i(320, 140)
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror_vp)
	var rear_cam := Camera3D.new()
	rear_cam.fov = 28.0
	rear_cam.far = 400.0
	rear_cam.position = _bars_pos + Vector3(0, 0.3, 0.1)
	rear_cam.rotation_degrees = Vector3(-3, 180, 0)
	_mirror_vp.add_child(rear_cam)
	_mirror_vp.set_meta(&"cam", rear_cam)
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat.albedo_texture = _mirror_vp.get_texture()
	mirror_mat.albedo_color = Color(0.82, 0.84, 0.88)
	mirror_mat.uv1_scale = Vector3(-1, 1, 1)
	mirror_mat.uv1_offset = Vector3(1, 0, 0)
	var housing := _mat(Color(0.03, 0.03, 0.035), 0.3, 0.35)
	for side in [-1.0, 1.0]:
		var stalk_from: Vector3 = _bars_pos + Vector3(side * (_grip_half_width - 0.06), 0.03, -0.02)
		var head: Vector3 = _bars_pos + Vector3(side * (_grip_half_width + 0.1), 0.2, -0.06)
		_beam(_body, stalk_from, head - Vector3(0, 0.03, 0), 0.008, housing)
		var shell := _part(_body, _sphere(0.07), housing, head)
		shell.scale = Vector3(1.5, 0.75, 0.45)
		var face := QuadMesh.new()
		face.size = Vector2(0.19, 0.085)
		_part(_body, face, mirror_mat, head + Vector3(0, 0, 0.033), Vector3(0, side * -8.0, 0))


## Capa de piezas del taller visibles sobre esta moto.
func part_visuals() -> PartVisuals:
	var pv := PartVisuals.new()
	add_child(pv)
	pv.setup(_body, _wheels[0], _wheels[1], _moto.wheelbase_m, _moto.wheel_radius_m)
	return pv


## Oculta el piloto (exhibición en el garaje).
func set_rider_visible(v: bool) -> void:
	if _rider:
		_rider.visible = v


func celebrate() -> void:
	_rider.celebrate()


func set_night(enabled: bool) -> void:
	_animator.set_night(enabled)


func _beam(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var beam := _part(parent, _capsule(radius, from.distance_to(to) + radius * 2.0), mat, (from + to) * 0.5)
	beam.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	return beam


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _label3d(parent: Node3D, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.pixel_size = 0.0008
	l.position = pos
	l.modulate = UITheme.WHITE
	parent.add_child(l)
	return l


func _mat(color: Color, metallic: float, roughness: float, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	m.emission = color
	m.emission_enabled = emissive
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
	m.radial_segments = 20
	m.rings = 1
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 14
	m.rings = 4
	return m


## Sombra de contacto: oclusión suave proyectada bajo ruedas y chasis (asienta la moto en el asfalto
## aun fuera del alcance de las cascadas de sombra). Más oscura en los parches de contacto.
func _contact_shadow(wheelbase: float) -> void:
	var img := Image.create(32, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 32:
			var u: float = (x + 0.5) / 32.0 * 2.0 - 1.0
			var v: float = (y + 0.5) / 128.0
			var body: float = clampf(1.0 - u * u, 0.0, 1.0) * clampf(sin(v * PI), 0.0, 1.0) * 0.55
			var patch := 0.0
			for c in [0.17, 0.83]:
				var dv: float = (v - c) * 4.0
				patch = maxf(patch, exp(-(u * u * 2.5 + dv * dv) * 3.0))
			img.set_pixel(x, y, Color(0, 0, 0, clampf(maxf(body, patch * 0.9), 0.0, 0.92)))
	var decal := Decal.new()
	decal.texture_albedo = ImageTexture.create_from_image(img)
	decal.size = Vector3(0.8, 0.5, wheelbase + 0.75)
	decal.position = Vector3(0, 0.05, 0)
	decal.upper_fade = 0.3
	decal.lower_fade = 0.3
	decal.cull_mask = 1
	add_child(decal)
