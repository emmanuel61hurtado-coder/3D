extends Control
## Opciones: pantalla (calidad, modo de ventana, VSync, límite de FPS, escala de render), sonido
## (general y motor) y controles (reasignación de teclas con captura, mando fijo mostrado).
## Mismo lenguaje visual que el menú: fondo cinematográfico, placas inclinadas y acentos rojos.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const BACKGROUND: String = "res://assets/ui/menu_background.png"
const RED: Color = Color("f32635")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.86)
const PAGES: PackedStringArray = ["PANTALLA", "SONIDO", "CONTROLES"]
const GAMEPAD_NAMES: Dictionary = {
	&"throttle": "Gatillo derecho", &"brake": "B / Círculo", &"clutch": "Gatillo izquierdo", &"shift_up": "Botón superior derecho",
	&"shift_down": "Botón superior izquierdo", &"toggle_camera": "Y / Triángulo", &"pause": "Start / Options",
}

var _page: int = 0
var _tabs: Array[Button] = []
var _content: VBoxContainer
var _waiting: StringName = &""
var _waiting_button: Button


func _ready() -> void:
	theme = UITheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load(BACKGROUND)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.008, 0.016, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	margin.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	page.add_child(top)
	top.add_child(_plate_button("‹  MENÚ", Vector2(150, 54), 18, func() -> void: get_tree().change_scene_to_file(MENU_SCENE)))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -6)
	title.add_child(UITheme.label("OPCIONES", 38, UITheme.WHITE))
	title.add_child(UITheme.label("Los cambios se guardan y aplican al instante", 13, MUTED))
	top.add_child(title)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 10)
	body.add_child(rail)
	for i in PAGES.size():
		var b := _plate_button(PAGES[i], Vector2(230, 62), 20, func() -> void: _show(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rail.add_child(b)
		_tabs.append(b)
	var panel := PanelContainer.new()
	var st := UITheme.box(PANEL, Color(1, 1, 1, 0.2))
	st.set_corner_radius_all(12)
	st.set_content_margin_all(24)
	st.border_width_left = 4
	st.border_color = RED
	panel.add_theme_stylebox_override("panel", st)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 14)
	panel.add_child(_content)
	_show(0)



func _show(i: int) -> void:
	_page = i
	_waiting = &""
	for t in _tabs.size():
		var on: bool = t == i
		_tabs[t].add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95) if on else PANEL,
			RED if on else Color(0.5, 0.52, 0.58, 0.5)))
	_tabs[i].grab_focus.call_deferred()
	for c in _content.get_children():
		c.queue_free()
	_content.add_child(UITheme.label(PAGES[i], 26, UITheme.WHITE))
	match i:
		0:
			_display_page()
		1:
			_audio_page()
		2:
			_controls_page()


# ───────────── Pantalla ─────────────
func _display_page() -> void:
	var names: Array = []
	var ids: PackedInt32Array = Graphics.available()
	for idx in ids:
		names.append((load(Graphics.PROFILE_PATH % Graphics.PROFILES[idx]) as QualityProfile).display_name)
	_choice("Calidad gráfica", names, maxi(ids.find(Graphics.profile_index), 0), func(k: int) -> void:
		Graphics.set_profile(ids[k])
		UserSettings.apply_all())
	_hint("Baja y Media priorizan 60 FPS estables; Alta y Ultra añaden reflejos, niebla volumétrica y desenfoque.")
	_choice("Modo de pantalla", Array(UserSettings.WINDOW_MODES), int(UserSettings.get_value("window_mode", 0)),
		func(k: int) -> void: UserSettings.set_value("window_mode", k))
	_choice("Sincronización vertical (VSync)", ["Activada", "Desactivada"], 0 if bool(UserSettings.get_value("vsync", true)) else 1,
		func(k: int) -> void: UserSettings.set_value("vsync", k == 0))
	var fps_names: Array = []
	for f in UserSettings.FPS_LIMITS:
		fps_names.append("Sin límite" if f == 0 else "%d FPS" % f)
	_choice("Límite de FPS", fps_names, maxi(UserSettings.FPS_LIMITS.find(int(UserSettings.get_value("max_fps", 0))), 0),
		func(k: int) -> void: UserSettings.set_value("max_fps", UserSettings.FPS_LIMITS[k]))
	var scales: Array = [0.0, 0.5, 0.67, 0.77, 0.85, 1.0]
	var scale_names: Array = ["Automática (dinámica)", "50 %", "67 %", "77 %", "85 %", "100 %"]
	_choice("Resolución 3D", scale_names, maxi(scales.find(float(UserSettings.get_value("render_scale", 0.0))), 0),
		func(k: int) -> void:
			UserSettings.set_value("render_scale", scales[k])
			if scales[k] == 0.0:
				Graphics.set_profile(Graphics.profile_index))
	_hint("Automática: baja la resolución del 3D solo cuando hace falta para mantener 60 FPS. Un valor fijo bajo da más FPS a costa de nitidez.")


