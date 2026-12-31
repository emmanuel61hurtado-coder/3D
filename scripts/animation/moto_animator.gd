class_name MotoAnimator
extends RefCounted
## Animación mecánica de la moto a partir de MotoTelemetry (no toca la física):
## - Ruedas con velocidad angular real (la trasera gira más rápido cuando patina).
## - Cabeceo de wheelie con resorte subamortiguado (rebote al aterrizar).
## - Suspensión: horquilla que se hunde al frenar y se extiende al acelerar/levantar rueda;
##   squat trasero por transferencia de carga.
## - Vibración de motor por frecuencia de encendido: 2T nerviosa y aguda arriba, 4T grave y progresiva,
##   más rugosidad del asfalto proporcional a la velocidad.
## - Luz de freno, faro nocturno, humo de neumático por patinaje y petardeo de escape al subir marcha alta.
## - Spray de agua de la rueda trasera en mojado, polvo en pistas de tierra/desierto y humo azulado
##   de aceite quemado en motores 2T al acelerar (cantidad proporcional a velocidad o gas).

const WHEELIE_MAX_DEG: float = 14.0
const SQUAT_PER_MPS2: float = 0.006       ## rad de cabeceo de chasis por m/s²
const FORK_PER_MPS2: float = 0.009        ## m de compresión de horquilla por m/s² de frenada
const FORK_TRAVEL: Vector2 = Vector2(-0.045, 0.06)   ## extensión máx., compresión máx. (m)
const FORK_RAKE_DEG: float = 25.0
const REAR_SQUAT_PER_MPS2: float = 0.0022
const VIB_4T: float = 0.0016
const VIB_2T: float = 0.0024
const ROAD_VIB_PER_MPS: float = 0.00003
const BACKFIRE_RPM: float = 0.82

var pitch: float = 0.0                    ## cabeceo total aplicado (rad, morro arriba +)

var _pivot: Node3D
var _body: Node3D
var _rear: Node3D
var _front: Node3D
var _front_rest: Vector3
var _fork_axis: Vector3
## Botellas de la horquilla (parte que no gira): acompañan al eje en la compresión. Opcional.
var fork_lower: Node3D:
	set(n):
		fork_lower = n
		_lower_rest = n.position if n else Vector3.ZERO
var _lower_rest: Vector3
var _wheelie := Spring.new(55.0, 0.32)
var _squat := Spring.new(120.0, 0.5)
var _fork := Spring.new(170.0, 0.42)
var _rear_susp := Spring.new(140.0, 0.5)
var _phase: float = 0.0
var _rear_angle: float = 0.0
var _front_angle: float = 0.0
var _noise := FastNoiseLite.new()
var _brake_mat: StandardMaterial3D
var _brake_light: OmniLight3D
var _smoke: GPUParticles3D
var _spray: GPUParticles3D
var _dust: GPUParticles3D
var _oil_smoke: GPUParticles3D
var _wet: bool = false
var _dusty: bool = false
var _backfire: GPUParticles3D
var _backfire_light: OmniLight3D


