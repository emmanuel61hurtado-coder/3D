class_name CustomizationCatalog
extends Resource
## Opciones estéticas disponibles en el garaje.

enum Fairing { NAKED, SPORT }

@export var paint_names: PackedStringArray = PackedStringArray()
@export var paints: PackedColorArray = PackedColorArray()
@export var rim_names: PackedStringArray = PackedStringArray()
@export var rims: PackedColorArray = PackedColorArray()
@export var fairing_names: PackedStringArray = PackedStringArray()
@export var exhaust_names: PackedStringArray = PackedStringArray()
@export var exhausts: PackedColorArray = PackedColorArray()


func paint(look: MotoLook) -> Color:
	return paints[clampi(look.paint_index, 0, paints.size() - 1)]


func rim(look: MotoLook) -> Color:
	return rims[clampi(look.rim_index, 0, rims.size() - 1)]


func exhaust(look: MotoLook) -> Color:
	return exhausts[clampi(look.exhaust_index, 0, exhausts.size() - 1)]
