extends Node3D
## Taller: inventario, compra/venta, instalación y comparación antes/después con la simulación real.
## Escena: taller mecánico 3D (WorkshopRoom) con la moto actual en la plataforma; interfaz de carreras
## con raíl de categorías, fichas de piezas y panel de comparación.

const GARAGE_SCENE: String = "res://scenes/garage/garage.tscn"
const RIDER_SUIT: Color = Color("1a1a1a")
const KMH: float = 3.6
const QUALITY_COLORS: Array[Color] = [Color("c9ced6"), Color("ff7a1a"), Color("f32635")]
const RED: Color = Color("f32635")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.84)

var _shop := Workshop.new(SaveManager)
var _moto: MotoData
var _money_label: Label
var _list: VBoxContainer
var _compare: Label
var _category_filter: int = 0
var _tabs: Array[Button] = []


func _ready() -> void:
	_moto = GameSettings.selected_moto()
	var motos: Array[MotoData] = []
	for path in GameSettings.MOTO_PATHS:
		motos.append(load(path))
	WorkshopRoom.build(self, motos, _moto)
	var view := MotorcycleView.new()
	add_child(view)
	view.build(_moto, SaveManager.get_look(_moto.category), GameSettings.catalog(), RIDER_SUIT)
	view.set_rider_visible(false)
	view.position = Vector3(0, 0.08, -_moto.wheelbase_m * 0.5)
	view.rotation_degrees.y = -65
	var cam := Camera3D.new()
	cam.fov = 58
	cam.attributes = Graphics.camera_attributes()
	cam.position = Vector3(-3.4, 1.6, 4.6)
	add_child(cam)
	cam.look_at(Vector3(-3.4, 1.1, -1.0))
	_build_ui()
	_shop.changed.connect(_refresh)
	_refresh()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UITheme.build()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 18
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	top.add_child(_plate_button("‹  " + tr("GARAGE").to_upper(), Vector2(170, 54), 18,
		func() -> void: get_tree().change_scene_to_file(GARAGE_SCENE)))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -6)
	title.add_child(UITheme.label(tr("WORKSHOP").to_upper(), 38, UITheme.WHITE))
	title.add_child(UITheme.label(_moto.display_name, 15, RED))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var chip := _panel(Color(1, 1, 1, 0.28), 10)
	chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var cv := VBoxContainer.new()
	cv.custom_minimum_size.x = 150
	cv.add_child(UITheme.label(tr("MONEY").to_upper(), 12, MUTED))
	_money_label = UITheme.label("", 22, UITheme.WHITE)
	cv.add_child(_money_label)
	chip.add_child(cv)
	top.add_child(chip)
	# Raíl de categorías.
	var rail := VBoxContainer.new()
	rail.position = Vector2(24, 100)
	rail.add_theme_constant_override("separation", 6)
	root.add_child(rail)
	for i in PartData.CATEGORY_KEYS.size():
		var tab := _plate_button(tr(PartData.CATEGORY_KEYS[i]).to_upper(), Vector2(220, 50), 15, func() -> void:
			_category_filter = i
			_refresh())
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rail.add_child(tab)
		_tabs.append(tab)
	# Fichas de piezas.
	var parts := _panel(RED, 12)
	parts.position = Vector2(268, 100)
	parts.custom_minimum_size = Vector2(580, 0)
	root.add_child(parts)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	parts.add_child(pv)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	# Comparación antes/después.
	var cmp := _panel(Color(1, 1, 1, 0.22), 12)
	cmp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	cmp.offset_left = 268
	cmp.offset_bottom = -24
	cmp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cmp.custom_minimum_size = Vector2(580, 0)
	root.add_child(cmp)
	var cb := VBoxContainer.new()
	cmp.add_child(cb)
	cb.add_child(UITheme.label("COMPARACIÓN (SIMULACIÓN)", 13, MUTED))
	_compare = UITheme.label("Pulsa «%s» en una pieza para ver el antes/después." % tr("COMPARE"), 17, UITheme.WHITE)
	_compare.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compare.custom_minimum_size.x = 550
	cb.add_child(_compare)


