extends Node
## Guardado local versionado en user://. Migra formatos antiguos al cargar.

const SAVE_PATH: String = "user://save.json"
const FORMAT_VERSION: int = 2

var best_et: Dictionary = {}
var selected_moto: int = 0
var looks: Dictionary = {}   ## categoría -> diccionario de MotoLook


func _ready() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or int(data.get("version", 0)) > FORMAT_VERSION:
		return
	best_et = data.get("best_et", {})
	selected_moto = int(data.get("selected_moto", 0))   # v1 no lo tenía: valor por defecto
	looks = data.get("looks", {})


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


func get_look(category: StringName) -> MotoLook:
	return MotoLook.from_dict(looks.get(String(category), {}))


func set_look(category: StringName, look: MotoLook) -> void:
	looks[String(category)] = look.to_dict()


func save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version": FORMAT_VERSION, "best_et": best_et, "selected_moto": selected_moto, "looks": looks}))
