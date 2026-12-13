extends Node
## Opciones elegidas por el jugador (estado global real) y enlaces de mando.

const MOTO_PATHS: PackedStringArray = [
	"res://data/motorcycles/street_125.tres",
	"res://data/motorcycles/sport_300.tres",
	"res://data/motorcycles/pique_2t_115.tres",
	"res://data/motorcycles/d2t_drag_2t.tres",
	"res://data/motorcycles/d2r_drag_real.tres",
	"res://data/motorcycles/super_600.tres",
	"res://data/motorcycles/hiper_1000.tres",
	"res://data/motorcycles/crucero_1200.tres",
	"res://data/motorcycles/halcon_1300.tres",
	"res://data/motorcycles/v_brisa_150.tres",
	"res://data/motorcycles/v_clasica_350.tres",
	"res://data/motorcycles/v_cumbre_450.tres",
	"res://data/motorcycles/v_corsario_900.tres",
	"res://data/motorcycles/v_furia_800.tres",
	"res://data/motorcycles/v_vertice_1000.tres",
	"res://data/motorcycles/v_bravo_1600.tres",
	"res://data/motorcycles/v_andes_1700.tres",
	"res://data/motorcycles/v_diablo_1800.tres",
	"res://data/motorcycles/rxq_rx_qm.tres",
	"res://data/motorcycles/rxq_cafe_250.tres",
	"res://data/motorcycles/rxq_scrambler_400.tres",
	"res://data/motorcycles/rxq_bobber_1200.tres",
	"res://data/motorcycles/rxq_enduro_250.tres",
	"res://data/motorcycles/rxq_naked_600.tres",
	"res://data/motorcycles/rxq_pique_4t_150.tres",
	"res://data/motorcycles/rxq_street_125.tres",
	"res://data/motorcycles/rxq_motard_450.tres",
	"res://data/motorcycles/rxq_tracker_500.tres",
	"res://data/motorcycles/cr_mt09.tres",
	"res://data/motorcycles/cr_r1m.tres",
	"res://data/motorcycles/cr_panigale_v4.tres",
	"res://data/motorcycles/cr_r1200s.tres",
	"res://data/motorcycles/cr_dt125.tres",
	"res://data/motorcycles/cr_ax100.tres"]
const CATALOG_PATH: String = "res://data/customization/catalog.tres"
const RACE_PATHS: PackedStringArray = ["res://data/races/eighth_mile.tres", "res://data/races/quarter_mile.tres"]
const DRIVING_MODES: PackedStringArray = ["professional", "intermediate", "simplified"]
const DRIVING_MODE_PATH: String = "res://data/driving_modes/%s.tres"
const TRACKS: PackedStringArray = ["drag_strip", "urban_night", "desert_sunset", "airfield", "drag_strip_rain"]
const TRACK_PATH: String = "res://data/tracks/%s.tres"
const OPPONENTS: PackedStringArray = ["rookie", "competitive", "champion"]
const OPPONENT_PATH: String = "res://data/opponents/%s.tres"
const CUSTOM_DISTANCE_MIN: float = 50.0
const CUSTOM_DISTANCE_MAX: float = 1000.0
const LOCALE: String = "es"
const GAMEPAD: Dictionary = {
	&"throttle": [JOY_AXIS_TRIGGER_RIGHT, true], &"clutch": [JOY_AXIS_TRIGGER_LEFT, true],
	&"brake": [JOY_BUTTON_B, false], &"shift_up": [JOY_BUTTON_RIGHT_SHOULDER, false],
	&"shift_down": [JOY_BUTTON_LEFT_SHOULDER, false], &"toggle_camera": [JOY_BUTTON_Y, false],
	&"pause": [JOY_BUTTON_START, false],
}

var driving_mode: int = 2
var traction_control: bool = true
var anti_wheelie: bool = true
var race_index: int = 1           ## índice en RACE_PATHS; RACE_PATHS.size() = distancia personalizada
var custom_distance_m: float = 300.0
var track_index: int = 0
var opponent_index: int = 1


func _ready() -> void:
	TranslationServer.set_locale(LOCALE)
	for action: StringName in GAMEPAD:
		var binding: Array = GAMEPAD[action]
		var event: InputEvent
		if binding[1]:
			event = InputEventJoypadMotion.new()
			(event as InputEventJoypadMotion).axis = binding[0]
			(event as InputEventJoypadMotion).axis_value = 1.0
		else:
			event = InputEventJoypadButton.new()
			(event as InputEventJoypadButton).button_index = binding[0]
		InputMap.action_add_event(action, event)
	UserSettings.apply_all.call_deferred()


func assists() -> AssistSettings:
	var mode: AssistSettings = (load(DRIVING_MODE_PATH % DRIVING_MODES[driving_mode]) as AssistSettings).duplicate()
	if mode.configurable:
		mode.traction_control = traction_control
		mode.anti_wheelie = anti_wheelie
	return mode


func race_config() -> RaceConfig:
	if race_index < RACE_PATHS.size():
		return load(RACE_PATHS[race_index])
	var custom: RaceConfig = (load(RACE_PATHS[RACE_PATHS.size() - 1]) as RaceConfig).duplicate()
	custom.distance_m = clampf(custom_distance_m, CUSTOM_DISTANCE_MIN, CUSTOM_DISTANCE_MAX)
	custom.display_name = "%d m" % roundi(custom.distance_m)
	return custom


func track() -> TrackConditions:
	return load(TRACK_PATH % TRACKS[clampi(track_index, 0, TRACKS.size() - 1)])


func opponent_profile() -> AIProfile:
	return load(OPPONENT_PATH % OPPONENTS[opponent_index])


func selected_moto() -> MotoData:
	return load(MOTO_PATHS[clampi(SaveManager.selected_moto, 0, MOTO_PATHS.size() - 1)])


func catalog() -> CustomizationCatalog:
	return load(CATALOG_PATH)
