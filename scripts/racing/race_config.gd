class_name RaceConfig
extends Resource
## Reglas de una carrera de aceleración.

@export var display_name: String = ""
@export var distance_m: float = 0.0
@export var split_names: PackedStringArray = PackedStringArray()
@export var split_marks_m: PackedFloat32Array = PackedFloat32Array()
@export var stage_time_s: float = 0.0          ## tiempo en pre-stage antes de los ámbar
@export var random_delay_min_s: float = 0.0
@export var random_delay_max_s: float = 0.0
@export var amber_count: int = 3
@export var amber_interval_s: float = 0.0
@export var max_race_time_s: float = 0.0
@export var results_delay_s: float = 0.0
@export var prize_money: int = 0
