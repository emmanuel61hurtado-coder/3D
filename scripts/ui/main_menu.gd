extends Node3D
## Menú principal (diseño del pack «DRAG RACING 3D Menu»): fondo cinematográfico, marca, datos reales
## del jugador arriba, menú a la izquierda, portada del escenario y ajustes de carrera a la derecha.
## Solo hay botones que llevan a pantallas existentes; ningún dato es inventado.

const GARAGE_SCENE: String = "res://scenes/garage/garage.tscn"
const WORKSHOP_SCENE: String = "res://scenes/workshop/workshop.tscn"
const RACE_SCENE: String = "res://scenes/races/race.tscn"
const BACKGROUND: String = "res://assets/ui/menu_background.png"
const RED: Color = Color("f32635")
const RED_DARK: Color = Color("8f101b")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.82)

var _cover: TextureRect
var _cover_name: Label
var _start_hint: Label


func _ready() -> void:
	get_tree().paused = false
	_build_ui(GameSettings.selected_moto())
	var pre: Node = get_node_or_null(^"/root/Preloader")
	if pre and not pre.warmed:
		_loading_overlay(pre)


## Pantalla de carga solo en el primer arranque: tapa la precarga y la compilación de shaders para que
## después garaje, taller y carrera entren sin tirones.
func _loading_overlay(pre: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := TextureRect.new()
	bg.texture = load(BACKGROUND)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -70
	box.add_theme_constant_override("separation", 10)
	bg.add_child(box)
	var title := UITheme.label("CALENTANDO MOTORES…", 26, UITheme.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.15)
	track.custom_minimum_size = Vector2(520, 6)
	box.add_child(track)
	var bar := ColorRect.new()
	bar.color = RED
	bar.size = Vector2(0, 6)
	track.add_child(bar)
	var tw := create_tween().set_loops()
	tw.tween_property(bar, "size:x", 520.0, 1.2).from(0.0).set_trans(Tween.TRANS_SINE)
	await pre.warm_finished
	tw.kill()
	var fade := create_tween()
	fade.tween_property(bg, "modulate:a", 0.0, 0.35)
	fade.tween_callback(layer.queue_free)


func _build_ui(moto: MotoData) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UITheme.build()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var bg := TextureRect.new()
	bg.texture = load(BACKGROUND)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.008, 0.016, 0.3)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	root.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	margin.add_child(page)
	# Cabecera: marca + datos reales del jugador.
	var header := HBoxContainer.new()
	page.add_child(header)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	var title := HBoxContainer.new()
	title.add_child(UITheme.label("DRAG RACING", 46, UITheme.WHITE))
	title.add_child(UITheme.label("3D", 54, RED))
	brand.add_child(title)
	brand.add_child(UITheme.label(tr("MENU_TITLE"), 16, MUTED))
	var best: float = SaveManager.get_best(moto.category)
	header.add_child(_stat(tr("RECORD"), "%.3f s" % best if best > 0.0 else tr("NO_RECORD")))
	header.add_child(_stat(tr("MONEY"), "$%d" % SaveManager.money))
	header.add_child(_stat("MOTO", moto.display_name))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	# Menú principal (izquierda).
	var menu := _panel(Color(0.8, 0.05, 0.1, 0.35))
	menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(menu)
	var items := VBoxContainer.new()
	items.add_theme_constant_override("separation", 14)
	menu.add_child(items)
	items.add_child(UITheme.label("MENÚ PRINCIPAL", 15, MUTED))
	var track: TrackConditions = GameSettings.track()
	var start := _menu_button(1, tr("MENU_QUICK"), track.display_name, true,
		func() -> void: get_tree().change_scene_to_file(RACE_SCENE))
	items.add_child(start)
	items.add_child(_menu_button(2, tr("GARAGE"), moto.display_name, false,
		func() -> void: get_tree().change_scene_to_file(GARAGE_SCENE)))
	items.add_child(_menu_button(3, tr("WORKSHOP"), "Piezas y mejoras", false,
		func() -> void: get_tree().change_scene_to_file(WORKSHOP_SCENE)))
	items.add_child(_menu_button(4, "CONCESIONARIO", "Compra motos nuevas", false,
		func() -> void: get_tree().change_scene_to_file("res://scenes/shop/dealership.tscn")))
	items.add_child(_menu_button(5, "TIENDA DE PIEZAS", "Piezas, usados y cajas", false,
		func() -> void: get_tree().change_scene_to_file("res://scenes/shop/parts_store.tscn")))
	items.add_child(_menu_button(6, "OPCIONES", "Pantalla, sonido y controles", false,
		func() -> void: get_tree().change_scene_to_file("res://scenes/menus/settings.tscn")))
	var quit := _menu_button(7, tr("MENU_QUIT"), "Cerrar el juego", false, Callable())
	quit.pressed.connect(_confirm_quit.bind(quit))
	items.add_child(quit)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(gap)
	# Columna derecha: portada del escenario + ajustes de carrera.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	body.add_child(right)
	var card := _panel(RED)
	right.add_child(card)
	var col := VBoxContainer.new()
	card.add_child(col)
	_cover = TextureRect.new()
	_cover.custom_minimum_size = Vector2(440, 220)
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	col.add_child(_cover)
	_cover_name = UITheme.label("", 18, UITheme.WHITE)
	col.add_child(_cover_name)
	_show_cover()
	var setup := _panel(Color(1, 1, 1, 0.22))
	right.add_child(setup)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	setup.add_child(box)
	var modes: Array = []
	for id in GameSettings.DRIVING_MODES:
		modes.append((load(GameSettings.DRIVING_MODE_PATH % id) as AssistSettings).display_name)
	var on_off: Array = [tr("ON"), tr("OFF")]
	var tc_row := _option(box, tr("OPT_TC"), on_off, 0 if GameSettings.traction_control else 1,
		func(i: int) -> void: GameSettings.traction_control = i == 0)
	var aw_row := _option(box, tr("OPT_AW"), on_off, 0 if GameSettings.anti_wheelie else 1,
		func(i: int) -> void: GameSettings.anti_wheelie = i == 0)
	var mode_row := _option(box, tr("OPT_MODE"), modes, GameSettings.driving_mode, func(i: int) -> void:
		GameSettings.driving_mode = i
		var configurable: bool = GameSettings.assists().configurable
		tc_row.visible = configurable
		aw_row.visible = configurable)
	box.move_child(mode_row, tc_row.get_index())
	tc_row.visible = GameSettings.assists().configurable
	aw_row.visible = tc_row.visible
	var distances: Array = []
	for path in GameSettings.RACE_PATHS:
		distances.append("%d m" % roundi((load(path) as RaceConfig).distance_m))
	distances.append(tr("OPT_CUSTOM"))
	var spin := SpinBox.new()
	spin.min_value = GameSettings.CUSTOM_DISTANCE_MIN
	spin.max_value = GameSettings.CUSTOM_DISTANCE_MAX
	spin.step = 10.0
	spin.suffix = "m"
	spin.value = GameSettings.custom_distance_m
	spin.value_changed.connect(func(v: float) -> void: GameSettings.custom_distance_m = v)
	var distance_row := _option(box, tr("OPT_DISTANCE"), distances, GameSettings.race_index, func(i: int) -> void:
		GameSettings.race_index = i
		spin.visible = i == GameSettings.RACE_PATHS.size())
	spin.visible = GameSettings.race_index == GameSettings.RACE_PATHS.size()
	distance_row.add_child(spin)
	var tracks: Array = []
	for id in GameSettings.TRACKS:
		tracks.append((load(GameSettings.TRACK_PATH % id) as TrackConditions).display_name)
	_option(box, tr("OPT_TRACK"), tracks, GameSettings.track_index, func(i: int) -> void:
		GameSettings.track_index = i
		_show_cover())
	var rivals: Array = []
	for id in GameSettings.OPPONENTS:
		rivals.append((load(GameSettings.OPPONENT_PATH % id) as AIProfile).display_name)
	_option(box, tr("OPT_RIVAL"), rivals, GameSettings.opponent_index,
		func(i: int) -> void: GameSettings.opponent_index = i)
	start.grab_focus.call_deferred()


