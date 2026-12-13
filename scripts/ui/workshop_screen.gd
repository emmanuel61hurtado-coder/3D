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
var _parts3d: PartVisuals
var _view: MotorcycleView
var _cam: OrbitCamera
var _preview: StringName = &""
var _parts_panel: Control
var _cmp_panel: Control
var _tune_panel: Control
var _tune_box: VBoxContainer
var _dyno: DynoChart
const TUNE_TAB: int = 9
## Encuadre por categoría (yaw, pitch, distancia): la cámara va a la zona de la moto donde va la pieza.
const FOCUS: Array[Vector3] = [Vector3(1.6, 0.2, 3.2), Vector3(-1.5, 0.25, 3.2), Vector3(0.8, 0.2, 3.0),
	Vector3(1.2, 0.7, 3.2), Vector3(-1.2, 0.2, 3.0), Vector3(1.2, 0.25, 3.0), Vector3(2.3, 0.15, 3.2),
	Vector3(2.0, 0.15, 2.7), Vector3(2.8, 0.3, 3.4)]


func _ready() -> void:
	_moto = GameSettings.selected_moto()
	var motos: Array[MotoData] = []
	for path in GameSettings.MOTO_PATHS:
		motos.append(load(path))
	WorkshopRoom.build(self, motos, _moto)
	_view = MotorcycleView.new()
	add_child(_view)
	_view.build(_moto, SaveManager.get_look(_moto.category), GameSettings.catalog(), RIDER_SUIT)
	_view.set_rider_visible(false)
	_view.position = Vector3(0, 0.08, -_moto.wheelbase_m * 0.5)
	_parts3d = _view.part_visuals()
	# Cámara orbital sobre la moto (arrastrar/rueda), desplazada para que la moto quede libre a la derecha.
	_cam = OrbitCamera.new()
	_cam.attributes = Graphics.camera_attributes()
	_cam.h_offset = -0.75
	_cam.target = Vector3(0, 0.6, 0)
	add_child(_cam)
	_focus(0)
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
			_preview = &""
			_focus(i)
			_refresh())
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rail.add_child(tab)
		_tabs.append(tab)
	var tune_tab := _plate_button("REGLAJE Y DINAMÓMETRO", Vector2(220, 50), 14, func() -> void:
		_category_filter = TUNE_TAB
		_preview = &""
		_focus(4)
		_refresh())
	tune_tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rail.add_child(tune_tab)
	_tabs.append(tune_tab)
	# Fichas de piezas.
	var parts := _panel(RED, 12)
	parts.position = Vector2(268, 100)
	parts.custom_minimum_size = Vector2(580, 0)
	root.add_child(parts)
	_parts_panel = parts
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
	_cmp_panel = cmp
	var cb := VBoxContainer.new()
	cmp.add_child(cb)
	cb.add_child(UITheme.label("COMPARACIÓN (SIMULACIÓN)", 13, MUTED))
	_compare = UITheme.label("Pulsa «%s» en una pieza para ver el antes/después." % tr("COMPARE"), 17, UITheme.WHITE)
	_compare.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compare.custom_minimum_size.x = 550
	cb.add_child(_compare)
	# Reglaje de transmisión + banco de potencia.
	_tune_panel = _panel(RED, 12)
	_tune_panel.position = Vector2(268, 100)
	_tune_panel.custom_minimum_size = Vector2(580, 0)
	root.add_child(_tune_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	_tune_panel.add_child(tv)
	_tune_box = VBoxContainer.new()
	_tune_box.add_theme_constant_override("separation", 4)
	tv.add_child(_tune_box)
	_dyno = DynoChart.new()
	_dyno.custom_minimum_size = Vector2(550, 190)
	tv.add_child(_dyno)


func _refresh() -> void:
	_money_label.text = "$%d" % _shop.money()
	for i in _tabs.size():
		var on: bool = i == _category_filter
		_tabs[i].add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95) if on else PANEL,
			RED if on else Color(0.5, 0.52, 0.58, 0.5)))
	var ids: Array[StringName] = []
	for p in _shop.installed_parts(_moto):
		ids.append(p.id)
	if _preview != &"" and not ids.has(_preview):
		ids.append(_preview)
	_parts3d.show_parts(ids)
	var tuning: bool = _category_filter == TUNE_TAB
	_parts_panel.visible = not tuning
	_cmp_panel.visible = not tuning
	_tune_panel.visible = tuning
	if tuning:
		_build_tune()
		return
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
		actions.add_child(_action(tr("INSTALL"), part.is_compatible(_moto), func() -> void:
			_shop.install(_moto, part)
			_parts3d.highlight(part.id)))
	if _shop.owns(part):
		actions.add_child(_action("%s $%d" % [tr("SELL"), roundi(part.price * Workshop.SELL_RATIO)], true, func() -> void: _shop.sell(part)))
	return card


