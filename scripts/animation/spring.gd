class_name Spring
extends RefCounted
## Resorte-amortiguador de segundo orden (masa unitaria). Sustituye a los lerp: da inercia, peso
## y rebote físico. ζ < 1 rebota (suspensión), ζ = 1 crítico (cámara), ζ > 1 lento (postura).
## Integración semi-implícita con subpasos fijos: estable a cualquier FPS.

const MAX_STEP: float = 1.0 / 240.0

var value: float
var velocity: float = 0.0
var stiffness: float
var damping_ratio: float


func _init(k: float, zeta: float, initial: float = 0.0) -> void:
	stiffness = k
	damping_ratio = zeta
	value = initial


func step(target: float, dt: float) -> float:
	var c: float = 2.0 * damping_ratio * sqrt(stiffness)
	var left: float = dt
	while left > 0.0:
		var h: float = minf(left, MAX_STEP)
		velocity += (stiffness * (target - value) - c * velocity) * h
		value += velocity * h
		left -= h
	return value


## Golpe instantáneo (cambio de marcha, aterrizaje de wheelie).
func kick(dv: float) -> void:
	velocity += dv
