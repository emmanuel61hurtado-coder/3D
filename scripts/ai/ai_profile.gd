class_name AIProfile
extends Resource
## Comportamiento de un rival. Solo decide entradas; nunca toca la física.

@export var display_name: String = ""
@export var reaction_mean_s: float = 0.0
@export var reaction_spread_s: float = 0.0
@export var launch_throttle: float = 0.0
@export var shift_rpm_ratio: float = 0.0       ## fracción de rev_limit_rpm
@export var shift_spread_ratio: float = 0.0
@export var mistake_chance: float = 0.0        ## probabilidad de cambio tardío
@export var mistake_delay_s: float = 0.0
