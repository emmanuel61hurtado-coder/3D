class_name TrackConditions
extends Resource
## Condiciones ambientales y de pista. Afectan a la densidad del aire (potencia y arrastre) y al agarre.

const REFERENCE_DENSITY: float = 1.184   ## kg/m³ a 25 °C, 1013,25 hPa, aire seco (referencia de potencia)
const DRY_AIR_R: float = 287.058
const VAPOR_R: float = 461.495
const KELVIN: float = 273.15
const WET_GRIP: float = 0.62                ## agarre relativo sobre asfalto completamente mojado

enum TimeOfDay { DAY, SUNSET, NIGHT }
enum Weather { CLEAR, OVERCAST, RAIN, FOG }
enum Venue { DRAG_STRIP, URBAN_NIGHT, DESERT_HIGHWAY, AIRFIELD }

@export var display_name: String = ""
@export var venue: Venue = Venue.DRAG_STRIP
@export_file("*.jpg", "*.png") var cover_path: String = ""   ## portada del escenario (menú)
@export var air_temp_c: float = 25.0
@export_range(0.0, 100.0) var humidity_pct: float = 0.0
@export var pressure_hpa: float = 1013.25
@export var track_temp_c: float = 25.0
@export var surface_name: String = ""
@export var surface_grip: float = 1.0      ## multiplicador del coeficiente del neumático
@export_range(0.0, 1.0) var wetness: float = 0.0
@export_group("Ambientación")
@export var time_of_day: TimeOfDay = TimeOfDay.DAY
@export var weather: Weather = Weather.CLEAR
@export_file("*.hdr", "*.exr") var sky_path: String = ""
@export var sky_energy: float = 1.0
@export var sun_elevation_deg: float = 45.0
@export var sun_azimuth_deg: float = -40.0
@export var sun_color: Color = Color.WHITE
@export var sun_energy: float = 1.0
@export var fog_density: float = 0.0           ## niebla de distancia
@export var volumetric_density: float = 0.0
@export var exposure: float = 1.0


## Densidad de aire húmedo (ecuación de gas ideal con presión de vapor de Tetens).
func air_density() -> float:
	var t_k: float = air_temp_c + KELVIN
	var p_sat: float = 6.1078 * pow(10.0, 7.5 * air_temp_c / (air_temp_c + 237.3))
	var p_vapor: float = humidity_pct / 100.0 * p_sat
	var p_dry: float = pressure_hpa - p_vapor
	return (p_dry * 100.0) / (DRY_AIR_R * t_k) + (p_vapor * 100.0) / (VAPOR_R * t_k)


## Factor de potencia de un motor atmosférico respecto a la referencia.
func power_factor() -> float:
	return air_density() / REFERENCE_DENSITY


## Agarre según la ventana de temperatura del neumático.
func grip_factor(moto: MotoData) -> float:
	var deviation: float = (track_temp_c - moto.tire_optimal_temp_c) / moto.tire_temp_window_c
	return surface_grip * clampf(1.0 - 0.15 * deviation * deviation, 0.7, 1.0) * lerpf(1.0, WET_GRIP, wetness)