func _refresh() -> void:
	_money_label.text = "$%d" % _shop.money()
	for i in _tabs.size():
		var on: bool = i == _category_filter
		_tabs[i].add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95) if on else PANEL,
			RED if on else Color(0.5, 0.52, 0.58, 0.5)))
	for child in _list.get_children():
		child.queue_free()
	for part in _shop.parts:
		if part.category == _category_filter:
			_list.add_child(_row(part))


func _row(part: PartData) -> Control:
	var card := PanelContainer.new()
	var st := UITheme.box(Color(0.06, 0.065, 0.08, 0.92), QUALITY_COLORS[part.quality - 1])
	st.set_corner_radius_all(8)
	st.set_border_width_all(1)
	st.border_width_left = 6
	st.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UITheme.label(part.display_name, 20, UITheme.WHITE))
	info.add_child(UITheme.label(tr("QUALITY_%d" % part.quality).to_upper(), 12, QUALITY_COLORS[part.quality - 1]))
	var fx := UITheme.label(" · ".join(part.effects()), 14, MUTED)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(fx)
	var status: String = ""
	if _shop.is_installed(_moto, part):
		status = tr("INSTALLED")
	elif _shop.owns(part):
		status = tr("OWNED")
	elif not part.is_compatible(_moto):
		status = tr("INCOMPATIBLE")
	var price := UITheme.label(status if status else "$%d" % part.price, 20, UITheme.ORANGE if status else UITheme.WHITE)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	actions.add_child(_action(tr("COMPARE"), true, func() -> void: _show_compare(part)))
	if not _shop.owns(part):
		actions.add_child(_action(tr("BUY"), _shop.money() >= part.price and part.is_compatible(_moto), func() -> void: _shop.buy(part)))
	elif _shop.is_installed(_moto, part):
		actions.add_child(_action(tr("UNINSTALL"), true, func() -> void: _shop.uninstall(_moto, part)))
	else:
		actions.add_child(_action(tr("INSTALL"), part.is_compatible(_moto), func() -> void: _shop.install(_moto, part)))
	if _shop.owns(part):
		actions.add_child(_action("%s $%d" % [tr("SELL"), roundi(part.price * Workshop.SELL_RATIO)], true, func() -> void: _shop.sell(part)))
	return card


func _action(text: String, enabled: bool, callback: Callable) -> Button:
	var b := _plate_button(text, Vector2(140, 36), 14, callback)
	b.disabled = not enabled
	b.add_theme_stylebox_override("disabled", UITheme.plate(Color(0.05, 0.05, 0.06, 0.6), Color(0.3, 0.3, 0.32, 0.4)))
	return b


func _panel(border: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UITheme.box(PANEL, border)
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", st)
	return p


func _plate_button(text: String, size: Vector2, font: int, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_stylebox_override("normal", UITheme.plate(PANEL, Color(0.5, 0.52, 0.58, 0.5)))
	var hover := UITheme.plate(Color(0.62, 0.04, 0.08, 0.96), RED)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", UITheme.plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	return b


func _show_compare(part: PartData) -> void:
	var before: MotoData = _shop.effective(_moto)
	var after: MotoData = _shop.preview(_moto, part)
	var track: TrackConditions = GameSettings.track()
	var b: Dictionary = QuarterMileEstimator.estimate(before, track)
	var a: Dictionary = QuarterMileEstimator.estimate(after, track)
	var top_b: float = MotoSimulation.new(before, track).top_speed() * KMH
	var top_a: float = MotoSimulation.new(after, track).top_speed() * KMH
	_compare.text = "%s — %s (%s)\n%s: %.3f → %.3f s   ·   %s: %d → %d km/h\n%s: %d → %d km/h   ·   %s: %.1f → %.1f kg" % [
		part.display_name, tr("CMP_TITLE"), track.display_name,
		tr("CMP_ET"), b["et"], a["et"], tr("CMP_TRAP"), roundi(b["trap"] * KMH), roundi(a["trap"] * KMH),
		tr("CMP_TOP"), roundi(top_b), roundi(top_a), tr("CMP_MASS"), before.mass_kg, after.mass_kg]
