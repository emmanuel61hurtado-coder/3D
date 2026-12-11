extends Node
## Precarga en segundo plano (autoload): mientras el jugador está en el menú, carga en hilos aparte
## los modelos, texturas y HDRIs que usan garaje, taller y carrera, y mantiene la referencia para que
## Godot los tenga en caché. Así entrar a cada pantalla ya no espera al disco.

const ROOTS: PackedStringArray = ["res://assets/models", "res://assets/textures", "res://assets/hdri",
	"res://assets/crowd", "res://assets/ui/covers"]
const EXTENSIONS: PackedStringArray = ["glb", "gltf", "jpg", "jpeg", "png", "hdr", "exr", "webp"]
const PARALLEL: int = 3

var _queue: PackedStringArray = []
var _active: PackedStringArray = []
var _cache: Array[Resource] = []
var total: int = 0


func _ready() -> void:
	# Solo la moto elegida: precargar las 18 agotaba la VRAM (VkResult -10) en GPUs AMD.
	var m: MotoData = GameSettings.selected_moto()
	for path in [m.model_path, m.rival_model_path]:
		if not path.is_empty():
			_queue.append(path)
	for r in ROOTS:
		_scan(r)
	total = _queue.size()


func _scan(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		var file: String = f.trim_suffix(".import").trim_suffix(".remap")
		if file.get_extension().to_lower() in EXTENSIONS and not _queue.has(dir_path + "/" + file):
			_queue.append(dir_path + "/" + file)
	for sub in d.get_directories():
		_scan(dir_path + "/" + sub)


func _process(_delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var status := ResourceLoader.load_threaded_get_status(_active[i])
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_cache.append(ResourceLoader.load_threaded_get(_active[i]))
			_active.remove_at(i)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_active.remove_at(i)
	while _active.size() < PARALLEL and not _queue.is_empty():
		var path: String = _queue[0]
		_queue.remove_at(0)
		if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
			if ResourceLoader.load_threaded_request(path, "", true) == OK:
				_active.append(path)
	if _queue.is_empty() and _active.is_empty():
		set_process(false)
		_warm_up()


## Calentamiento: garaje, taller y carrera se montan una vez en un viewport oculto de 64×64 para que
## Godot compile sus shaders y suba sus mallas a la GPU mientras el jugador está en el menú.
## Sin esto la primera entrada a cada pantalla se congelaba ~1 s compilando.
const WARM_SCENES: PackedStringArray = ["res://scenes/garage/garage.tscn", "res://scenes/workshop/workshop.tscn",
	"res://scenes/races/race.tscn"]
var warming: bool = false
var warmed: bool = false
signal warm_finished


func _warm_up() -> void:
	if warmed or warming:
		return
	warming = true
	var motor: int = AudioServer.get_bus_index(UserSettings.ENGINE_BUS)
	for path in WARM_SCENES:
		await get_tree().process_frame
		var vp := SubViewport.new()
		vp.size = Vector2i(64, 64)
		vp.own_world_3d = true
		vp.audio_listener_enable_3d = false
		vp.audio_listener_enable_2d = false
		add_child(vp)
		if motor >= 0:
			AudioServer.set_bus_mute(motor, true)
		vp.add_child((load(path) as PackedScene).instantiate())
		for k in 3:
			await get_tree().process_frame
		vp.queue_free()
		await get_tree().process_frame
		if motor >= 0:
			AudioServer.set_bus_mute(motor, false)
	warming = false
	warmed = true
	warm_finished.emit()


func done() -> bool:
	return warmed