func setup(view: Node3D, pivot: Node3D, body: Node3D, rear: Node3D, front: Node3D, tail: Vector3, exhaust: Vector3,
		head_light: Vector3, wheel_radius: float) -> void:
	_pivot = pivot
	_body = body
	_rear = rear
	_front = front
	_front_rest = front.position
	_fork_axis = Vector3(0, cos(deg_to_rad(FORK_RAKE_DEG)), -sin(deg_to_rad(FORK_RAKE_DEG)))
	_noise.frequency = 8.0
	# Luz de freno (emisiva + luz real de corto alcance).
	_brake_mat = StandardMaterial3D.new()
	_brake_mat.albedo_color = Color(0.5, 0.02, 0.02)
	_brake_mat.emission_enabled = true
	_brake_mat.emission = Color(1.0, 0.05, 0.03)
	_brake_mat.emission_energy_multiplier = 0.4
	var lamp := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.11, 0.035, 0.02)
	lamp.mesh = box
	lamp.material_override = _brake_mat
	lamp.position = tail
	body.add_child(lamp)
	_brake_light = OmniLight3D.new()
	_brake_light.light_color = Color(1.0, 0.08, 0.05)
	_brake_light.omni_range = 2.5
	_brake_light.light_energy = 0.0
	_brake_light.position = tail + Vector3(0, 0, 0.08)
	body.add_child(_brake_light)
	_smoke = _make_smoke(wheel_radius)
	view.add_child(_smoke)
	_smoke.position = Vector3(0, 0.05, pivot.position.z + 0.15)
	var rear_contact := Vector3(0, 0.04, pivot.position.z + 0.1)
	_spray = _make_cloud(Color(0.82, 0.85, 0.9, 0.35), 96, 1.1, wheel_radius * 1.2, wheel_radius * 2.6, Vector3(0, 0.5, 1), 6.0, -2.0)
	view.add_child(_spray)
	_spray.position = rear_contact
	_dust = _make_cloud(Color(0.62, 0.52, 0.4, 0.4), 64, 2.6, wheel_radius * 2.0, wheel_radius * 4.5, Vector3(0, 0.3, 1), 3.0, 0.2)
	view.add_child(_dust)
	_dust.position = rear_contact
	_oil_smoke = _make_cloud(Color(0.7, 0.74, 0.82, 0.3), 48, 1.6, 0.08, 0.35, Vector3(0, 0.2, 1), 1.5, 0.3)
	_oil_smoke.position = exhaust
	body.add_child(_oil_smoke)
	_backfire = _make_backfire()
	_backfire.position = exhaust
	body.add_child(_backfire)
	_backfire_light = OmniLight3D.new()
	_backfire_light.light_color = Color(1.0, 0.55, 0.2)
	_backfire_light.omni_range = 3.0
	_backfire_light.light_energy = 0.0
	_backfire_light.position = exhaust
	body.add_child(_backfire_light)
	var spot := SpotLight3D.new()
	spot.name = "Headlight"
	spot.position = head_light
	spot.light_color = Color(1.0, 0.96, 0.88)
	spot.light_energy = 0.0
	spot.spot_range = 45.0
	spot.spot_angle = 22.0
	spot.rotation_degrees.x = -4.0
	spot.visible = false
	body.add_child(spot)


## Superficie de la pista: activa el spray (mojado) o el polvo (tierra/desierto).
func set_surface(wet: bool, dusty: bool) -> void:
	_wet = wet
	_dusty = dusty


func set_night(enabled: bool) -> void:
	var spot: SpotLight3D = _body.get_node("Headlight")
	spot.visible = enabled
	spot.light_energy = 6.0 if enabled else 0.0


func animate(t: MotoTelemetry, dt: float) -> void:
	_rear_angle += t.rear_omega * dt
	_front_angle += t.front_omega * dt
	_rear.rotation.x = -_rear_angle
	_front.rotation.x = -_front_angle
	var was_lifted: bool = _wheelie.value > 0.02
	var wheelie: float = _wheelie.step(deg_to_rad(WHEELIE_MAX_DEG) * t.lift, dt)
	if was_lifted and t.lift <= 0.0 and _wheelie.velocity < -0.5:
		_fork.kick(0.9)          # aterrizaje: la horquilla absorbe el golpe
	_pivot.rotation.x = wheelie
	var squat: float = _squat.step(clampf(t.accel * SQUAT_PER_MPS2, -0.05, 0.06), dt)
	if t.shift_event > 0:
		_squat.kick(-0.25)       # corte de encendido: el chasis cabecea adelante un instante
	pitch = wheelie + squat
	var fork_target: float = clampf(-t.accel * FORK_PER_MPS2, FORK_TRAVEL.x, FORK_TRAVEL.y)
	if t.lift > 0.0:
		fork_target = FORK_TRAVEL.x
	var fork: float = _fork.step(fork_target, dt)
	_front.position = _front_rest - _fork_axis * fork
	if fork_lower:
		fork_lower.position = _lower_rest - _fork_axis * fork
	var rear_drop: float = _rear_susp.step(clampf(t.accel * REAR_SQUAT_PER_MPS2, -0.02, 0.03), dt)
	# Vibración: fase de encendido + armónicos; amplitud por arquitectura y RPM.
	_phase += TAU * t.firing_hz() * dt
	var two_stroke: bool = t.stroke == 2
	var amp: float = (VIB_2T * (0.25 + 0.75 * pow(t.rpm_frac, 2.2))) if two_stroke else (VIB_4T * (0.45 + 0.55 * t.rpm_frac))
	var vib: float = (sin(_phase) * 0.7 + sin(_phase * 2.0 + 1.3) * 0.3) * amp
	var road: float = _noise.get_noise_1d(t.time * (4.0 + t.speed)) * ROAD_VIB_PER_MPS * t.speed
	_body.rotation.x = squat
	_body.position.y = vib + road - rear_drop
	_body.rotation.z = cos(_phase * 0.5) * amp * (3.0 if two_stroke else 1.5)
	# Luces y efectos
	var braking: bool = t.brake and t.speed > 0.5
	_brake_mat.emission_energy_multiplier = 6.0 if braking else 0.4
	_brake_light.light_energy = 1.4 if braking else 0.0
	_smoke.emitting = t.smoking()
	var spd: float = clampf(t.speed / 45.0, 0.0, 1.0)
	_spray.emitting = _wet and t.speed > 2.0
	_spray.amount_ratio = 0.25 + 0.75 * spd
	_dust.emitting = _dusty and t.speed > 3.0
	_dust.amount_ratio = 0.3 + 0.7 * spd
	_oil_smoke.emitting = t.stroke == 2 and t.throttle > 0.15
	_oil_smoke.amount_ratio = clampf(t.throttle * (0.4 + 0.6 * t.rpm_frac), 0.05, 1.0)
	if t.shift_event > 0 and t.rpm_frac > BACKFIRE_RPM - 0.25:
		_backfire.restart()
		_backfire.emitting = true
		_backfire_light.light_energy = 5.0
	_backfire_light.light_energy *= exp(-25.0 * dt)


