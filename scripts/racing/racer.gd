class_name Racer
extends RefCounted
## Un competidor: simulación + piloto + cronometraje con interpolación exacta.

signal split_reached(split_name: String, time: float)
signal finished(racer: Racer)

const NOT_SET: float = -1.0

var display_name: String
var is_player: bool
var sim: MotoSimulation
var driver: RaceDriver
var launch_time: float = NOT_SET
var reaction_time: float = NOT_SET
var finish_time: float = NOT_SET
var elapsed_time: float = NOT_SET    ## ET: desde que la moto se mueve hasta la meta
var trap_speed: float = 0.0
var false_start: bool = false
var splits: Dictionary = {}
var last_input := DriverInput.new()   ## última entrada aplicada (la lee la capa de animación)
var _config: RaceConfig


func _init(name: String, player: bool, moto: MotoData, race_driver: RaceDriver, config: RaceConfig,
		track: TrackConditions = null, assists: AssistSettings = null) -> void:
	display_name = name
	is_player = player
	sim = MotoSimulation.new(moto, track, assists)
	driver = race_driver
	_config = config


func has_finished() -> bool:
	return finish_time != NOT_SET


func is_valid() -> bool:
	return has_finished() and not false_start


## Tiempo desde la luz verde hasta la meta: decide quién gana.
func total_time() -> float:
	return finish_time - driver.countdown.green_time


func update(dt: float, race_time: float) -> void:
	var input: DriverInput = driver.get_input(race_time, dt, sim)
	if has_finished():
		input.throttle = 0.0
		input.brake = true
	last_input = input
	var prev: float = sim.distance
	sim.step(dt, input)
	var now: float = sim.distance
	if launch_time == NOT_SET and now > 0.0:
		launch_time = race_time - dt
		reaction_time = launch_time - driver.countdown.green_time
		false_start = reaction_time < 0.0
	for i in _config.split_marks_m.size():
		var mark: float = _config.split_marks_m[i]
		if mark >= _config.distance_m:
			continue
		if prev < mark and now >= mark:
			var t: float = _cross_time(mark, prev, now, dt, race_time) - launch_time
			splits[_config.split_names[i]] = t
			split_reached.emit(_config.split_names[i], t)
	if not has_finished() and prev < _config.distance_m and now >= _config.distance_m:
		finish_time = _cross_time(_config.distance_m, prev, now, dt, race_time)
		elapsed_time = finish_time - launch_time
		trap_speed = sim.speed
		finished.emit(self)


func _cross_time(mark: float, prev: float, now: float, dt: float, race_time: float) -> float:
	return race_time - dt * (now - mark) / (now - prev)
