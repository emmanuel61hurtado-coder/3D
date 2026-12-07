class_name PartData
extends Resource
## Pieza mecánica: datos, compatibilidad, precio y modificadores reales sobre MotoData.

enum Category { ENGINE, INTAKE, EXHAUST, ELECTRONICS, TRANSMISSION, SUSPENSION, TIRES, BRAKES, AERO }
const CATEGORY_KEYS: PackedStringArray = ["CAT_ENGINE", "CAT_INTAKE", "CAT_EXHAUST", "CAT_ELECTRONICS",
	"CAT_TRANSMISSION", "CAT_SUSPENSION", "CAT_TIRES", "CAT_BRAKES", "CAT_AERO"]

@export var id: StringName = &""
@export var display_name: String = ""
@export var category: Category = Category.ENGINE
@export var slot: StringName = &""                      ## solo una pieza instalada por ranura
@export_range(1, 3) var quality: int = 1                ## 1 calle · 2 deportiva · 3 competición
@export var price: int = 0
@export var compatible: PackedStringArray = PackedStringArray()   ## categorías de moto; vacío = todas
@export_enum("Cualquiera:0", "Solo 2T:2", "Solo 4T:4") var requires_stroke: int = 0
@export_enum("Cualquiera:-1", "Carburador:0", "Inyección:1") var requires_induction: int = -1
@export_group("Modificadores")
@export var displacement_mult: float = 1.0                ## cilindro/carrera mayor: más cc y par proporcional
@export var rpm_curve_shift: float = 0.0                  ## desplaza el pico de par hacia arriba (+) o abajo (−) del rango
@export var torque_mult: float = 1.0
@export var rev_limit_add_rpm: float = 0.0
@export var mass_add_kg: float = 0.0
@export var grip_mult: float = 1.0
@export var drag_mult: float = 1.0
@export var shift_time_mult: float = 1.0
@export var final_drive_mult: float = 1.0
@export var friction_mult: float = 1.0
@export var throttle_response_mult: float = 1.0
@export var clutch_capacity_mult: float = 1.0
@export var brake_mult: float = 1.0
@export var tire_temp_add_c: float = 0.0


func is_compatible(moto: MotoData) -> bool:
	if requires_stroke != 0 and moto.engine_stroke != requires_stroke:
		return false
	if requires_induction != -1 and int(moto.induction) != requires_induction:
		return false
	return compatible.is_empty() or compatible.has(String(moto.category))


## Descripción generada a partir de los modificadores reales (no hay texto inventado).
func effects() -> PackedStringArray:
	var out: PackedStringArray = []
	if not is_equal_approx(displacement_mult, 1.0):
		out.append("Cilindrada %+d%%" % roundi((displacement_mult - 1.0) * 100.0))
	if rpm_curve_shift != 0.0:
		out.append("Pico de par %s" % ("más arriba" if rpm_curve_shift > 0.0 else "más abajo"))
	_pct(out, "FX_TORQUE", torque_mult)
	_pct(out, "FX_GRIP", grip_mult)
	_pct(out, "FX_DRAG", drag_mult)
	_pct(out, "FX_SHIFT", shift_time_mult)
	_pct(out, "FX_FINAL", final_drive_mult)
	_pct(out, "FX_FRICTION", friction_mult)
	_pct(out, "FX_THROTTLE", throttle_response_mult)
	_pct(out, "FX_CLUTCH", clutch_capacity_mult)
	_pct(out, "FX_BRAKE", brake_mult)
	if rev_limit_add_rpm != 0.0:
		out.append("%s %+d rpm" % [TranslationServer.translate("FX_REV"), roundi(rev_limit_add_rpm)])
	if mass_add_kg != 0.0:
		out.append("%s %+.1f kg" % [TranslationServer.translate("FX_MASS"), mass_add_kg])
	if tire_temp_add_c != 0.0:
		out.append("%s %+d °C" % [TranslationServer.translate("FX_TIRE_TEMP"), roundi(tire_temp_add_c)])
	return out


func _pct(out: PackedStringArray, key: String, mult: float) -> void:
	if not is_equal_approx(mult, 1.0):
		out.append("%s %+d%%" % [TranslationServer.translate(key), roundi((mult - 1.0) * 100.0)])
