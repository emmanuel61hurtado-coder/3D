class_name CountdownManager
extends RefCounted
## Árbol de luces: ámbar secuenciales y verde. El retardo aleatorio impide memorizar la salida.

signal light_changed(index: int)

const NO_LIGHT: int = -1

var green_time: float
var _config: RaceConfig
var _current: int = NO_LIGHT


func _init(config: RaceConfig, rng: RandomNumberGenerator) -> void:
	_config = config
	green_time = config.stage_time_s + rng.randf_range(config.random_delay_min_s, config.random_delay_max_s) \
		+ config.amber_interval_s * config.amber_count


func green_index() -> int:
	return _config.amber_count


func light_at(time: float) -> int:
	var amber_start: float = green_time - _config.amber_interval_s * _config.amber_count
	if time < amber_start:
		return NO_LIGHT
	return mini(floori((time - amber_start) / _config.amber_interval_s), _config.amber_count)


func is_green(time: float) -> bool:
	return time >= green_time


func update(time: float) -> void:
	var index: int = light_at(time)
	if index != _current:
		_current = index
		light_changed.emit(index)
