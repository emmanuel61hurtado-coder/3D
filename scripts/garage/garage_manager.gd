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
	var all: Array[MotoData] = []
	for path in GameSettings.MOTO_PATHS:
		all.append(load(path))
	Shop.ensure_starter(SaveManager, all)
	# Solo las motos compradas en el concesionario.
	for m in all:
		if SaveManager.owned_motos.has(String(m.category)):
			motos.append(m)
	var sel: MotoData = all[clampi(SaveManager.selected_moto, 0, all.size() - 1)]
	index = maxi(motos.find(sel), 0)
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
	SaveManager.selected_moto = maxi(GameSettings.MOTO_PATHS.find(current().resource_path), 0)
	SaveManager.set_look(current().category, look)
	SaveManager.save()
