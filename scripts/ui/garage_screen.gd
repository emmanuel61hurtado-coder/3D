extends Node3D
## Garaje 3D estilo «sala de exhibición»: taller fotorrealista con la moto en plataforma giratoria,
## barra superior con datos del jugador, raíl de pestañas a la izquierda, ficha técnica / estética a la
## derecha y carrusel de motos con miniaturas renderizadas abajo. Todos los datos salen de la simulación.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const WORKSHOP_SCENE: String = "res://scenes/workshop/workshop.tscn"
const RACE_SCENE: String = "res://scenes/races/race.tscn"
const RIDER_SUIT: Color = Color("1a1a1a")
const SWATCH_SIZE: Vector2 = Vector2(44, 44)
const KMH: float = 3.6
const RED: Color = Color("f32635")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.84)
const THUMB: Vector2i = Vector2i(320, 170)

var _garage := GarageManager.new()
var _thumbs: Array[TextureRect] = []
const THUMB_DIR: String = "user://thumbs"
var _view: MotorcycleView
var _name_label: Label
var _sub_label: Label
var _bars: VBoxContainer
var _record_label: Label
var _option_rows: VBoxContainer
var _spec_page: Control
var _style_page: Control
var _cards: Array[Button] = []
var _tabs: Array[Button] = []
var _maxima: Dictionary = {}
var _carousel: ScrollContainer


func _ready() -> void:
	GarageRoom.build(self)
	var cam := OrbitCamera.new()
	cam.yaw = 1.85
	cam.pitch = 0.12
	cam.distance = 3.4
	cam.target = Vector3(0, 0.75, 0)
	cam.attributes = Graphics.camera_attributes()
	add_child(cam)
	_compute_maxima()
	_build_ui()
	_garage.changed.connect(_refresh)
	_refresh()


func _compute_maxima() -> void:
	for key in ["torque", "trap", "inv_et", "inv_mass"]:
		_maxima[key] = 0.001
	for m in _garage.motos:
		var s: Dictionary = _stats(m)
		for key in _maxima:
			_maxima[key] = maxf(_maxima[key], s[key])


## Las estimaciones simulan el cuarto de milla completo: se guardan por moto + piezas + reglaje + pista
## y solo se recalculan si algo de eso cambia.
static var _stats_cache: Dictionary = {}

func _stats(moto: MotoData) -> Dictionary:
	var key: int = hash([moto.resource_path, SaveManager.installed.get(moto.category, {}),
		SaveManager.tunes.get(moto.category, {}), GameSettings.track().resource_path, GameSettings.track_index])
	if _stats_cache.has(key):
		return _stats_cache[key]
	var tuned: MotoData = Workshop.new(SaveManager).effective(moto)
	var est: Dictionary = QuarterMileEstimator.estimate(tuned, GameSettings.track())
	_stats_cache[key] = {"tuned": tuned, "et": est["et"], "trap": est["trap"] * KMH, "torque": tuned.peak_torque_nm,
		"mass": tuned.mass_kg, "inv_et": 1.0 / maxf(est["et"], 0.1), "inv_mass": 1.0 / maxf(tuned.mass_kg, 1.0)}
	return _stats_cache[key]


func _refresh() -> void:
	var moto: MotoData = _garage.current()
	if _view == null or _view.get_meta(&"category", &"") != moto.category:
		if _view:
			_view.queue_free()
		_view = MotorcycleView.new()
		_view.set_meta(&"category", moto.category)
		add_child(_view)
		_view.build(moto, _garage.look, _garage.catalog, RIDER_SUIT)
		_view.position = Vector3(0, 0.08, -moto.wheelbase_m * 0.5)
		_view.set_rider_visible(false)
		_fill_specs(moto)
		_rebuild_options()
	_view.apply_look(_garage.look, _garage.catalog)
	for i in _cards.size():
		_style_card(_cards[i], i == _garage.index)
	if _carousel:
		_carousel.ensure_control_visible.call_deferred(_cards[_garage.index])


func _fill_specs(moto: MotoData) -> void:
	var s: Dictionary = _stats(moto)
	_name_label.text = moto.display_name.to_upper()
	_sub_label.text = "%d cc · %s · %s · %d %s" % [moto.displacement_cc, moto.engine_layout, moto.cooling,
		moto.gear_ratios.size(), tr("STAT_GEARS")]
	for c in _bars.get_children():
		c.queue_free()
	_bar(tr("STAT_POWER"), "%.1f Nm" % s["torque"], s["torque"] / _maxima["torque"])
	_bar("Peso", "%.0f kg" % s["mass"], s["inv_mass"] / _maxima["inv_mass"])
	_bar("1/4 milla (est.)", "%.2f s" % s["et"], s["inv_et"] / _maxima["inv_et"])
	_bar("Vel. final (est.)", "%d km/h" % roundi(s["trap"]), s["trap"] / _maxima["trap"])
	var best: float = SaveManager.get_best(moto.category)
	_record_label.text = "%s: %s" % [tr("RECORD"), "%.3f s" % best if best > 0.0 else tr("NO_RECORD")]


