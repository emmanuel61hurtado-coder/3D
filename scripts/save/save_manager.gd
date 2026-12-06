extends Node
## Guardado local versionado en user://.

const SAVE_PATH: String = "user://save.json"
const FORMAT_VERSION: int = 1

var best_et: Dictionary = {}


func _ready() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary and int(data.get("version", 0)) == FORMAT_VERSION:
		best_et = data.get("best_et", {})


func get_best(category: StringName) -> float:
	return float(best_et.get(String(category), 0.0))


## Devuelve true si es récord nuevo.
func submit_et(category: StringName, et: float) -> bool:
	var best: float = get_best(category)
	if best > 0.0 and et >= best:
		return false
	best_et[String(category)] = et
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version": FORMAT_VERSION, "best_et": best_et}))
	return true
