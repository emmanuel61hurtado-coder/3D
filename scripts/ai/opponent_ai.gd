class_name OpponentAI
extends RaceDriver
## Rival: observa el árbol de luces y la tacometría como el jugador. Sin trampas.

var profile: AIProfile
var _rng := RandomNumberGenerator.new()
var _release_time: float = INF
var _shift_rpm: float = 0.0
var _shift_wait: float = -1.0


func _init(ai_profile: AIProfile, seed_value: int) -> void:
	profile = ai_profile
	_rng.seed = seed_value


func get_input(race_time: float, dt: float, sim: MotoSimulation) -> DriverInput:
	var input := DriverInput.new()
	if _release_time == INF:
		_release_time = countdown.green_time + _rng.randfn(profile.reaction_mean_s, profile.reaction_spread_s)
		_plan_shift(sim)
	if race_time < _release_time:
		input.brake = true
		input.throttle = profile.launch_throttle
		return input
	input.throttle = 1.0
	if _shift_wait >= 0.0:
		_shift_wait -= dt
		if _shift_wait < 0.0:
			input.shift_up = true
			_plan_shift(sim)
	elif sim.should_upshift(_shift_rpm):
		_shift_wait = profile.mistake_delay_s if _rng.randf() < profile.mistake_chance else 0.0
	return input


func _plan_shift(sim: MotoSimulation) -> void:
	var ratio: float = minf(_rng.randfn(profile.shift_rpm_ratio, profile.shift_spread_ratio), 1.0)
	_shift_rpm = sim.data.rev_limit_rpm * ratio