func _make_smoke(wheel_radius: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var graphics: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Graphics")
	var ratio: float = graphics.profile.particle_ratio if graphics != null else 1.0
	p.amount = maxi(8, int(64 * ratio))
	p.lifetime = 2.4
	p.local_coords = false
	p.emitting = false
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.12, 0.05, 0.1)
	proc.direction = Vector3(0, 0.35, 1)
	proc.spread = 30.0
	proc.initial_velocity_min = 1.5
	proc.initial_velocity_max = 3.5
	proc.gravity = Vector3(0, 0.5, 0)
	proc.damping_min = 1.2
	proc.damping_max = 2.0
	proc.angle_min = 0.0
	proc.angle_max = 360.0
	proc.angular_velocity_min = -40.0
	proc.angular_velocity_max = 40.0
	var scale := Curve.new()
	scale.add_point(Vector2(0, 0.35))
	scale.add_point(Vector2(1, 1.0))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale
	proc.scale_curve = scale_tex
	proc.scale_min = wheel_radius * 2.5
	proc.scale_max = wheel_radius * 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.85, 0.85, 0.55))
	ramp.set_color(1, Color(0.8, 0.8, 0.8, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	proc.color_ramp = ramp_tex
	p.process_material = proc
	p.draw_pass_1 = _soft_quad(Color.WHITE, false)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Nube genérica de partículas suaves en coordenadas de mundo (spray, polvo, humo de aceite).
func _make_cloud(tint: Color, amount: int, life: float, s_min: float, s_max: float, dir: Vector3, speed: float, gravity_y: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var graphics: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Graphics")
	var ratio: float = graphics.profile.particle_ratio if graphics != null else 1.0
	p.amount = maxi(8, int(amount * ratio))
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.06, 0.03, 0.05)
	proc.direction = dir
	proc.spread = 22.0
	proc.initial_velocity_min = speed * 0.5
	proc.initial_velocity_max = speed
	proc.gravity = Vector3(0, gravity_y, 0)
	proc.damping_min = 1.0
	proc.damping_max = 2.2
	proc.angle_max = 360.0
	proc.angular_velocity_min = -30.0
	proc.angular_velocity_max = 30.0
	var scale := Curve.new()
	scale.add_point(Vector2(0, 0.3))
	scale.add_point(Vector2(1, 1.0))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale
	proc.scale_curve = scale_tex
	proc.scale_min = s_min
	proc.scale_max = s_max
	var ramp := Gradient.new()
	ramp.set_color(0, tint)
	ramp.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	proc.color_ramp = ramp_tex
	p.process_material = proc
	p.draw_pass_1 = _soft_quad(Color.WHITE, false)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _make_backfire() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 0.14
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, 0.15, 1)
	proc.spread = 12.0
	proc.initial_velocity_min = 3.0
	proc.initial_velocity_max = 6.0
	proc.gravity = Vector3.ZERO
	proc.scale_min = 0.08
	proc.scale_max = 0.16
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	ramp.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	proc.color_ramp = ramp_tex
	p.process_material = proc
	p.draw_pass_1 = _soft_quad(Color(1, 0.6, 0.2), true)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var _soft_tex: GradientTexture2D


static func _soft_quad(tint: Color, emissive: bool) -> QuadMesh:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(0.5, 0.0)
		_soft_tex.width = 64
		_soft_tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_tex
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emissive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if emissive:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 4.0
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = mat
	return q
