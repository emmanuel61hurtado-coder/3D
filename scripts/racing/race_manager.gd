class_name RaceManager
extends Node
## Máquina de estados de la carrera. Solo emite señales: no conoce UI ni cámaras.

signal state_changed(state: State)
signal light_changed(index: int)
signal racer_finished(racer: Racer)
signal results_ready(ranking: Array[Racer])

enum State { PREPARATION, COUNTDOWN, RACING, FINISHED, RESULTS }

var state: State = State.PREPARATION
var config: RaceConfig
var countdown: CountdownManager
var racers: Array[Racer] = []
var race_time: float = 0.0
var _finish_wait: float = 0.0


func setup(race_config: RaceConfig, race_racers: Array[Racer], seed_value: int) -> void:
	config = race_config
	racers = race_racers
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	countdown = CountdownManager.new(config, rng)
	countdown.light_changed.connect(light_changed.emit)
	for racer in racers:
		racer.driver.countdown = countdown
		racer.finished.connect(racer_finished.emit.bind(racer))


func start() -> void:
	_set_state(State.COUNTDOWN)


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(dt: float) -> void:
	if state == State.PREPARATION or state == State.RESULTS:
		return
	race_time += dt
	countdown.update(race_time)
	if state == State.COUNTDOWN and countdown.is_green(race_time):
		_set_state(State.RACING)
	for racer in racers:
		racer.update(dt, race_time)
	if state == State.RACING and (_all_finished() or race_time > config.max_race_time_s):
		_set_state(State.FINISHED)
	elif state == State.FINISHED:
		_finish_wait += dt
		if _finish_wait >= config.results_delay_s:
			_set_state(State.RESULTS)
			results_ready.emit(ranking())


func ranking() -> Array[Racer]:
	var sorted: Array[Racer] = racers.duplicate()
	sorted.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.is_valid() != b.is_valid():
			return a.is_valid()
		return a.is_valid() and a.total_time() < b.total_time())
	return sorted


func _all_finished() -> bool:
	return racers.all(func(r: Racer) -> bool: return r.has_finished())


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)
