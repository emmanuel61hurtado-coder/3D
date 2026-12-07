class_name MotoTelemetry
extends RefCounted
## Estado instantáneo de la moto para la capa de animación. Solo lee la simulación (MotoSimulation)
## y la entrada del piloto: la animación nunca modifica la física. Detecta eventos (cambios de marcha).

const WHEELIE_START: float = 0.85     ## wheelie_ratio a partir del cual la rueda delantera se descarga
const WHEELIE_FULL: float = 1.3
const RPM_TO_RAD_S: float = TAU / 60.0

var speed: float = 0.0            ## m/s
var accel: float = 0.0            ## m/s² longitudinal
var rpm: float = 0.0
var rpm_frac: float = 0.0         ## rpm / rpm máximas
var gear: int = 1
var shift_event: int = 0          ## +1 subió, -1 bajó (solo el cuadro del cambio)
var throttle: float = 0.0
var brake: bool = false
var clutch: float = 0.0
var wheelspin: bool = false
var clutch_slip: bool = false
var lift: float = 0.0             ## 0..1 rueda delantera en el aire
var rear_omega: float = 0.0       ## rad/s reales de la rueda trasera (incluye patinaje)
var front_omega: float = 0.0
var stroke: int = 4
var cylinders: int = 1
var finished: bool = false
var time: float = 0.0


func sample(sim: MotoSimulation, input: DriverInput, finished_race: bool, dt: float) -> void:
	time += dt
	var data: MotoData = sim.data
	speed = sim.speed
	accel = sim.acceleration
	rpm = sim.engine.rpm
	rpm_frac = clampf(rpm / data.max_rpm, 0.0, 1.0)
	var new_gear: int = sim.transmission.gear
	shift_event = signi(new_gear - gear)
	gear = new_gear
	throttle = sim.throttle
	brake = input != null and input.brake
	clutch = input.clutch if input != null else 0.0
	wheelspin = sim.wheelspin
	clutch_slip = sim.clutch_slipping
	lift = clampf((sim.wheelie_ratio - WHEELIE_START) / (WHEELIE_FULL - WHEELIE_START), 0.0, 1.0)
	front_omega = speed / data.wheel_radius_m
	var engine_omega: float = rpm * RPM_TO_RAD_S / sim.transmission.total_ratio()
	rear_omega = maxf(front_omega, engine_omega) if wheelspin else front_omega
	stroke = data.engine_stroke
	cylinders = data.sound_cylinders
	finished = finished_race


## Frecuencia de encendido (Hz): 2T explota cada vuelta, 4T cada dos.
func firing_hz() -> float:
	return rpm / 60.0 * cylinders * (1.0 if stroke == 2 else 0.5)


## Humo de neumático: patinaje real de la rueda trasera.
func smoking() -> bool:
	return wheelspin and speed < 40.0
