extends SceneTree
## Pruebas de piezas, taller y economía: godot --headless --path . -s res://tests/test_parts.gd

const TEST_SAVE: String = "user://test_save.json"

var _failures: int = 0


func _init() -> void:
	var base: MotoData = load("res://data/motorcycles/rxq_street_125.tres")
	var save: Node = load("res://scripts/save_system/save_manager.gd").new()
	save.save_path = TEST_SAVE
	var shop := Workshop.new(save)
	check(shop.parts.size() >= 15, "catálogo de piezas cargado (%d)" % shop.parts.size())
	var exhaust: PartData = _find(shop, &"exhaust_sport")
	var slick: PartData = _find(shop, &"tires_slick")
	var et0: float = QuarterMileEstimator.estimate(base)["et"]
	var tuned: MotoData = UpgradeManager.apply(base, [exhaust] as Array[PartData])
	check(is_equal_approx(base.peak_torque_nm, 10.5), "el recurso base no se modifica")
	check(QuarterMileEstimator.estimate(tuned)["et"] < et0, "escape baja el tiempo")
	for part in shop.parts:
		var after: float = QuarterMileEstimator.estimate(shop.preview(base, part))["et"]
		print("  %-36s %+.3f s" % [part.display_name, after - et0])
	var start: int = shop.money()
	check(not shop.install(base, exhaust), "no se instala sin comprar")
	check(shop.buy(exhaust) and shop.money() == start - exhaust.price, "comprar descuenta dinero")
	check(not shop.buy(exhaust), "no se compra dos veces")
	check(shop.install(base, exhaust) and shop.is_installed(base, exhaust), "instalar")
	check(QuarterMileEstimator.estimate(shop.effective(base))["et"] < et0, "la moto efectiva usa la pieza")
	save.money = 0
	check(not shop.buy(slick), "sin dinero no se compra")
	check(shop.sell(exhaust) and not shop.is_installed(base, exhaust) and save.money == roundi(exhaust.price * Workshop.SELL_RATIO), "vender retira y reembolsa")
	var reloaded: Node = load("res://scripts/save_system/save_manager.gd").new()
	reloaded.save_path = TEST_SAVE
	reloaded._ready()
	check(reloaded.money == save.money, "el guardado persiste")
	DirAccess.remove_absolute(TEST_SAVE)
	DirAccess.remove_absolute(TEST_SAVE + ".bak")
	save.free()
	reloaded.free()
	print("FALLOS: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _find(shop: Workshop, id: StringName) -> PartData:
	for p in shop.parts:
		if p.id == id:
			return p
	return null


func check(ok: bool, label: String) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
