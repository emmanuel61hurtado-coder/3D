class_name EngineSimulator
extends RefCounted
## Par motor según curva de RPM, densidad del aire, pérdidas internas, inercia, limitador y temperatura.

var rpm: float
var temp_c: float
var limiter_active: bool = false
var power_factor: float = 1.0
var _data: MotoData


func _init(data: MotoData) -> void:
	_data = data
	rpm = data.idle_rpm
	temp_c = data.start_temp_c


## Par neto en el cigüeñal (negativo = freno motor).
func torque_nm(throttle: float) -> float:
	var friction: float = _data.engine_friction_nm_per_krpm * rpm / 1000.0
	if limiter_active:
		return -friction
	return combustion_torque_nm(rpm) * throttle - friction


## Par de combustión a plena carga; lo usa también el banco dinamométrico.
func combustion_torque_nm(at_rpm: float) -> float:
	var norm: float = clampf(at_rpm / _data.max_rpm, 0.0, 1.0)
	var torque: float = _data.torque_curve.sample(norm) * _data.peak_torque_nm * power_factor
	if temp_c > _data.max_temp_c:
		torque *= _data.overheat_torque_factor
	return torque


## Motor desacoplado o patinando: se mueve hacia el objetivo con inercia.
func approach(target_rpm: float, dt: float) -> void:
	var rate: float = _data.rpm_rise_rate if target_rpm > rpm else _data.rpm_fall_rate
	rpm = move_toward(rpm, target_rpm, rate * dt)
	_apply_limits()


## Motor acoplado a la rueda.
func lock_to(target_rpm: float) -> void:
	rpm = target_rpm
	_apply_limits()


func update_temperature(throttle: float, dt: float) -> void:
	var load: float = throttle * rpm / _data.max_rpm
	temp_c += (_data.heat_rate_c_per_s * load - _data.cool_rate_c_per_s * (1.0 - load)) * dt
	temp_c = maxf(temp_c, _data.start_temp_c)


func _apply_limits() -> void:
	rpm = clampf(rpm, _data.idle_rpm, _data.max_rpm)
	if rpm >= _data.rev_limit_rpm:
		limiter_active = true
	elif rpm < _data.rev_limit_rpm - _data.limiter_hysteresis_rpm:
		limiter_active = false
