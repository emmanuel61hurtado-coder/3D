extends Node3D
## Garaje 3D: cámara orbital, selección de moto y personalización visual con vista inmediata.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const WORKSHOP_SCENE: String = "res://scenes/workshop/workshop.tscn"
const RACE_SCENE: String = "res://scenes/races/race.tscn"
const RIDER_SUIT: Color = Color("1a1a1a")
const SWATCH_SIZE: Vector2 = Vector2(44, 44)
const KMH: float = 3.6

var _garage := GarageManager.new()
var _view: MotorcycleView
var _name_label: Label
var _stats_label: Label
var _option_rows: VBoxContainer


func _ready() -> void:
	Showroom.build(self)
	add_child(OrbitCamera.new())
	_build_ui()
	_garage.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var moto: MotoData = _garage.current()
	if _view == null or _view.get_meta(&"category", &"") != moto.category:
		if _view:
			_view.queue_free()
		_view = MotorcycleView.new()
		_view.set_meta(&"category", moto.category)
		add_child(_view)
		_view.build(moto, _garage.look, _garage.catalog, RIDER_SUIT)
		_view.position.z = -moto.wheelbase_m * 0.5
		_name_label.text = moto.display_name
		var tuned: MotoData = Workshop.new(SaveManager).effective(moto)
		var est: Dictionary = QuarterMileEstimator.estimate(tuned, GameSettings.track())
		var best: float = SaveManager.get_best(moto.category)
		_stats_label.text = "%d cc · %s · %s\n%s: %.1f Nm · %.0f kg · %d %s\n%s: %.2f s · %d km/h\n%s: %s" % [
			moto.displacement_cc, moto.engine_layout, moto.cooling,
			tr("STAT_POWER"), tuned.peak_torque_nm, tuned.mass_kg, moto.gear_ratios.size(), tr("STAT_GEARS"),
			tr("STAT_EST"), est["et"], roundi(est["trap"] * KMH),
			tr("RECORD"), "%.3f s" % best if best > 0.0 else tr("NO_RECORD")]
		_rebuild_options()
	_view.apply_look(_garage.look, _garage.catalog)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.theme = UITheme.build()
	panel.position = Vector2(40, 40)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UITheme.label(tr("GARAGE"), 40, UITheme.RED))
	var selector := HBoxContainer.new()
	box.add_child(selector)
	selector.add_child(_small_button("◀", func() -> void: _garage.cycle_moto(-1)))
	_name_label = UITheme.label("", 30, UITheme.ORANGE)
	_name_label.custom_minimum_size.x = 260
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selector.add_child(_name_label)
	selector.add_child(_small_button("▶", func() -> void: _garage.cycle_moto(1)))
	_stats_label = UITheme.label("", 18, UITheme.WHITE)
	box.add_child(_stats_label)
	_option_rows = VBoxContainer.new()
	box.add_child(_option_rows)
	box.add_child(UITheme.label(tr("GARAGE_HINT"), 16, UITheme.STEEL.lightened(0.4)))
	box.add_child(UITheme.button(tr("WORKSHOP"), func() -> void: _leave(WORKSHOP_SCENE)))
	box.add_child(UITheme.button(tr("MENU_QUICK"), func() -> void: _leave(RACE_SCENE)))
	box.add_child(UITheme.button(tr("MENU"), func() -> void: _leave(MENU_SCENE)))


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
		_choice(tr("OPT_FAIRING"), c.fairing_names, &"fairing_index")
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


func _small_button(text: String, action: Callable) -> Button:
	var b := UITheme.button(text, action)
	b.custom_minimum_size = Vector2(56, 56)
	return b


func _leave(scene: String) -> void:
	_garage.commit()
	get_tree().change_scene_to_file(scene)
