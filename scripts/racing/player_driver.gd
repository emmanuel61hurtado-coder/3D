class_name PlayerDriver
extends RaceDriver
## Lee el Input Map. Asistido: la moto se retiene sola hasta acelerar. Avanzado: mantener freno y soltarlo.

var automatic: bool = false
var assisted: bool = false
var _released: bool = false


func get_input(_race_time: float, _dt: float, sim: MotoSimulation) -> DriverInput:
	var input := DriverInput.new()
	input.throttle = Input.get_action_strength(&"throttle")
	input.brake = Input.is_action_pressed(&"brake")
	input.shift_down = Input.is_action_just_pressed(&"shift_down")
	input.shift_up = Input.is_action_just_pressed(&"shift_up") \
		or (automatic and sim.should_upshift(sim.data.auto_shift_rpm))
	if assisted and not _released:
		_released = input.throttle > 0.0 and sim.distance <= 0.0 and not input.brake
		input.brake = not _released
	return input
