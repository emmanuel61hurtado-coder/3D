class_name MotorcycleView
extends Node3D
## Representación 3D: solo refleja la simulación (posición, wheelie, suspensión, vibración).

const TIRE_WIDTH: float = 0.13
const WHEELIE_START: float = 0.75     ## fracción de wheelie_ratio donde empieza a levantarse
const WHEELIE_MAX_DEG: float = 14.0
const SQUAT_PER_MPS2: float = 0.006   ## rad de cabeceo por m/s²
const VIBRATION_M: float = 0.0035
const SMOOTH: float = 10.0

var first_person_anchor: Node3D
var third_person_anchor: Node3D
var _pivot: Node3D
var _body: Node3D
var _wheels: Array[Node3D] = []
var _hidden_in_fp: Array[Node3D] = []
var _needle: Node3D
var _speed_label: Label3D
var _gear_label: Label3D
var _shift_lamp: MeshInstance3D
var _wheel_angle: float = 0.0
var _pitch: float = 0.0
var _time: float = 0.0
var _moto: MotoData


func build(moto: MotoData, paint: Color, rider_color: Color) -> void:
	_moto = moto
	var r: float = moto.wheel_radius_m
	var wb: float = moto.wheelbase_m
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, r, wb * 0.5)
	add_child(_pivot)
	_body = Node3D.new()
	_pivot.add_child(_body)
	var paint_mat := _mat(paint, 0.6, 0.25)
	var dark := _mat(Color(0.05, 0.05, 0.06), 0.2, 0.7)
	var chrome := _mat(Color(0.8, 0.8, 0.82), 1.0, 0.15)
	var suit := _mat(rider_color, 0.0, 0.8)
	for z in [0.0, -wb]:
		var wheel := Node3D.new()
		wheel.position.z = z
		(_pivot if z == 0.0 else _body).add_child(wheel)
		_part(wheel, _cyl(r, TIRE_WIDTH), dark, Vector3.ZERO, Vector3(0, 0, 90))
		_part(wheel, _cyl(r * 0.62, TIRE_WIDTH + 0.01), chrome, Vector3.ZERO, Vector3(0, 0, 90))
		_part(wheel, _box(Vector3(0.02, r * 1.2, 0.04)), dark, Vector3(TIRE_WIDTH * 0.6, 0, 0))
		_wheels.append(wheel)
	# Chasis, depósito, asiento, carenado, escape, horquilla
	_part(_body, _box(Vector3(0.12, 0.08, wb * 0.75)), chrome, Vector3(0, 0.25, -wb * 0.45), Vector3(-8, 0, 0))
	_part(_body, _box(Vector3(0.3, 0.22, 0.45)), paint_mat, Vector3(0, 0.48, -wb * 0.55))
	_part(_body, _box(Vector3(0.26, 0.08, 0.5)), dark, Vector3(0, 0.45, -wb * 0.22))
	_part(_body, _box(Vector3(0.22, 0.12, 0.35)), paint_mat, Vector3(0, 0.5, 0.05), Vector3(12, 0, 0))
	_part(_body, _box(Vector3(0.36, 0.35, 0.3)), paint_mat, Vector3(0, 0.38, -wb * 0.82), Vector3(-25, 0, 0))
	_part(_body, _box(Vector3(0.25, 0.25, 0.3)), dark, Vector3(0, 0.12, -wb * 0.5))
	_part(_body, _cyl(0.045, 0.7), chrome, Vector3(0.16, 0.15, -wb * 0.15), Vector3(80, 0, 0))
	for x in [-0.08, 0.08]:
		_part(_body, _cyl(0.025, 0.6), chrome, Vector3(x, 0.26, -wb * 0.93), Vector3(-25, 0, 0))
	# Manillar, retrovisores y tablero
	var bars := Vector3(0, 0.72, -wb * 0.78)
	_part(_body, _cyl(0.016, 0.66), dark, bars, Vector3(0, 0, 90))
	for x in [-0.3, 0.3]:
		_part(_body, _box(Vector3(0.1, 0.06, 0.01)), chrome, bars + Vector3(x, 0.2, 0.02))
		_part(_body, _cyl(0.006, 0.2), dark, bars + Vector3(x * 0.85, 0.1, 0.02), Vector3(0, 0, -x * 60))
	var dash := Node3D.new()
	dash.position = bars + Vector3(0, 0.1, 0.05)
	dash.rotation_degrees.x = 35
	_body.add_child(dash)
	_part(dash, _cyl(0.075, 0.02), dark, Vector3(-0.06, 0, 0), Vector3(90, 0, 0))
	_needle = Node3D.new()
	_needle.position = Vector3(-0.06, 0, 0.012)
	dash.add_child(_needle)
	_part(_needle, _box(Vector3(0.006, 0.065, 0.004)), _mat(UITheme.ORANGE, 0.0, 0.5, true), Vector3(0, 0.03, 0))
	_speed_label = _label3d(dash, Vector3(0.07, 0.015, 0.012), 48)
	_gear_label = _label3d(dash, Vector3(0.07, -0.035, 0.012), 36)
	_gear_label.modulate = UITheme.ORANGE
	_shift_lamp = _part(dash, _sphere(0.01), _mat(Color.DARK_RED, 0.0, 0.5), Vector3(0, 0.06, 0.01))
	# Piloto
	var hips := Vector3(0, 0.58, -wb * 0.2)
	var torso := _part(_body, _capsule(0.17, 0.62), suit, hips + Vector3(0, 0.22, -0.2), Vector3(-55, 0, 0))
	var helmet := _part(_body, _sphere(0.15), paint_mat, hips + Vector3(0, 0.55, -0.48))
	_hidden_in_fp.append_array([torso, helmet])
	for side in [-1.0, 1.0]:
		var shoulder: Vector3 = hips + Vector3(side * 0.18, 0.42, -0.38)
		var grip: Vector3 = bars + Vector3(side * 0.28, 0, 0)
		_limb(shoulder, grip, 0.05, suit)
		_part(_body, _sphere(0.05), dark, grip)
		_limb(hips + Vector3(side * 0.13, 0, 0), hips + Vector3(side * 0.2, -0.2, -0.28), 0.07, suit)
		_limb(hips + Vector3(side * 0.2, -0.2, -0.28), Vector3(side * 0.2, 0.18, -wb * 0.15), 0.06, suit)
	first_person_anchor = Node3D.new()
	first_person_anchor.position = hips + Vector3(0, 0.72, -0.3)
	first_person_anchor.rotation_degrees.x = -16
	_body.add_child(first_person_anchor)
	third_person_anchor = Node3D.new()
	third_person_anchor.position = Vector3(0, 1.5, 3.4)
	third_person_anchor.rotation_degrees.x = -12
	_pivot.add_child(third_person_anchor)


