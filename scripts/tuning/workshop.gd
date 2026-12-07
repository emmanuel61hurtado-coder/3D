class_name Workshop
extends RefCounted
## Inventario, compra/venta e instalación de piezas. Persiste a través del gestor de guardado inyectado.

signal changed

const PARTS_DIR: String = "res://data/parts/"
const SELL_RATIO: float = 0.5

var parts: Array[PartData] = []
var _save: Node


func _init(save_manager: Node) -> void:
	_save = save_manager
	for file in ResourceLoader.list_directory(PARTS_DIR):
		if file.ends_with(".tres"):
			parts.append(load(PARTS_DIR + file))
	parts.sort_custom(func(a: PartData, b: PartData) -> bool:
		return a.category < b.category or (a.category == b.category and a.price < b.price))


func money() -> int:
	return _save.money


func owns(part: PartData) -> bool:
	return _save.inventory.has(String(part.id))


func is_installed(moto: MotoData, part: PartData) -> bool:
	return _installed_map(moto).get(String(part.slot), "") == String(part.id)


func installed_parts(moto: MotoData) -> Array[PartData]:
	var result: Array[PartData] = []
	var map: Dictionary = _installed_map(moto)
	for part in parts:
		if map.get(String(part.slot), "") == String(part.id):
			result.append(part)
	return result


func effective(base: MotoData) -> MotoData:
	var moto: MotoData = UpgradeManager.apply(base, installed_parts(base))
	GearTune.apply(moto, GearTune.get_tune(base, _save))
	return moto


## Moto efectiva si se instalara `part` (sustituyendo la de su ranura).
func preview(base: MotoData, part: PartData) -> MotoData:
	var list: Array[PartData] = installed_parts(base).filter(func(p: PartData) -> bool: return p.slot != part.slot)
	list.append(part)
	var moto: MotoData = UpgradeManager.apply(base, list)
	GearTune.apply(moto, GearTune.get_tune(base, _save))
	return moto


func buy(part: PartData) -> bool:
	if owns(part) or _save.money < part.price:
		return false
	_save.money -= part.price
	_save.inventory.append(String(part.id))
	_commit()
	return true


func sell(part: PartData) -> bool:
	if not owns(part):
		return false
	for category in _save.installed:
		var map: Dictionary = _save.installed[category]
		if map.get(String(part.slot), "") == String(part.id):
			map.erase(String(part.slot))
	_save.inventory.erase(String(part.id))
	_save.money += roundi(part.price * SELL_RATIO)
	_commit()
	return true


## Una unidad por pieza: instalarla en una moto la retira de cualquier otra.
func install(moto: MotoData, part: PartData) -> bool:
	if not owns(part) or not part.is_compatible(moto):
		return false
	for category in _save.installed:
		var map: Dictionary = _save.installed[category]
		if map.get(String(part.slot), "") == String(part.id):
			map.erase(String(part.slot))
	var target: Dictionary = _save.installed.get(String(moto.category), {})
	target[String(part.slot)] = String(part.id)
	_save.installed[String(moto.category)] = target
	_commit()
	return true


func uninstall(moto: MotoData, part: PartData) -> bool:
	if not is_installed(moto, part):
		return false
	_installed_map(moto).erase(String(part.slot))
	_commit()
	return true


func _installed_map(moto: MotoData) -> Dictionary:
	return _save.installed.get(String(moto.category), {})


func _commit() -> void:
	_save.save()
	changed.emit()
