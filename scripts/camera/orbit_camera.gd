class_name OrbitCamera
extends Camera3D
## Cámara orbital del garaje: arrastrar para rotar, rueda o pellizco para acercar.

const ROTATE_SPEED: float = 0.008
const ZOOM_STEP: float = 0.3
const MIN_DISTANCE: float = 1.8
const MAX_DISTANCE: float = 6.0
const MIN_PITCH: float = -0.1
const MAX_PITCH: float = 1.2
const SMOOTH: float = 10.0

var target: Vector3 = Vector3(0, 0.6, 0)
var yaw: float = 0.8
var pitch: float = 0.25
var distance: float = 3.6
var _current := Vector3(yaw, pitch, distance)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_rotate((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenDrag:
		_rotate((event as InputEventScreenDrag).relative)
	elif event is InputEventMouseButton and event.pressed:
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			zoom(-ZOOM_STEP)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(ZOOM_STEP)
	elif event is InputEventMagnifyGesture:
		zoom((1.0 - (event as InputEventMagnifyGesture).factor) * MAX_DISTANCE)


func zoom(amount: float) -> void:
	distance = clampf(distance + amount, MIN_DISTANCE, MAX_DISTANCE)


func _rotate(relative: Vector2) -> void:
	yaw -= relative.x * ROTATE_SPEED
	pitch = clampf(pitch + relative.y * ROTATE_SPEED, MIN_PITCH, MAX_PITCH)


func _process(delta: float) -> void:
	_current = _current.lerp(Vector3(yaw, pitch, distance), 1.0 - exp(-SMOOTH * delta))
	var offset := Vector3(sin(_current.x) * cos(_current.y), sin(_current.y), cos(_current.x) * cos(_current.y)) * _current.z
	look_at_from_position(target + offset, target)