# ───────────── Sonido ─────────────
func _audio_page() -> void:
	_slider("Volumen general", float(UserSettings.get_value("vol_master", 0.9)), func(v: float) -> void: UserSettings.set_value("vol_master", v))
	_slider("Motor", float(UserSettings.get_value("vol_engine", 0.9)), func(v: float) -> void: UserSettings.set_value("vol_engine", v))
	_hint("El juego tiene un único sonido, el motor de cada moto, generado según rpm y número de cilindros.")


# ───────────── Controles ─────────────
func _controls_page() -> void:
	var head := HBoxContainer.new()
	for t in [["ACCIÓN", 220], ["TECLADO", 230], ["TECLA ALTERNATIVA", 170], ["MANDO", 220]]:
		var l := UITheme.label(t[0], 12, MUTED)
		l.custom_minimum_size.x = t[1]
		head.add_child(l)
	_content.add_child(head)
	for action in UserSettings.ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		var name_label := UITheme.label(UserSettings.ACTION_NAMES[action], 18, UITheme.WHITE)
		name_label.custom_minimum_size.x = 220
		row.add_child(name_label)
		var key_button := _plate_button(UserSettings.key_name(UserSettings.key_for(action)), Vector2(200, 44), 17, Callable())
		key_button.pressed.connect(func() -> void: _capture(action, key_button))
		row.add_child(key_button)
		var spacer := Control.new()
		spacer.custom_minimum_size.x = 30
		row.add_child(spacer)
		var alt: String = UserSettings.key_name(UserSettings.ALT_KEYS[action]) if UserSettings.ALT_KEYS.has(action) else "—"
		var alt_label := UITheme.label(alt, 16, MUTED)
		alt_label.custom_minimum_size.x = 170
		row.add_child(alt_label)
		row.add_child(UITheme.label(GAMEPAD_NAMES[action], 16, MUTED))
		_content.add_child(row)
	_hint("Pulsa una tecla para reasignarla y luego la tecla nueva (Esc cancela). Si ya estaba en uso, se intercambian.")
	var reset := _plate_button("Restaurar teclas de serie", Vector2(300, 46), 16, func() -> void:
		UserSettings.reset_controls()
		_show(2))
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(reset)


func _capture(action: StringName, button: Button) -> void:
	_waiting = action
	_waiting_button = button
	button.text = "Pulsa una tecla…"


func _input(event: InputEvent) -> void:
	if _waiting == &"" or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	var action: StringName = _waiting
	_waiting = &""
	if key.physical_keycode == KEY_ESCAPE and action != &"pause":
		_waiting_button.text = UserSettings.key_name(UserSettings.key_for(action))
		return
	UserSettings.rebind(action, key.physical_keycode)
	_show.call_deferred(2)


# ───────────── componentes ─────────────
func _choice(title: String, items: Array, selected: int, on_select: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var tick := ColorRect.new()
	tick.color = RED
	tick.custom_minimum_size = Vector2(4, 22)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var l := UITheme.label(title.to_upper(), 14, MUTED)
	l.custom_minimum_size.x = 300
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(330, 46)
	opt.add_theme_font_size_override("font_size", 18)
	var normal := UITheme.plate(Color(0.07, 0.08, 0.1, 0.92), Color(0.5, 0.52, 0.58, 0.6))
	var hover := UITheme.plate(Color(0.45, 0.03, 0.06, 0.95), RED)
	opt.add_theme_stylebox_override("normal", normal)
	opt.add_theme_stylebox_override("hover", hover)
	opt.add_theme_stylebox_override("focus", hover)
	opt.add_theme_stylebox_override("pressed", hover)
	for item in items:
		opt.add_item(item)
	opt.select(selected)
	opt.item_selected.connect(on_select)
	row.add_child(opt)
	_content.add_child(row)


func _slider(title: String, value: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var tick := ColorRect.new()
	tick.color = RED
	tick.custom_minimum_size = Vector2(4, 22)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var l := UITheme.label(title.to_upper(), 14, MUTED)
	l.custom_minimum_size.x = 300
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(330, 30)
	var pct := UITheme.label("%d %%" % roundi(value * 100.0), 18, UITheme.WHITE)
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d %%" % roundi(v * 100.0)
		on_change.call(v))
	row.add_child(s)
	row.add_child(pct)
	_content.add_child(row)


func _hint(text: String) -> void:
	var l := UITheme.label(text, 13, MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	_content.add_child(l)


func _plate_button(text: String, size: Vector2, font: int, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	if action.is_valid():
		b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_stylebox_override("normal", UITheme.plate(PANEL, Color(0.5, 0.52, 0.58, 0.5)))
	var hover := UITheme.plate(Color(0.62, 0.04, 0.08, 0.96), RED)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", UITheme.plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	return b
