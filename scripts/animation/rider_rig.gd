class_name RiderRig
extends Node3D
## Piloto procedural articulado (espacio local del chasis). Postura gobernada por resortes:
## - Inercia: el torso se queda atrás al acelerar y se va adelante al frenar (transferencia de masa).
## - Aerodinámica: se agacha progresivamente con la velocidad y en el lanzamiento.
## - Cabeza estabilizada hacia el horizonte (compensa cabeceo del chasis y del torso).
## - IK de dos huesos: manos fijas en los puños (con micro-correcciones del manillar) y pies en estriberas.
## - Gestos: muñeca de gas, maneta de freno/embrague, toque de pie en el cambio, tensión en la línea
##   de salida y puño en alto al ganar.

const TUCK_MAX: float = 0.42          ## rad de inclinación al agacharse por completo
const TUCK_SPEED: float = 38.0        ## m/s a la que el agachado es total
const INERTIA_PER_MPS2: float = 0.028 ## rad por m/s² (hacia atrás acelerando)
const INERTIA_LIMIT: float = 0.32
const HEAD_STABILIZE: float = 0.75    ## fracción del cabeceo que compensa el cuello
const SHIFT_FOOT_KICK: float = 2.2    ## impulso del pie de cambio (m/s)
const CLUTCH_PULL_S: float = 0.18
const CELEBRATE_S: float = 2.6

var head: Node3D
var fp_hidden: Array[Node3D] = []

var _hips: Vector3
var _chest_rest: Vector3              ## relativo a la cadera
var _head_rest: Vector3               ## relativo al pecho
var _grips: Array[Vector3] = []
var _pegs: Array[Vector3] = []
var _upper: float
var _fore: float
var _thigh: float
var _shin: float
var _bar_pivot: Vector3

var _torso: MeshInstance3D
var _helmet: MeshInstance3D
var _arms: Array[MeshInstance3D] = []      ## [brazo, antebrazo] × 2
var _hands: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []      ## [muslo, espinilla] × 2
var _boots: Array[MeshInstance3D] = []

var _tuck := Spring.new(9.0, 1.1)
var _inertia := Spring.new(42.0, 0.55)
var _roll := Spring.new(20.0, 0.8)
var _foot := Spring.new(220.0, 0.5)
var _tension := Spring.new(30.0, 0.9)
var _clutch_timer: float = 0.0
var _celebrate_timer: float = 0.0
var _noise := FastNoiseLite.new()


func build(hips: Vector3, bars: Vector3, grip_half_width: float, wheelbase: float, suit: Material, dark: Material,
		helmet_mat: Material, glass: Material) -> void:
	_hips = hips
	_chest_rest = Vector3(0, 0.36, -0.3)
	_head_rest = Vector3(0, 0.2, -0.1)
	_bar_pivot = bars
	_noise.frequency = 0.6
	var chest: Vector3 = hips + _chest_rest
	for side in [-1.0, 1.0]:
		var shoulder: Vector3 = chest + Vector3(side * 0.18, 0.02, 0)
		var grip: Vector3 = bars + Vector3(side * grip_half_width, 0, 0)
		var elbow: Vector3 = (shoulder + grip) * 0.5 + Vector3(side * 0.08, -0.06, 0.04)
		_grips.append(grip)
		_upper = shoulder.distance_to(elbow)
		_fore = elbow.distance_to(grip)
		var hip_joint: Vector3 = hips + Vector3(side * 0.12, 0, 0)
		var knee: Vector3 = Vector3(side * 0.2, 0.55, -wheelbase * 0.42)
		var foot: Vector3 = Vector3(side * 0.17, 0.2, -wheelbase * 0.2)
		_pegs.append(foot)
		_thigh = hip_joint.distance_to(knee)
		_shin = knee.distance_to(foot)
	_torso = _limb(0.16, suit)
	_helmet = _mesh(_sphere(0.14), helmet_mat)
	head = Node3D.new()
	add_child(head)
	_helmet.reparent(head)
	_helmet.position = Vector3.ZERO
	var visor := _mesh(_sphere(0.1), glass)
	visor.reparent(head)
	visor.position = Vector3(0, 0, -0.07)
	visor.scale = Vector3(1.1, 0.6, 0.6)
	fp_hidden.append_array([_torso, _helmet, visor])
	for side in 2:
		_arms.append(_limb(0.05, suit))
		_arms.append(_limb(0.042, suit))
		_hands.append(_mesh(_sphere(0.045), dark))
		_legs.append(_limb(0.075, suit))
		_legs.append(_limb(0.06, suit))
		_boots.append(_mesh(_box(Vector3(0.09, 0.1, 0.22)), dark))
	_pose(0.0, 0.0, 0.0, 0.0, 0.0, 0.0)


