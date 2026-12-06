class_name MotoLook
extends Resource
## Estética elegida para una moto. Índices sobre CustomizationCatalog.

@export var paint_index: int = 0
@export var rim_index: int = 0
@export var fairing_index: int = 0
@export var exhaust_index: int = 0


func to_dict() -> Dictionary:
	return {"paint": paint_index, "rim": rim_index, "fairing": fairing_index, "exhaust": exhaust_index}


static func from_dict(data: Dictionary) -> MotoLook:
	var look := MotoLook.new()
	look.paint_index = int(data.get("paint", 0))
	look.rim_index = int(data.get("rim", 0))
	look.fairing_index = int(data.get("fairing", 0))
	look.exhaust_index = int(data.get("exhaust", 0))
	return look