func _panel(border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UITheme.box(PANEL, border)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", st)
	return p


func _stat(title: String, value: String) -> PanelContainer:
	var p := _panel(Color(1, 1, 1, 0.28))
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 170
	v.add_child(UITheme.label(title.to_upper(), 12, MUTED))
	v.add_child(UITheme.label(value, 22, UITheme.WHITE))
	p.add_child(v)
	return p


## Botón de carreras: placa inclinada (skew) con franja roja, número de posición, subtítulo
## y una barra de «velocidad» que se llena al pasar el ratón o al enfocarlo con teclado/mando.
func _menu_button(index: int, text: String, hint: String, highlighted: bool, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(380, 66)
	if action.is_valid():
		b.pressed.connect(action)
	var fill: Color = Color(0.45, 0.03, 0.06, 0.92) if highlighted else Color(0.07, 0.08, 0.1, 0.9)
	var normal := _plate(fill, RED if highlighted else Color(0.5, 0.52, 0.58, 0.6))
	var hover := _plate(Color(0.62, 0.04, 0.08, 0.96), RED.lightened(0.3))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", _plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 26
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var num := UITheme.label("%02d" % index, 26, RED if not highlighted else UITheme.WHITE)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(UITheme.label(text, 24, UITheme.WHITE))
	var hint_label := UITheme.label(hint, 13, MUTED)
	words.add_child(hint_label)
	if index == 1:
		_start_hint = hint_label
	var arrow := UITheme.label("»", 30, UITheme.WHITE)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.custom_minimum_size.x = 40
	row.add_child(arrow)
	for c in [num, words, arrow]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in words.get_children():
		(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Barra de velocidad inferior.
	var bar := ColorRect.new()
	bar.color = UITheme.ORANGE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_top = -4
	bar.offset_left = 18
	bar.offset_right = -18
	bar.scale.x = 0.0
	b.add_child(bar)
	var on := func() -> void:
		create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).tween_property(bar, "scale:x", 1.0, 0.25)
		create_tween().tween_property(arrow, "position:x", arrow.position.x + 8.0, 0.15)
	var off := func() -> void:
		if b.has_focus() or b.is_hovered():
			return
		create_tween().tween_property(bar, "scale:x", 0.0, 0.2)
	b.mouse_entered.connect(on)
	b.focus_entered.connect(on)
	b.mouse_exited.connect(off)
	b.focus_exited.connect(off)
	return b


func _plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(1)
	st.border_width_left = 6
	st.skew = Vector2(0.28, 0.0)
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_left = 4
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 6
	st.shadow_offset = Vector2(4, 4)
	return st


## Fila de ajuste estilo carreras: etiqueta en mayúsculas con marca roja y selector en placa inclinada.
func _option(parent: Control, title: String, items: Array, selected: int, on_select: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var tick := ColorRect.new()
	tick.color = RED
	tick.custom_minimum_size = Vector2(4, 22)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var l := UITheme.label(title.to_upper(), 14, MUTED)
	l.custom_minimum_size.x = 130
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(290, 48)
	opt.add_theme_font_size_override("font_size", 18)
	opt.add_theme_color_override("font_color", UITheme.WHITE)
	opt.add_theme_color_override("font_hover_color", Color.WHITE)
	opt.add_theme_color_override("font_focus_color", Color.WHITE)
	opt.clip_text = true
	var normal := _plate(Color(0.07, 0.08, 0.1, 0.92), Color(0.5, 0.52, 0.58, 0.6))
	var hover := _plate(Color(0.45, 0.03, 0.06, 0.95), RED)
	for st in [normal, hover]:
		st.content_margin_left = 22
		st.content_margin_right = 22
		st.border_width_left = 4
	opt.add_theme_stylebox_override("normal", normal)
	opt.add_theme_stylebox_override("hover", hover)
	opt.add_theme_stylebox_override("focus", hover)
	opt.add_theme_stylebox_override("pressed", hover)
	for item in items:
		opt.add_item(item)
	opt.select(selected)
	opt.item_selected.connect(on_select)
	var popup := opt.get_popup()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.04, 0.045, 0.06, 0.97)
	panel.border_color = RED
	panel.set_border_width_all(1)
	panel.border_width_left = 4
	panel.set_content_margin_all(6)
	popup.add_theme_stylebox_override("panel", panel)
	var sel := StyleBoxFlat.new()
	sel.bg_color = RED_DARK
	popup.add_theme_stylebox_override("hover", sel)
	popup.add_theme_font_size_override("font_size", 18)
	row.add_child(opt)
	parent.add_child(row)
	return row


func _show_cover() -> void:
	var track: TrackConditions = GameSettings.track()
	_cover.texture = load(track.cover_path) if track.cover_path != "" else null
	_cover_name.text = "%s · %s" % [track.display_name, track.surface_name]
	if _start_hint != null:
		_start_hint.text = track.display_name


## Salir pide una segunda pulsación en 3 s: un clic accidental ya no cierra el juego.
var _quit_armed: bool = false

func _confirm_quit(button: Button) -> void:
	var hint: Label = button.find_children("*", "Label", true, false)[2]
	if _quit_armed:
		get_tree().quit()
		return
	_quit_armed = true
	hint.text = "¿Seguro? Pulsa otra vez para salir"
	hint.add_theme_color_override("font_color", UITheme.ORANGE)
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(hint):
		_quit_armed = false
		hint.text = "Cerrar el juego"
		hint.add_theme_color_override("font_color", MUTED)
