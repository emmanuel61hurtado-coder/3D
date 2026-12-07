class_name DriverInput
extends RefCounted
## Entradas de un piloto (jugador o IA) para un paso de simulación.

var throttle: float = 0.0
var brake: bool = false
var clutch: float = 0.0     ## 0 = soltado (embragado), 1 = maneta apretada (desembragado)
var shift_up: bool = false
var shift_down: bool = false
