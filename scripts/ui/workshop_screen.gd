extends Node3D
## Taller: inventario, compra/venta, instalación y comparación antes/después con la simulación real.

const GARAGE_SCENE: String = "res://scenes/garage/garage.tscn"
const RIDER_SUIT: Color = Color("1a1a1a")
const KMH: float = 3.6
const QUALITY_COLORS: Array[Color] = [Color("c9ced6"), Color("ff7a1a"), Color("d1202f")]

var _shop := Workshop.new(SaveManager)
var _moto: MotoData
var _money_label: Label
var _list: VBoxContainer
var _compare: Label
var _category_filter: int = 0


func _ready() -> void:
	_moto = GameSettings.selected_moto()
	Showroom.build(self)
	var view := MotorcycleView.new()
	add_child(view)
	view.build(_moto, SaveManager.get_look(_moto.category), GameSettings.catalog(), RIDER_SUIT)
	view.position = Vector3(0, 0, -_moto.wheelbase_m * 0.5)
	view.rotation_degrees.y = -65
	var cam := Camera3D.new()
	cam.position = Vector3(-2.4, 1.2, 3.6)
	add_child(cam)
	cam.look_at(Vector3(-2.4, 0.6, 0))
	_build_ui()
	_shop.changed.connect(_refresh)
	_refresh()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.theme = UITheme.build()
	panel.position = Vector2(30, 30)
	panel.custom_minimum_size = Vector2(780, 830)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UITheme.label(tr("WORKSHOP"), 36, UITheme.RED))
	header.add_child(UITheme.label("  " + _moto.display_name, 26, UITheme.ORANGE))
	_money_label = UITheme.label("", 24, UITheme.WHITE)
	_money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_money_label)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	var group := ButtonGroup.new()
	for i in PartData.CATEGORY_KEYS.size():
		var tab := Button.new()
		tab.text = tr(PartData.CATEGORY_KEYS[i])
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = i == _category_filter
		tab.add_theme_font_size_override("font_size", 15)
		tab.pressed.connect(func() -> void:
			_category_filter = i
			_refresh())
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 470
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_compare = UITheme.label("", 18, UITheme.WHITE)
	box.add_child(_compare)
	box.add_child(UITheme.button(tr("BACK"), func() -> void: get_tree().change_scene_to_file(GARAGE_SCENE)))


func _refresh() -> void:
	_money_label.text = "%s: $%d" % [tr("MONEY"), _shop.money()]
	for child in _list.get_children():
		child.queue_free()
	for part in _shop.parts:
		if part.category == _category_filter:
			_list.add_child(_row(part))


func _row(part: PartData) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UITheme.label("%s  ·  %s" % [part.display_name, tr("QUALITY_%d" % part.quality)], 20, QUALITY_COLORS[part.quality - 1]))
	info.add_child(UITheme.label(" · ".join(part.effects()), 15, UITheme.STEEL.lightened(0.5)))
	var status: String = ""
	if _shop.is_installed(_moto, part):
		status = tr("INSTALLED")
	elif _shop.owns(part):
		status = tr("OWNED")
	elif not part.is_compatible(_moto):
		status = tr("INCOMPATIBLE")
	row.add_child(UITheme.label(status if status else "$%d" % part.price, 18, UITheme.ORANGE if status else UITheme.WHITE))
	row.add_child(_action(tr("COMPARE"), true, func() -> void: _show_compare(part)))
	if not _shop.owns(part):
		row.add_child(_action(tr("BUY"), _shop.money() >= part.price and part.is_compatible(_moto), func() -> void: _shop.buy(part)))
	elif _shop.is_installed(_moto, part):
		row.add_child(_action(tr("UNINSTALL"), true, func() -> void: _shop.uninstall(_moto, part)))
	else:
		row.add_child(_action(tr("INSTALL"), part.is_compatible(_moto), func() -> void: _shop.install(_moto, part)))
	if _shop.owns(part):
		row.add_child(_action("%s $%d" % [tr("SELL"), roundi(part.price * Workshop.SELL_RATIO)], true, func() -> void: _shop.sell(part)))
	return row


func _action(text: String, enabled: bool, callback: Callable) -> Button:
	var b := UITheme.button(text, callback)
	b.custom_minimum_size = Vector2(120, 44)
	b.add_theme_font_size_override("font_size", 16)
	b.disabled = not enabled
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
