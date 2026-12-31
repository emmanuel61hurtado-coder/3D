extends Node
## Guardado local versionado en user:// con escritura atómica, copia de seguridad y migración.

const SAVE_PATH: String = "user://save.json"
const BACKUP_PATH: String = "user://save.backup.json"
const FORMAT_VERSION: int = 5
const START_SLOTS: int = 3
const START_MONEY: int = 2000

var save_path: String = SAVE_PATH     ## las pruebas usan otra ruta
var best_et: Dictionary = {}
var selected_moto: int = 0
var looks: Dictionary = {}            ## categoría -> MotoLook serializado
var money: int = START_MONEY
var inventory: Array = []             ## ids de piezas poseídas
var installed: Dictionary = {}        ## categoría de moto -> {ranura: id}
var tunes: Dictionary = {}           ## categoría de moto -> reglaje de transmisión (GearTune)
var settings: Dictionary = {}         ## opciones del jugador (calidad gráfica, cámara...)
var owned_motos: Array = []           ## categorías de motos compradas (concesionario)
var garage_slots: int = START_SLOTS   ## plazas del garaje
var used_parts: Dictionary = {}       ## id de pieza comprada usada -> estado 0..1
var market: Dictionary = {}           ## mercado de usados del día: {"day": n, "stock": [...]}


func _ready() -> void:
	if not _load_from(save_path):
		_load_from(BACKUP_PATH)


func _load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int(data.get("version", 0)) > FORMAT_VERSION:
		push_warning("Guardado no válido: %s" % path)
		return false
	# Campos ausentes en versiones antiguas toman su valor por defecto (migración v1/v2 → v3).
	best_et = _dict(data, "best_et")
	selected_moto = int(data.get("selected_moto", 0))
	looks = _dict(data, "looks")
	money = maxi(int(data.get("money", START_MONEY)), 0)
	inventory = data.get("inventory", []) if data.get("inventory", []) is Array else []
	installed = _dict(data, "installed")
	settings = _dict(data, "settings")
	tunes = _dict(data, "tunes")
	used_parts = _dict(data, "used_parts")
	market = _dict(data, "market")
	garage_slots = maxi(int(data.get("garage_slots", START_SLOTS)), START_SLOTS)
	owned_motos = data.get("owned_motos", []) if data.get("owned_motos", []) is Array else []
	return true


func get_best(category: StringName) -> float:
	return float(best_et.get(String(category), 0.0))


## Devuelve true si es récord nuevo.
func submit_et(category: StringName, et: float) -> bool:
	var best: float = get_best(category)
	if best > 0.0 and et >= best:
		return false
	best_et[String(category)] = et
	save()
	return true


func add_money(amount: int) -> void:
	money += amount
	save()


func get_look(category: StringName) -> MotoLook:
	return MotoLook.from_dict(looks.get(String(category), {}))


func set_look(category: StringName, look: MotoLook) -> void:
	looks[String(category)] = look.to_dict()


func save() -> void:
	var text: String = JSON.stringify({"version": FORMAT_VERSION, "best_et": best_et, "selected_moto": selected_moto,
		"looks": looks, "money": money, "inventory": inventory, "installed": installed, "settings": settings, "tunes": tunes,
		"owned_motos": owned_motos, "garage_slots": garage_slots, "used_parts": used_parts, "market": market})
	var tmp: String = save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(text)
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, BACKUP_PATH if save_path == SAVE_PATH else save_path + ".bak")
	DirAccess.rename_absolute(tmp, save_path)


func _dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	return value if value is Dictionary else {}
