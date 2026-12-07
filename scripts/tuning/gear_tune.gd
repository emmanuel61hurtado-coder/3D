class_name GearTune
extends RefCounted
## Reglaje de transmisión por moto (como un banco de ajuste): dientes de piñón y corona y el recorrido
## (relación) de cada marcha. Se guarda en SaveManager.tunes y se aplica sobre la moto efectiva.

const FRONT_RANGE: int = 3          ## ± dientes de piñón respecto al de serie
const REAR_RANGE: int = 8           ## ± dientes de corona
const GEAR_MIN: float = 0.85        ## multiplicador mínimo/máximo de cada relación
const GEAR_MAX: float = 1.15


static func get_tune(moto: MotoData, save: Node) -> Dictionary:
	var tunes: Dictionary = save.get("tunes") if save.get("tunes") is Dictionary else {}
	var t: Dictionary = tunes.get(String(moto.category), {})
	var gears: Array = t.get("gears", [])
	while gears.size() < moto.gear_ratios.size():
		gears.append(1.0)
	return {"front": int(t.get("front", moto.front_sprocket)), "rear": int(t.get("rear", moto.rear_sprocket)), "gears": gears}


static func set_tune(moto: MotoData, tune: Dictionary, save: Node) -> void:
	save.tunes[String(moto.category)] = tune
	save.save()


static func reset(moto: MotoData, save: Node) -> void:
	save.tunes.erase(String(moto.category))
	save.save()


## Aplica el reglaje sobre una moto ya duplicada (no toca el recurso base).
static func apply(moto: MotoData, tune: Dictionary) -> void:
	if moto.front_sprocket > 0 and moto.rear_sprocket > 0:
		var stock: float = float(moto.rear_sprocket) / moto.front_sprocket
		var now: float = float(tune["rear"]) / maxi(int(tune["front"]), 1)
		moto.final_drive *= now / stock
		moto.front_sprocket = int(tune["front"])
		moto.rear_sprocket = int(tune["rear"])
	var ratios := moto.gear_ratios.duplicate()
	for i in ratios.size():
		ratios[i] *= clampf(float(tune["gears"][i]), GEAR_MIN, GEAR_MAX)
	moto.gear_ratios = ratios
