class_name PlayerDriver
extends RaceDriver
## Lee el Input Map (teclado, mando o táctil) y aplica las ayudas del modo de conducción.

var assists: AssistSettings
var _released: bool = false


func _init(driver_assists: AssistSettings) -> void:
	assists = driver_assists


func get_input(_race_time: float, _dt: float, sim: MotoSimulation) -> DriverInput:
	var input := DriverInput.new()
	input.throttle = Input.get_action_strength(&"throttle")
	input.brake = Input.is_action_pressed(&"brake")
	input.clutch = Input.get_action_strength(&"clutch")
	input.shift_down = Input.is_action_just_pressed(&"shift_down")
	input.shift_up = Input.is_action_just_pressed(&"shift_up") \
		or (assists.auto_shift and sim.should_upshift(sim.data.auto_shift_rpm))
	if assists.launch_hold and not _released:
		_released = input.throttle > 0.0 and sim.distance <= 0.0 and not input.brake
		input.brake = not _released
	return input
