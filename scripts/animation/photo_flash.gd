class_name PhotoFlash
extends OmniLight3D
## Flash de cámara de un fotógrafo: ráfagas desfasadas más frecuentes cuanto más ánimo hay.

const PEAK: float = 7.0
const DECAY: float = 28.0

var _rng := RandomNumberGenerator.new()
var _cooldown: float = 0.0


func _ready() -> void:
	_rng.randomize()
	light_color = Color(0.92, 0.95, 1.0)
	omni_range = 7.0
	light_energy = 0.0
	shadow_enabled = false


func _process(delta: float) -> void:
	light_energy *= exp(-DECAY * delta)
	_cooldown -= delta
	if _cooldown <= 0.0:
		var mood: float = CrowdMood.excitement
		_cooldown = _rng.randf_range(0.25, 1.8) / maxf(mood, 0.1)
		if mood > 0.45:
			light_energy = PEAK
			# Ráfaga: segundo disparo inmediato en la mitad de las ocasiones.
			if _rng.randf() < 0.5:
				_cooldown = 0.12
