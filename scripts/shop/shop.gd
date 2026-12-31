class_name Shop
extends RefCounted
## Tienda: concesionario de motos, piezas nuevas por nivel, mercado diario de usados, cajas de piezas,
## venta de motos y ampliación del garaje. Todo persiste en SaveManager.

signal changed

const MOTO_SELL_RATIO: float = 0.6
const SLOT_BASE_PRICE: int = 4000
const USED_STOCK: int = 6
const CRATES: Array[Dictionary] = [
	{"name": "CAJA CALLE", "price": 160, "quality": 1, "color": Color("9aa0a8")},
	{"name": "CAJA DEPORTIVA", "price": 480, "quality": 2, "color": Color("2e8bff")},
	{"name": "CAJA COMPETICIÓN", "price": 950, "quality": 3, "color": Color("ffb020")},
]
const TIER_NAMES: PackedStringArray = ["", "CALLE", "DEPORTIVA", "COMPETICIÓN"]
const TIER_COLORS: Array[Color] = [Color.WHITE, Color("9aa0a8"), Color("2e8bff"), Color("ffb020")]

var motos: Array[MotoData] = []
var workshop: Workshop
var _save: Node


func _init(save_manager: Node) -> void:
	_save = save_manager
	workshop = Workshop.new(save_manager)
	for path in GameSettings.MOTO_PATHS:
		motos.append(load(path))
	ensure_starter(save_manager, motos)


## Partidas antiguas (sin concesionario): se conserva la moto elegida y se regala la más barata.
static func ensure_starter(save: Node, list: Array[MotoData]) -> void:
	if not save.owned_motos.is_empty():
		return
	var sel: MotoData = list[clampi(save.selected_moto, 0, list.size() - 1)]
	save.owned_motos.append(String(sel.category))
	var cheap: MotoData = list[0]
	for m in list:
		if m.price < cheap.price:
			cheap = m
	if not save.owned_motos.has(String(cheap.category)):
		save.owned_motos.append(String(cheap.category))
	# También las motos con las que ya se corrió o se instalaron piezas.
	for m in list:
		var c: String = String(m.category)
		if (save.best_et.has(c) or save.installed.has(c)) and not save.owned_motos.has(c):
			save.owned_motos.append(c)
	save.garage_slots = maxi(save.garage_slots, save.owned_motos.size())
	save.save()


func money() -> int:
	return _save.money


# --- Concesionario -------------------------------------------------------------------------------
func owns_moto(m: MotoData) -> bool:
	return _save.owned_motos.has(String(m.category))


func free_slots() -> int:
	return _save.garage_slots - _save.owned_motos.size()


func buy_moto(m: MotoData) -> String:
	if owns_moto(m):
		return "Ya la tienes"
	if free_slots() <= 0:
		return "Garaje lleno: amplíalo o vende una moto"
	if _save.money < m.price:
		return "Dinero insuficiente"
	_save.money -= m.price
	_save.owned_motos.append(String(m.category))
	_commit()
	return ""


func moto_sell_price(m: MotoData) -> int:
	return roundi(m.price * MOTO_SELL_RATIO)


## Las piezas instaladas vuelven al inventario; no se puede vender la última moto.
func sell_moto(m: MotoData) -> String:
	if not owns_moto(m):
		return "No es tuya"
	if _save.owned_motos.size() <= 1:
		return "No puedes quedarte sin moto"
	_save.owned_motos.erase(String(m.category))
	_save.installed.erase(String(m.category))
	_save.money += moto_sell_price(m)
	var sel: MotoData = motos[clampi(_save.selected_moto, 0, motos.size() - 1)]
	if sel == m:
		for i in motos.size():
			if owns_moto(motos[i]):
				_save.selected_moto = i
				break
	_commit()
	return ""


func slot_price() -> int:
	return SLOT_BASE_PRICE * (_save.garage_slots - SaveManager.START_SLOTS + 1)


func buy_slot() -> String:
	var p: int = slot_price()
	if _save.money < p:
		return "Dinero insuficiente"
	_save.money -= p
	_save.garage_slots += 1
	_commit()
	return ""


# --- Piezas nuevas ---------------------------------------------------------------------------------
func buy_part(part: PartData) -> String:
	if workshop.owns(part):
		return "Ya la tienes"
	if _save.money < part.price:
		return "Dinero insuficiente"
	workshop.buy(part)
	_save.used_parts.erase(String(part.id))
	_commit()
	return ""


## Una pieza usada se vende según su estado.
func part_sell_price(part: PartData) -> int:
	return roundi(part.price * Workshop.SELL_RATIO * float(_save.used_parts.get(String(part.id), 1.0)))


func sell_part(part: PartData) -> String:
	if not workshop.owns(part):
		return "No es tuya"
	var value: int = part_sell_price(part)
	workshop.sell(part)
	# Workshop.sell paga el 50 %; se corrige al valor según estado.
	_save.money += value - roundi(part.price * Workshop.SELL_RATIO)
	_save.used_parts.erase(String(part.id))
	_commit()
	return ""


# --- Mercado de usados (cambia cada día) -------------------------------------------------------------
func market_stock() -> Array:
	var day: int = int(Time.get_unix_time_from_system() / 86400.0)
	if int(_save.market.get("day", -1)) != day:
		var rng := RandomNumberGenerator.new()
		rng.seed = day * 7919
		var pool: Array[PartData] = workshop.parts.duplicate()
		var stock: Array = []
		while stock.size() < USED_STOCK and not pool.is_empty():
			var part: PartData = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			var cond: float = snappedf(rng.randf_range(0.45, 0.95), 0.01)
			stock.append({"id": String(part.id), "cond": cond, "price": roundi(part.price * cond * 0.65), "sold": false})
		_save.market = {"day": day, "stock": stock}
		_save.save()
	return _save.market["stock"]


func market_part(entry: Dictionary) -> PartData:
	for p in workshop.parts:
		if String(p.id) == entry["id"]:
			return p
	return null


func buy_used(entry: Dictionary) -> String:
	var part: PartData = market_part(entry)
	if part == null or entry["sold"]:
		return "Ya no está disponible"
	if workshop.owns(part):
		return "Ya tienes esa pieza"
	if _save.money < int(entry["price"]):
		return "Dinero insuficiente"
	_save.money -= int(entry["price"])
	_save.inventory.append(String(part.id))
	_save.used_parts[String(part.id)] = float(entry["cond"])
	entry["sold"] = true
	_commit()
	return ""


func seconds_to_restock() -> int:
	var now: float = Time.get_unix_time_from_system()
	return int((floor(now / 86400.0) + 1.0) * 86400.0 - now)


# --- Cajas de piezas -------------------------------------------------------------------------------
## Devuelve la pieza obtenida, o null si no hay dinero o ya tienes todas las de ese nivel
## (en ese caso no se cobra).
func open_crate(i: int) -> PartData:
	var crate: Dictionary = CRATES[i]
	if _save.money < int(crate["price"]):
		return null
	var pool: Array[PartData] = workshop.parts.filter(func(p: PartData) -> bool:
		return p.quality == int(crate["quality"]) and not workshop.owns(p))
	if pool.is_empty():
		return null
	_save.money -= int(crate["price"])
	var part: PartData = pool[randi() % pool.size()]
	_save.inventory.append(String(part.id))
	_save.used_parts.erase(String(part.id))
	_commit()
	return part


func crate_left(i: int) -> int:
	return workshop.parts.filter(func(p: PartData) -> bool:
		return p.quality == int(CRATES[i]["quality"]) and not workshop.owns(p)).size()


func _commit() -> void:
	_save.save()
	changed.emit()
