class_name GarageManager
extends RefCounted
## Selección de moto y estética. Persiste mediante SaveManager.

signal changed

var catalog: CustomizationCatalog
var motos: Array[MotoData] = []
var index: int
var look: MotoLook


func _init() -> void:
	catalog = GameSettings.catalog()
	for path in GameSettings.MOTO_PATHS:
		motos.append(load(path))
	index = clampi(SaveManager.selected_moto, 0, motos.size() - 1)
	look = SaveManager.get_look(current().category)


func current() -> MotoData:
	return motos[index]


func cycle_moto(step: int) -> void:
	SaveManager.set_look(current().category, look)
	index = wrapi(index + step, 0, motos.size())
	look = SaveManager.get_look(current().category)
	changed.emit()


func select(i: int) -> void:
	if i == index:
		return
	cycle_moto(i - index)


func set_option(option: StringName, value: int) -> void:
	look.set(option, value)
	changed.emit()


func commit() -> void:
	SaveManager.selected_moto = index
	SaveManager.set_look(current().category, look)
	SaveManager.save()
