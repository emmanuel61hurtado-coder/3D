extends Node
## Opciones elegidas por el jugador (estado global real).

const MOTO_PATH: String = "res://data/motorcycles/street_125.tres"
const RACE_PATH: String = "res://data/races/quarter_mile.tres"
const OPPONENTS: PackedStringArray = ["rookie", "competitive", "champion"]
const OPPONENT_PATH: String = "res://data/opponents/%s.tres"
const LOCALE: String = "es"

var automatic: bool = true
var assisted: bool = true
var opponent_index: int = 1


func _ready() -> void:
	TranslationServer.set_locale(LOCALE)


func opponent_profile() -> AIProfile:
	return load(OPPONENT_PATH % OPPONENTS[opponent_index])