func _bar(title: String, value: String, frac: float) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	var t := UITheme.label(title.to_upper(), 13, MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	row.add_child(UITheme.label(value, 18, UITheme.WHITE))
	v.add_child(row)
	var track := ProgressBar.new()
	track.show_percentage = false
	track.custom_minimum_size.y = 8
	track.max_value = 1.0
	track.value = clampf(frac, 0.0, 1.0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.skew = Vector2(0.4, 0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = RED
	fg.skew = Vector2(0.4, 0)
	track.add_theme_stylebox_override("background", bg)
	track.add_theme_stylebox_override("fill", fg)
	v.add_child(track)
	_bars.add_child(v)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UITheme.build()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	# Barra superior.
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 18
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	top.add_child(_plate_button("‹  " + tr("MENU"), Vector2(150, 54), func() -> void: _leave(MENU_SCENE)))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -6)
	title.add_child(UITheme.label(tr("GARAGE").to_upper(), 38, UITheme.WHITE))
	title.add_child(UITheme.label(tr("GARAGE_HINT"), 13, MUTED))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(_chip(tr("MONEY"), "$%d" % SaveManager.money))
	# Raíl de pestañas (izquierda).
	var rail := VBoxContainer.new()
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	rail.offset_left = 24
	rail.offset_top = -200
	rail.add_theme_constant_override("separation", 10)
	root.add_child(rail)
	_tabs.append(_tab(rail, "MOTOS", "Ficha técnica", func() -> void: _show_page(0)))
	_tabs.append(_tab(rail, "ESTÉTICA", "Pintura y piezas", func() -> void: _show_page(1)))
	_tab(rail, tr("WORKSHOP").to_upper(), "Mejoras", func() -> void: _leave(WORKSHOP_SCENE))
	_tab(rail, "CORRER", tr("MENU_QUICK"), func() -> void: _leave(RACE_SCENE))
	# Panel derecho.
	var right := PanelContainer.new()
	var st := UITheme.box(PANEL, Color(1, 1, 1, 0.2))
	st.set_corner_radius_all(12)
	st.set_content_margin_all(18)
	st.border_width_left = 4
	st.border_color = RED
	right.add_theme_stylebox_override("panel", st)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -400
	right.offset_right = -24
	right.offset_top = 96
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(right)
	var stack := VBoxContainer.new()
	right.add_child(stack)
	_spec_page = VBoxContainer.new()
	_spec_page.add_theme_constant_override("separation", 10)
	stack.add_child(_spec_page)
	_name_label = UITheme.label("", 30, UITheme.WHITE)
	_spec_page.add_child(_name_label)
	_sub_label = UITheme.label("", 14, MUTED)
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.custom_minimum_size.x = 340
	_spec_page.add_child(_sub_label)
	_bars = VBoxContainer.new()
	_bars.add_theme_constant_override("separation", 10)
	_spec_page.add_child(_bars)
	_record_label = UITheme.label("", 18, UITheme.ORANGE)
	_spec_page.add_child(_record_label)
	_style_page = VBoxContainer.new()
	stack.add_child(_style_page)
	_style_page.add_child(UITheme.label("ESTÉTICA", 26, UITheme.WHITE))
	_option_rows = VBoxContainer.new()
	_option_rows.add_theme_constant_override("separation", 8)
	_style_page.add_child(_option_rows)
	# Carrusel de motos (abajo).
	var strip := HBoxContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.offset_bottom = -18
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 14)
	root.add_child(strip)
	strip.add_child(_plate_button("◀", Vector2(56, 120), func() -> void: _garage.cycle_moto(-1)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1020, 164)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.add_child(scroll)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	scroll.add_child(cards)
	_carousel = scroll
	for i in _garage.motos.size():
		var card := _card(_garage.motos[i])
		card.pressed.connect(_garage.select.bind(i))
		cards.add_child(card)
		_cards.append(card)
	strip.add_child(_plate_button("▶", Vector2(56, 120), func() -> void: _garage.cycle_moto(1)))
	_show_page(0)
	_render_thumbnails.call_deferred()


func _show_page(i: int) -> void:
	_spec_page.visible = i == 0
	_style_page.visible = i == 1
	for t in _tabs.size():
		var on: bool = t == i
		_tabs[t].add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95) if on else PANEL,
			RED if on else Color(0.5, 0.52, 0.58, 0.5)))


func _tab(parent: Control, text: String, hint: String, action: Callable) -> Button:
	var b := _plate_button("", Vector2(190, 64), action)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := UITheme.label(text, 20, UITheme.WHITE)
	var h := UITheme.label(hint, 12, MUTED)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(a)
	v.add_child(h)
	b.add_child(v)
	parent.add_child(b)
	return b


func _card(moto: MotoData) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(200, 150)
	b.focus_mode = Control.FOCUS_ALL
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 6
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var img := TextureRect.new()
	_thumbs.append(img)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size.y = 96
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(img)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UITheme.label(moto.display_name, 16, UITheme.WHITE)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(n)
	var tag := UITheme.label("%d cc" % moto.displacement_cc, 14, RED)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tag)
	v.add_child(row)
	return b