func _focus(category: int) -> void:
	var f: Vector3 = FOCUS[category]
	_cam.yaw = f.x
	_cam.pitch = f.y
	_cam.distance = f.z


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
	_preview = part.id
	_refresh()
	_parts3d.highlight(part.id)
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


## Página de reglaje: piñón, corona y recorrido de cada marcha con lectura en vivo de velocidad por marcha.
func _build_tune() -> void:
	for c in _tune_box.get_children():
		c.queue_free()
	var tune: Dictionary = GearTune.get_tune(_moto, SaveManager)
	var tuned: MotoData = _shop.effective(_moto)
	_dyno.show_motos(_moto, tuned)
	var drive: String = _moto.chain if _moto.chain == "Cardán" or _moto.chain == "Correa" else "cadena " + _moto.chain
	var head := "%s · %d cc · %s · %s · primaria %.3f" % [_moto.display_name, tuned.displacement_cc,
		_moto.fuel_system, drive, _moto.primary_ratio]
	_tune_box.add_child(UITheme.label(head, 14, MUTED))
	var sprockets := HBoxContainer.new()
	sprockets.add_theme_constant_override("separation", 10)
	_tune_box.add_child(sprockets)
	if _moto.front_sprocket > 0 and _moto.rear_sprocket > 0:
		sprockets.add_child(_spin("Piñón", tune["front"], _moto.front_sprocket - GearTune.FRONT_RANGE, _moto.front_sprocket + GearTune.FRONT_RANGE, 1.0,
			func(v: float) -> void: _set_tune("front", int(v))))
		sprockets.add_child(_spin("Corona", tune["rear"], _moto.rear_sprocket - GearTune.REAR_RANGE, _moto.rear_sprocket + GearTune.REAR_RANGE, 1.0,
			func(v: float) -> void: _set_tune("rear", int(v))))
	else:
		# transmisión por cardán: la relación del grupo cónico es fija, solo se reglan las marchas
		sprockets.add_child(UITheme.label("Cardán · grupo cónico fijo", 16, MUTED))
	sprockets.add_child(UITheme.label("Final total %.2f" % tuned.final_drive, 16, UITheme.ORANGE))
	var circ: float = TAU * tuned.wheel_radius_m
	for i in tuned.gear_ratios.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := UITheme.label("%dª" % (i + 1), 16, UITheme.WHITE)
		l.custom_minimum_size.x = 34
		row.add_child(l)
		var slider := HSlider.new()
		slider.min_value = GearTune.GEAR_MIN
		slider.max_value = GearTune.GEAR_MAX
		slider.step = 0.01
		slider.value = float(tune["gears"][i])
		slider.custom_minimum_size.x = 220
		var gi: int = i
		slider.drag_ended.connect(func(_changed: bool) -> void: _set_gear(gi, slider.value))
		row.add_child(slider)
		var vmax: float = tuned.rev_limit_rpm / 60.0 / (tuned.gear_ratios[i] * tuned.final_drive) * circ * 3.6
		row.add_child(UITheme.label("rel. %.3f · %d km/h al corte" % [tuned.gear_ratios[i], roundi(vmax)], 14, MUTED))
		_tune_box.add_child(row)
	var est: Dictionary = QuarterMileEstimator.estimate(tuned, GameSettings.track())
	_tune_box.add_child(UITheme.label("Estimación 402 m: %.3f s · %d km/h  ·  par máx %.1f Nm · %d CV" % [est["et"],
		roundi(est["trap"] * KMH), tuned.peak_torque_nm, roundi(_peak_hp(tuned))], 16, UITheme.WHITE))
	_tune_box.add_child(_action("De serie", true, func() -> void:
		GearTune.reset(_moto, SaveManager)
		_refresh()))


func _peak_hp(m: MotoData) -> float:
	var best: float = 0.0
	for i in 61:
		best = maxf(best, DynoChart.hp_at(m, m.rev_limit_rpm * i / 60.0))
	return best


func _spin(title: String, value: float, lo: float, hi: float, step: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(UITheme.label(title, 15, MUTED))
	var s := SpinBox.new()
	s.min_value = maxf(lo, 9.0)
	s.max_value = hi
	s.step = step
	s.value = value
	s.value_changed.connect(on_change)
	row.add_child(s)
	return row


func _set_tune(key: String, value: int) -> void:
	var t: Dictionary = GearTune.get_tune(_moto, SaveManager)
	t[key] = value
	GearTune.set_tune(_moto, t, SaveManager)
	_refresh.call_deferred()


func _set_gear(i: int, value: float) -> void:
	var t: Dictionary = GearTune.get_tune(_moto, SaveManager)
	t["gears"][i] = value
	GearTune.set_tune(_moto, t, SaveManager)
	_refresh.call_deferred()
