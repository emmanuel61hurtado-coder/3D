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


func _ready() -> void:
	get_tree().paused = false
	_build_ui(GameSettings.selected_moto())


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
	items.add_theme_constant_override("separation", 10)
	menu.add_child(items)
	items.add_child(UITheme.label("MENÚ PRINCIPAL", 15, MUTED))
	var start := _menu_button(tr("MENU_QUICK"), true, func() -> void: get_tree().change_scene_to_file(RACE_SCENE))
	items.add_child(start)
	items.add_child(_menu_button(tr("GARAGE"), false, func() -> void: get_tree().change_scene_to_file(GARAGE_SCENE)))
	items.add_child(_menu_button(tr("WORKSHOP"), false, func() -> void: get_tree().change_scene_to_file(WORKSHOP_SCENE)))
	items.add_child(_menu_button(tr("MENU_QUIT"), false, func() -> void: get_tree().quit()))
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
	box.add_theme_constant_override("separation", 8)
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


func _menu_button(text: String, highlighted: bool, action: Callable) -> Button:
	var b := UITheme.button("%s   ›" % text, action)
	b.custom_minimum_size = Vector2(350, 56)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var normal := UITheme.box(RED_DARK if highlighted else Color(0.12, 0.13, 0.16, 0.94),
		RED if highlighted else Color(0.42, 0.45, 0.51, 0.8))
	var hover := UITheme.box(Color(0.28, 0.035, 0.055, 0.98), RED)
	for st in [normal, hover]:
		st.set_corner_radius_all(8)
		st.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	return b


func _option(parent: Control, title: String, items: Array, selected: int, on_select: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := UITheme.label(title, 18)
	l.custom_minimum_size.x = 150
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size.x = 260
	for item in items:
		opt.add_item(item)
	opt.select(selected)
	opt.item_selected.connect(on_select)
	row.add_child(opt)
	parent.add_child(row)
	return row


func _show_cover() -> void:
	var track: TrackConditions = GameSettings.track()
	_cover.texture = load(track.cover_path) if track.cover_path != "" else null
	_cover_name.text = "%s · %s" % [track.display_name, track.surface_name]