## chassis_pitch: cabeceo total del chasis (rad, positivo = morro arriba) para estabilizar la cabeza.
func animate(t: MotoTelemetry, chassis_pitch: float, dt: float) -> void:
	var speed_frac: float = clampf(t.speed / TUCK_SPEED, 0.0, 1.0)
	var launch: float = clampf((t.accel - 3.0) / 6.0, 0.0, 1.0) * (1.0 - speed_frac)
	var tuck_target: float = TUCK_MAX * maxf(speed_frac, launch * 0.8)
	var celebrating: bool = _celebrate_timer > 0.0
	if celebrating or (t.finished and t.speed < 25.0):
		tuck_target = 0.0
	var tuck: float = _tuck.step(tuck_target, dt)
	var inertia: float = _inertia.step(clampf(-t.accel * INERTIA_PER_MPS2, -INERTIA_LIMIT, INERTIA_LIMIT), dt)
	if t.shift_event != 0:
		_inertia.kick(0.9 * t.shift_event)     # tirón del corte de potencia al cambiar
		_foot.kick(SHIFT_FOOT_KICK * t.shift_event)
		_clutch_timer = CLUTCH_PULL_S
	_clutch_timer = maxf(_clutch_timer - dt, 0.0)
	var foot_lift: float = _foot.step(0.0, dt)
	# Tensión en la línea: parado y revolucionando, el piloto carga el peso adelante y vibra con el motor.
	var staging: float = 1.0 if t.speed < 0.3 and t.throttle > 0.2 and not t.finished else 0.0
	var tension: float = _tension.step(staging, dt)
	var wobble: float = _noise.get_noise_1d(t.time * 3.0)
	var roll: float = _roll.step(wobble * 0.035 * speed_frac, dt)
	var spine: float = tuck + inertia + t.lift * 0.18 + tension * 0.12 + sin(t.time * 9.0) * 0.012 * tension
	_celebrate_timer = maxf(_celebrate_timer - dt, 0.0)
	var bar_steer: float = _noise.get_noise_1d(t.time * 1.7 + 50.0) * 0.012 * (0.3 + speed_frac)
	_pose(spine, roll, chassis_pitch, t.throttle, 1.0 if t.brake else 0.0, foot_lift, bar_steer)


func celebrate() -> void:
	_celebrate_timer = CELEBRATE_S


func _pose(spine: float, roll: float, chassis_pitch: float, throttle: float, brake: float, foot_lift: float,
		bar_steer: float = 0.0) -> void:
	var spine_basis := Basis(Vector3.RIGHT, -spine) * Basis(Vector3.BACK, roll)
	var chest: Vector3 = _hips + spine_basis * _chest_rest
	_place(_torso, _hips, chest, 0.16)
	head.position = chest + spine_basis * _head_rest
	# El cuello compensa casi todo el cabeceo: la mirada se queda en el horizonte / la meta.
	head.rotation = Vector3(-chassis_pitch * HEAD_STABILIZE, 0, -roll * 0.5)
	var steer := Basis(Vector3.UP, bar_steer)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var shoulder: Vector3 = chest + spine_basis * Vector3(side * 0.18, 0.02, 0)
		var grip: Vector3 = _bar_pivot + steer * (_grips[i] - _bar_pivot)
		var hand_offset := Vector3.ZERO
		if i == 1:
			hand_offset = Vector3(0, -0.012 * throttle, -0.02 * brake)       # muñeca de gas / dedos al freno
		else:
			hand_offset = Vector3(0, 0, -0.025 * (_clutch_timer / CLUTCH_PULL_S))  # maneta de embrague
		var target: Vector3 = grip + hand_offset
		if i == 0 and _celebrate_timer > 0.0:
			var raise: float = sin(clampf(1.0 - _celebrate_timer / CELEBRATE_S, 0.0, 1.0) * PI)
			target = target.lerp(shoulder + Vector3(-0.12, 0.55, -0.05), raise)
		var elbow: Vector3 = _two_bone(shoulder, target, _upper, _fore, Vector3(side * 0.7, -0.5, 0.3))
		_place(_arms[i * 2], shoulder, elbow, 0.05)
		_place(_arms[i * 2 + 1], elbow, target, 0.042)
		_hands[i].position = target
		_hands[i].rotation.x = -throttle * 0.35 if i == 1 else 0.0
		var hip_joint: Vector3 = _hips + Vector3(side * 0.12, 0, 0)
		var foot: Vector3 = _pegs[i] + (Vector3(0, clampf(foot_lift, -0.06, 0.06), 0) if i == 0 else Vector3.ZERO)
		var knee: Vector3 = _two_bone(hip_joint, foot, _thigh, _shin, Vector3(side * 0.35, 0.3, -1.0))
		_place(_legs[i * 2], hip_joint, knee, 0.075)
		_place(_legs[i * 2 + 1], knee, foot, 0.06)
		_boots[i].position = foot + Vector3(0, -0.02, -0.05)
		_boots[i].rotation.x = clampf(foot_lift, -0.06, 0.06) * 3.0 if i == 0 else 0.0


## IK analítica de dos huesos (ley de cosenos); hint orienta el plano de flexión (codo/rodilla).
static func _two_bone(root: Vector3, target: Vector3, a: float, b: float, hint: Vector3) -> Vector3:
	var d: Vector3 = target - root
	var length: float = clampf(d.length(), absf(a - b) + 0.001, a + b - 0.001)
	var dir: Vector3 = d.normalized()
	var x: float = (a * a - b * b + length * length) / (2.0 * length)
	var h: float = sqrt(maxf(a * a - x * x, 0.0))
	var bend: Vector3 = (hint - dir * hint.dot(dir)).normalized()
	return root + dir * x + bend * h


## Coloca un cilindro unitario entre dos puntos.
static func _place(mi: MeshInstance3D, from: Vector3, to: Vector3, radius: float) -> void:
	var y: Vector3 = to - from
	var length: float = maxf(y.length(), 0.001)
	y /= length
	var ref: Vector3 = Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x: Vector3 = y.cross(ref).normalized()
	var z: Vector3 = x.cross(y)
	mi.transform = Transform3D(Basis(x * radius, y * length, z * radius), (from + to) * 0.5)


func _limb(radius: float, mat: Material) -> MeshInstance3D:
	# Cilindro unitario (el escalado por hueso fija longitud y grosor).
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_capsule()
	mi.material_override = mat
	add_child(mi)
	return mi


static var _capsule_cache: Mesh


static func _unit_capsule() -> Mesh:
	if _capsule_cache == null:
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 10
		c.rings = 1
		_capsule_cache = c
	return _capsule_cache


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	return mi


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m
