class_name TransmissionSystem
extends RefCounted
## Caja secuencial. Durante el cambio no se transmite par.

var gear: int = 1
var _shift_timer: float = 0.0
var _data: MotoData


func _init(data: MotoData) -> void:
	_data = data


func gear_count() -> int:
	return _data.gear_ratios.size()


func shift_up() -> bool:
	if is_shifting() or gear >= gear_count():
		return false
	gear += 1
	_shift_timer = _data.shift_time_s
	return true


func shift_down() -> bool:
	if is_shifting() or gear <= 1:
		return false
	gear -= 1
	_shift_timer = _data.shift_time_s
	return true


func update(dt: float) -> void:
	_shift_timer = maxf(0.0, _shift_timer - dt)


func is_shifting() -> bool:
	return _shift_timer > 0.0


func total_ratio() -> float:
	return _data.gear_ratios[gear - 1] * _data.final_drive
