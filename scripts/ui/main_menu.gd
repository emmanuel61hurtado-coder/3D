extends Node3D
## Menú principal con moto girando en exhibición. Cada opción cambia algo real.

const GARAGE_SCENE: String = "res://scenes/garage/garage.tscn"
const RACE_SCENE: String = "res://scenes/races/race.tscn"
const SPIN_SPEED: float = 0.35
const SHOWCASE_SUIT: Color = Color("1a1a1a")

var _showcase: Node3D
var _cover: TextureRect
var _cover_name: Label


func _ready() -> void:
	get_tree().paused = false
	var moto: MotoData = GameSettings.selected_moto()
	Showroom.build(self)
	_showcase = Node3D.new()
	_showcase.position.x = 0.0
	add_child(_showcase)
	var view := MotorcycleView.new()
	_showcase.add_child(view)
	view.build(moto, SaveManager.get_look(moto.category), GameSettings.catalog(), SHOWCASE_SUIT)
	view.position.z = -moto.wheelbase_m * 0.5
	var cam := Camera3D.new()
	cam.position = Vector3(-1.6, 1.3, 3.6)
	add_child(cam)
	cam.look_at(Vector3(-0.7, 0.5, 0))
	_build_ui(moto)


func _process(delta: float) -> void:
	_showcase.rotate_y(SPIN_SPEED * delta)


func _build_ui(moto: MotoData) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# Portada del escenario elegido (arte del pack de escenarios), a la derecha del menú.
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.box(Color(0, 0, 0, 0.6), UITheme.ORANGE))
	frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	layer.add_child(frame)
	var col := VBoxContainer.new()
	frame.add_child(col)
	_cover = TextureRect.new()
	_cover.custom_minimum_size = Vector2(560, 313)
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	col.add_child(_cover)
	_cover_name = UITheme.label("", 22, UITheme.WHITE)
	col.add_child(_cover_name)
	_show_cover()
	var box := VBoxContainer.new()
	box.theme = UITheme.build()
	box.position = Vector2(80, 60)
	box.add_theme_constant_override("separation", 14)
	layer.add_child(box)
	box.add_child(UITheme.label(tr("MENU_TITLE"), 64, UITheme.WHITE))
	box.add_child(UITheme.label(tr("MENU_SUB"), 28, UITheme.RED))
	box.add_child(UITheme.label(moto.display_name, 22, UITheme.ORANGE))
	box.add_child(UITheme.label("%s: $%d" % [tr("MONEY"), SaveManager.money], 20, UITheme.WHITE))
	var best: float = SaveManager.get_best(moto.category)
	box.add_child(UITheme.label("%s: %s" % [tr("RECORD"), "%.3f s" % best if best > 0.0 else tr("NO_RECORD")], 20, UITheme.STEEL.lightened(0.5)))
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
	var start := UITheme.button(tr("MENU_QUICK"), func() -> void: get_tree().change_scene_to_file(RACE_SCENE))
	box.add_child(start)
	box.add_child(UITheme.button(tr("GARAGE"), func() -> void: get_tree().change_scene_to_file(GARAGE_SCENE)))
	box.add_child(UITheme.button(tr("MENU_QUIT"), func() -> void: get_tree().quit()))
	start.grab_focus.call_deferred()


func _option(parent: Control, title: String, items: Array, selected: int, on_select: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := UITheme.label(title, 20)
	l.custom_minimum_size.x = 200
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size.x = 300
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