func set_first_person(enabled: bool) -> void:
	for node in _hidden_in_fp:
		node.visible = not enabled


func update_from(sim: MotoSimulation, start_z: float, delta: float) -> void:
	_time += delta
	position.z = start_z - sim.distance
	_wheel_angle += sim.speed / _moto.wheel_radius_m * delta
	for wheel in _wheels:
		wheel.rotation.x = -_wheel_angle
	var lift: float = clampf((sim.wheelie_ratio - WHEELIE_START) / (1.0 - WHEELIE_START), 0.0, 1.0)
	_pitch = lerpf(_pitch, deg_to_rad(WHEELIE_MAX_DEG) * lift, 1.0 - exp(-SMOOTH * delta))
	_pivot.rotation.x = _pitch
	_body.rotation.x = lerpf(_body.rotation.x, sim.acceleration * SQUAT_PER_MPS2, 1.0 - exp(-SMOOTH * delta))
	var rpm_frac: float = sim.engine.rpm / _moto.max_rpm
	_body.position.y = sin(_time * sim.engine.rpm / 60.0 * TAU) * VIBRATION_M * rpm_frac
	_needle.rotation.z = lerpf(deg_to_rad(120), deg_to_rad(-120), rpm_frac)
	_speed_label.text = "%d" % roundi(sim.speed * 3.6)
	_gear_label.text = str(sim.transmission.gear)
	var shift_now: bool = sim.engine.rpm >= _moto.auto_shift_rpm
	(_shift_lamp.material_override as StandardMaterial3D).emission_enabled = shift_now


func _limb(from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var length: float = from.distance_to(to)
	var limb := _part(_body, _capsule(radius, length + radius * 2.0), mat, (from + to) * 0.5)
	limb.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))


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
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	return m
