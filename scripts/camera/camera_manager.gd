class_name CameraManager
extends Camera3D
## Mezcla suave entre primera y tercera persona sin cortar la carrera.

signal mode_changed(first_person: bool)

const BLEND_SPEED: float = 6.0
const FOV_FIRST: float = 70.0       ## vertical; ≈ 102° horizontal en 16:9 (campo visual real desde el casco)
const FOV_THIRD: float = 52.0

var first_person: bool = true
var _view: MotorcycleView
var _blend: float = 0.0


func follow(view: MotorcycleView) -> void:
	_view = view
	current = true
	_apply()


func toggle() -> void:
	first_person = not first_person
	mode_changed.emit(first_person)


func _process(delta: float) -> void:
	var target: float = 0.0 if first_person else 1.0
	_blend = move_toward(_blend, target, BLEND_SPEED * delta)
	_apply()


func _apply() -> void:
	if _view == null:
		return
	var t: float = smoothstep(0.0, 1.0, _blend)
	global_transform = _view.first_person_anchor.global_transform.interpolate_with(_view.third_person_anchor.global_transform, t)
	fov = lerpf(FOV_FIRST, FOV_THIRD, t)
	_view.set_first_person(_blend < 0.5)
