class_name MotoSimulation
extends RefCounted
## Simulación longitudinal determinista: no depende de escena, UI ni cámara.
## Cadena: acelerador → par (curva, densidad del aire, pérdidas) → embrague → marcha y final
## → fuerza en rueda limitada por agarre (transferencia de peso, temperatura de pista)
## → menos arrastre y rodadura → límite de wheelie → a = F / m.

const GRAVITY: float = 9.81
const RAD_PER_S_TO_RPM: float = 60.0 / TAU
const CLUTCH_LOCK_RPM: float = 120.0       ## diferencia de RPM a la que el embrague deja de patinar
const CLUTCH_LOCK_ENGAGEMENT: float = 0.98
const TC_MARGIN: float = 0.97              ## control de tracción: fracción del agarre disponible
const ANTI_WHEELIE_MARGIN: float = 0.97

var data: MotoData
var conditions: TrackConditions
var assists: AssistSettings
var engine: EngineSimulator
var transmission: TransmissionSystem
var speed: float = 0.0
var distance: float = 0.0
var acceleration: float = 0.0
var throttle: float = 0.0
var wheelspin: bool = false
var clutch_slipping: bool = false
var wheelie_ratio: float = 0.0   ## demanda / límite; > 1 = rueda delantera en el aire
var air_density: float
var grip_coef: float


func _init(moto: MotoData, track: TrackConditions = null, driver_assists: AssistSettings = null) -> void:
	data = moto
	conditions = track if track else TrackConditions.new()
	assists = driver_assists if driver_assists else AssistSettings.new()
	engine = EngineSimulator.new(moto)
	transmission = TransmissionSystem.new(moto)
	air_density = conditions.air_density()
	engine.power_factor = conditions.power_factor()
	grip_coef = data.tire_grip_coef * conditions.grip_factor(moto)


func step(dt: float, input: DriverInput) -> void:
	if input.shift_up:
		transmission.shift_up()
	if input.shift_down:
		transmission.shift_down()
	transmission.update(dt)
	throttle = move_toward(throttle, clampf(input.throttle, 0.0, 1.0), data.throttle_response_per_s * dt)
	var ratio: float = transmission.total_ratio()
	var coupled_rpm: float = speed / data.wheel_radius_m * RAD_PER_S_TO_RPM * ratio
	var free_rpm: float = lerpf(data.idle_rpm, data.rev_limit_rpm, throttle)
	var clutch_torque: float = _clutch_torque(input, coupled_rpm, free_rpm, dt)

	var drive_force: float = clutch_torque * ratio * data.drivetrain_efficiency / data.wheel_radius_m
	var weight: float = data.mass_kg * GRAVITY
	var static_rear: float = weight * (data.wheelbase_m - data.cg_to_rear_m) / data.wheelbase_m
	var rear_load: float = minf(static_rear + data.mass_kg * acceleration * data.cg_height_m / data.wheelbase_m, weight)
	var traction: float = grip_coef * rear_load
	if assists.traction_control:
		drive_force = minf(drive_force, traction * TC_MARGIN)
	wheelspin = drive_force > traction
	if wheelspin:
		drive_force = traction * data.tire_kinetic_ratio

	var resist: float = 0.5 * air_density * data.drag_coef_area * speed * speed
	if speed > 0.0:
		resist += data.rolling_resistance * weight
		if input.brake:
			resist += data.brake_decel_mps2 * data.mass_kg
	var lift_accel: float = GRAVITY * data.cg_to_rear_m / data.cg_height_m
	var accel: float = (drive_force - resist) / data.mass_kg
	wheelie_ratio = maxf(accel / lift_accel, 0.0)
	if accel > lift_accel:
		if assists.anti_wheelie:
			accel = lift_accel * ANTI_WHEELIE_MARGIN
		else:
			accel = lift_accel - (accel - lift_accel) * data.wheelie_loss_factor
	if speed <= 0.0:
		accel = maxf(accel, 0.0)
	acceleration = accel
	speed = maxf(0.0, speed + accel * dt)
	distance += speed * dt
	engine.update_temperature(throttle, dt)


## Devuelve el par que llega a la caja y actualiza las RPM del motor.
func _clutch_torque(input: DriverInput, coupled_rpm: float, free_rpm: float, dt: float) -> float:
	clutch_slipping = false
	if transmission.is_shifting():
		engine.approach(coupled_rpm, dt)
		return 0.0
	if assists.manual_clutch:
		var engagement: float = 1.0 - clampf(input.clutch, 0.0, 1.0)
		if engagement <= 0.0:
			engine.approach(free_rpm, dt)
			return 0.0
		if engagement >= CLUTCH_LOCK_ENGAGEMENT and absf(engine.rpm - coupled_rpm) < CLUTCH_LOCK_RPM:
			engine.lock_to(coupled_rpm)
			return engine.torque_nm(throttle)
		clutch_slipping = true
		var engine_torque: float = engine.torque_nm(throttle)
		var transmitted: float = minf(engagement * data.clutch_capacity_nm, maxf(engine_torque, 0.0) * (1.0 + data.flywheel_boost))
		engine.approach(lerpf(free_rpm, coupled_rpm, engagement), dt)
		return transmitted
	# Embrague automático: retenido con freno, patina en la salida y bloquea al alcanzar el régimen.
	if input.brake and speed <= 0.0:
		engine.approach(free_rpm, dt)
		return 0.0
	if coupled_rpm < data.clutch_engage_rpm:
		if throttle <= 0.0:
			engine.approach(maxf(coupled_rpm, data.idle_rpm), dt)
			return 0.0
		clutch_slipping = true
		engine.approach(maxf(coupled_rpm, lerpf(data.idle_rpm, data.clutch_engage_rpm, throttle)), dt)
		return maxf(engine.torque_nm(throttle), 0.0)
	engine.lock_to(coupled_rpm)
	return engine.torque_nm(throttle)


func should_upshift(shift_rpm: float) -> bool:
	return not transmission.is_shifting() and not clutch_slipping \
		and transmission.gear < transmission.gear_count() and engine.rpm >= shift_rpm


## Velocidad máxima teórica (equilibrio par-arrastre en la marcha más larga), calculada por la simulación.
func top_speed() -> float:
	var best: float = 0.0
	for g in transmission.gear_count():
		var ratio: float = data.gear_ratios[g] * data.final_drive
		var v_limit: float = data.rev_limit_rpm / ratio / RAD_PER_S_TO_RPM * data.wheel_radius_m
		var v: float = 0.0
		while v < v_limit:
			var rpm: float = v / data.wheel_radius_m * RAD_PER_S_TO_RPM * ratio
			var force: float = (engine.combustion_torque_nm(rpm) - data.engine_friction_nm_per_krpm * rpm / 1000.0) \
				* ratio * data.drivetrain_efficiency / data.wheel_radius_m
			if force <= 0.5 * air_density * data.drag_coef_area * v * v + data.rolling_resistance * data.mass_kg * GRAVITY:
				break
			v += 0.1
		best = maxf(best, v)
	return best
