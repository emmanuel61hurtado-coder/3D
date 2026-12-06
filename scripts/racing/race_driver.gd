class_name RaceDriver
extends RefCounted
## Base de los pilotos. Jugador e IA producen DriverInput para la misma simulación.

var countdown: CountdownManager


func get_input(_race_time: float, _dt: float, _sim: MotoSimulation) -> DriverInput:
	return DriverInput.new()
