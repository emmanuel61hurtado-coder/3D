class_name MotoSimulation
extends RefCounted
## Simulación longitudinal determinista: no depende de escena, UI ni cámara.

const GRAVITY: float = 9.81
const AIR_DENSITY: float = 1.225
const RAD_PER_S_TO_RPM: float = 60.0 / TAU

var data: MotoData
var engine: EngineSimulator
var transmission: TransmissionSystem
var speed: float = 0.0
var distance: float = 0.0
var acceleration: float = 0.0
var wheelspin: bool = false
var clutch_slipping: bool = false
var wheelie_ratio: float = 0.0  ## 0..1; 1 = rueda delantera en el límite de levantarse
var throttle: float = 0.0


func _init(moto: MotoData) -> void:
	data = moto
	engine = EngineSimulator.new(moto)
	transmission = TransmissionSystem.new(moto)


func step(dt: float, input: DriverInput) -> void:
	if input.shift_up:
		transmission.shift_up()
	if input.shift_down:
		transmission.shift_down()
	transmission.update(dt)
	throttle = clampf(input.throttle, 0.0, 1.0)
	var ratio: float = transmission.total_ratio()
	var coupled_rpm: float = speed / data.wheel_radius_m * RAD_PER_S_TO_RPM * ratio
	var free_rpm: float = lerpf(data.idle_rpm, data.rev_limit_rpm, throttle)
	var transmits: bool = false
	clutch_slipping = false

	if input.brake and speed <= 0.0:
		engine.approach(free_rpm, dt)
	elif transmission.is_shifting():
		engine.approach(coupled_rpm, dt)
	elif coupled_rpm < data.clutch_engage_rpm:
		transmits = throttle > 0.0
		clutch_slipping = transmits
		var launch_rpm: float = lerpf(data.idle_rpm, data.clutch_engage_rpm, throttle)
		engine.approach(maxf(coupled_rpm, launch_rpm), dt)
	else:
		engine.lock_to(coupled_rpm)
		transmits = true

	var drive_force: float = 0.0
	if transmits:
		drive_force = engine.torque_nm(throttle) * ratio * data.drivetrain_efficiency / data.wheel_radius_m
	var weight: float = data.mass_kg * GRAVITY
	var static_rear: float = weight * (data.wheelbase_m - data.cg_to_rear_m) / data.wheelbase_m
	var rear_load: float = minf(static_rear + data.mass_kg * acceleration * data.cg_height_m / data.wheelbase_m, weight)
	var traction: float = data.tire_grip_coef * rear_load
	wheelspin = drive_force > traction
	drive_force = minf(drive_force, traction)

	var resist: float = 0.5 * AIR_DENSITY * data.drag_coef_area * speed * speed
	if speed > 0.0:
		resist += data.rolling_resistance * weight
		if input.brake:
			resist += data.brake_decel_mps2 * data.mass_kg
	var lift_accel: float = GRAVITY * data.cg_to_rear_m / data.cg_height_m
	var accel: float = minf((drive_force - resist) / data.mass_kg, lift_accel)
	if speed <= 0.0:
		accel = maxf(accel, 0.0)
	wheelie_ratio = clampf(accel / lift_accel, 0.0, 1.0)
	acceleration = accel
	speed = maxf(0.0, speed + accel * dt)
	distance += speed * dt
	engine.update_temperature(throttle, dt)


func should_upshift(shift_rpm: float) -> bool:
	return not transmission.is_shifting() and not clutch_slipping \
		and transmission.gear < transmission.gear_count() and engine.rpm >= shift_rpm