func _style_card(b: Button, selected: bool) -> void:
	var st := UITheme.box(Color(0.45, 0.03, 0.06, 0.9) if selected else PANEL, RED if selected else Color(1, 1, 1, 0.2))
	st.set_corner_radius_all(10)
	st.set_border_width_all(3 if selected else 1)
	b.add_theme_stylebox_override("normal", st)
	var hv := st.duplicate() as StyleBoxFlat
	hv.border_color = UITheme.ORANGE
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("focus", hv)
	b.add_theme_stylebox_override("pressed", hv)


## Miniaturas de estudio: UN solo SubViewport que renderiza las motos de una en una; cada imagen se copia
## a una ImageTexture y la moto se libera. Antes había 21 viewports vivos con 21 motos completas y en GPUs
## con drivers antiguos se agotaban los objetos Vulkan (VkResult -10) y el juego se cerraba.
func _render_thumbnails() -> void:
	var vp := SubViewport.new()
	vp.size = THUMB
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	sun.light_energy = 2.0
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(3.6, 1.1, 0.4), Vector3(0, 0.55, 0))
	DirAccess.make_dir_recursive_absolute(THUMB_DIR)
	for i in _garage.motos.size():
		var moto: MotoData = _garage.motos[i]
		var look: MotoLook = SaveManager.get_look(moto.category)
		# Caché en disco: la miniatura solo se vuelve a renderizar si cambia la moto o su estética.
		var key: String = "%s/%s_%d.png" % [THUMB_DIR, moto.resource_path.get_file().get_basename(),
			hash([THUMB, moto.model_path, look.paint_index, look.rim_index, look.exhaust_index, look.fairing_index])]
		if FileAccess.file_exists(key):
			var cached := Image.load_from_file(key)
			if cached:
				_thumbs[i].texture = ImageTexture.create_from_image(cached)
				continue
		var view := MotorcycleView.new()
		vp.add_child(view)
		view.build(moto, look, _garage.catalog, RIDER_SUIT)
		view.position.z = -moto.wheelbase_m * 0.5
		view.set_rider_visible(false)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		# Dos fotogramas: el primero puede salir antes de que la malla y sus texturas estén en la GPU.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if not is_inside_tree():
			return
		var img := vp.get_texture().get_image()
		img.save_png(key)
		_thumbs[i].texture = ImageTexture.create_from_image(img)
		vp.remove_child(view)
		view.free()
	vp.queue_free()


func _chip(title: String, value: String) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UITheme.box(PANEL, Color(1, 1, 1, 0.28))
	st.set_corner_radius_all(10)
	st.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 150
	v.add_child(UITheme.label(title.to_upper(), 12, MUTED))
	v.add_child(UITheme.label(value, 22, UITheme.WHITE))
	p.add_child(v)
	return p


func _plate_button(text: String, size: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", UITheme.plate(PANEL, Color(0.5, 0.52, 0.58, 0.5)))
	var hover := UITheme.plate(Color(0.62, 0.04, 0.08, 0.96), RED)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", UITheme.plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	return b


func _rebuild_options() -> void:
	for child in _option_rows.get_children():
		child.queue_free()
	var c: CustomizationCatalog = _garage.catalog
	var moto: MotoData = _garage.current()
	var procedural: bool = moto.model_path.is_empty()
	# Solo se muestran opciones que el modelo actual puede representar de verdad.
	if procedural or moto.paintable:
		_swatches(tr("OPT_PAINT"), c.paints, c.paint_names, &"paint_index")
	if procedural:
		_swatches(tr("OPT_RIMS"), c.rims, c.rim_names, &"rim_index")
		_choice(tr("OPT_EXHAUST"), c.exhaust_names, &"exhaust_index")
	if not procedural and not moto.paintable:
		_option_rows.add_child(UITheme.label(tr("NO_PAINT"), 16, UITheme.STEEL.lightened(0.4)))


func _swatches(title: String, colors: PackedColorArray, names: PackedStringArray, option: StringName) -> void:
	_option_rows.add_child(UITheme.label(title, 18))
	var row := HBoxContainer.new()
	_option_rows.add_child(row)
	for i in colors.size():
		var b := Button.new()
		b.custom_minimum_size = SWATCH_SIZE
		b.tooltip_text = names[i]
		var style := UITheme.box(colors[i], UITheme.STEEL)
		b.add_theme_stylebox_override("normal", style)
		b.add_theme_stylebox_override("hover", UITheme.box(colors[i], UITheme.ORANGE))
		b.add_theme_stylebox_override("pressed", UITheme.box(colors[i], UITheme.WHITE))
		b.pressed.connect(_garage.set_option.bind(option, i))
		row.add_child(b)


func _choice(title: String, names: PackedStringArray, option: StringName) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.label(title, 18)
	l.custom_minimum_size.x = 140
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size.x = 260
	for n in names:
		opt.add_item(n)
	opt.select(_garage.look.get(option))
	opt.item_selected.connect(func(i: int) -> void: _garage.set_option(option, i))
	row.add_child(opt)
	_option_rows.add_child(row)


func _leave(scene: String) -> void:
	_garage.commit()
	get_tree().change_scene_to_file(scene)
