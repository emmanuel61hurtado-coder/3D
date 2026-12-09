class_name UserSettings
extends RefCounted
## Opciones del jugador (pantalla, sonido y controles). Se guardan en SaveManager.settings y se aplican
## al arrancar y cada vez que cambian. La calidad gráfica la sigue gestionando el autoload Graphics.

const ACTIONS: Array[StringName] = [&"throttle", &"brake", &"clutch", &"shift_up", &"shift_down", &"toggle_camera", &"pause"]
const ACTION_NAMES: Dictionary = {
	&"throttle": "Acelerar", &"brake": "Frenar", &"clutch": "Embrague", &"shift_up": "Subir marcha",
	&"shift_down": "Bajar marcha", &"toggle_camera": "Cambiar cámara", &"pause": "Pausa",
}
## Tecla secundaria por defecto (flechas y Q/E), para quien no use W/S/Shift/Ctrl.
const ALT_KEYS: Dictionary = {
	&"throttle": KEY_UP, &"brake": KEY_DOWN, &"shift_up": KEY_E, &"shift_down": KEY_Q,
}
const WINDOW_MODES: PackedStringArray = ["Ventana", "Pantalla completa", "Pantalla completa sin bordes"]
const FPS_LIMITS: PackedInt32Array = [0, 30, 60, 120, 144]
const ENGINE_BUS: StringName = &"Motor"

static var _defaults: Dictionary = {}   ## acción -> tecla física de serie (del project.godot)


static func _save() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"SaveManager")


static func get_value(key: String, default: Variant) -> Variant:
	var save: Node = _save()
	return save.settings.get(key, default) if save else default


static func set_value(key: String, value: Variant) -> void:
	var save: Node = _save()
	if save == null:
		return
	save.settings[key] = value
	save.save()
	apply_all()


static func apply_all() -> void:
	_ensure_buses()
	_capture_defaults()
	# Pantalla
	var mode: int = int(get_value("window_mode", 0))
	if not OS.has_feature("editor_hint") and DisplayServer.get_name() != "headless":
		var target: DisplayServer.WindowMode = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
			DisplayServer.WINDOW_MODE_FULLSCREEN][clampi(mode, 0, 2)]
		if DisplayServer.window_get_mode() != target:
			DisplayServer.window_set_mode(target)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(get_value("vsync", true)) else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("max_fps", 0))
	var scale: float = float(get_value("render_scale", 0.0))
	if scale > 0.0:
		(Engine.get_main_loop() as SceneTree).root.scaling_3d_scale = scale
	# Sonido (lineal 0..1 → dB)
	_bus_volume(&"Master", float(get_value("vol_master", 0.9)))
	_bus_volume(ENGINE_BUS, float(get_value("vol_engine", 0.9)))
	# Controles
	_apply_controls()


static func _bus_volume(bus: StringName, linear: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(i, linear <= 0.001)


static func _ensure_buses() -> void:
	if AudioServer.get_bus_index(ENGINE_BUS) < 0:
		AudioServer.add_bus()
		var i: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, ENGINE_BUS)
		AudioServer.set_bus_send(i, &"Master")


static func _capture_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action in ACTIONS:
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				_defaults[action] = (e as InputEventKey).physical_keycode
				break


## Tecla principal de cada acción: la reasignada por el jugador o la de serie; más la tecla alternativa.
static func key_for(action: StringName) -> int:
	var remaps: Dictionary = get_value("keys", {})
	return int(remaps.get(String(action), _defaults.get(action, KEY_NONE)))


static func rebind(action: StringName, physical: int) -> void:
	var remaps: Dictionary = get_value("keys", {})
	# Una tecla solo puede tener una acción: se intercambia con la que la tuviera.
	for other in ACTIONS:
		if other != action and key_for(other) == physical:
			remaps[String(other)] = key_for(action)
	remaps[String(action)] = physical
	set_value("keys", remaps)


static func reset_controls() -> void:
	set_value("keys", {})


static func _apply_controls() -> void:
	for action in ACTIONS:
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				InputMap.action_erase_event(action, e)
		var main := InputEventKey.new()
		main.physical_keycode = key_for(action) as Key
		InputMap.action_add_event(action, main)
		if ALT_KEYS.has(action) and ALT_KEYS[action] != key_for(action):
			var used: bool = false
			for other in ACTIONS:
				used = used or key_for(other) == ALT_KEYS[action]
			if not used:
				var alt := InputEventKey.new()
				alt.physical_keycode = ALT_KEYS[action]
				InputMap.action_add_event(action, alt)


static func key_name(physical: int) -> String:
	if physical == KEY_NONE:
		return "—"
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(physical as Key))


## Texto de ayuda del HUD con las teclas reales asignadas.
static func controls_hint() -> String:
	var parts: PackedStringArray = []
	for action in ACTIONS:
		parts.append("%s %s" % [key_name(key_for(action)), String(ACTION_NAMES[action]).to_lower()])
	return " · ".join(parts)
