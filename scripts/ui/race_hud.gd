class_name RaceHUD
extends CanvasLayer
## HUD, pausa y resultados. Solo escucha señales y lee el estado para mostrarlo.

signal retry_requested
signal menu_requested
signal replay_requested

const LAMP_SIZE: Vector2 = Vector2(34, 34)
const MESSAGE_TIME: float = 1.5
const MARGIN: int = 24
const KMH: float = 3.6

var _player: Racer
var _rival: Racer
var _config: RaceConfig
var _manager: RaceManager
var _time_label: Label
var _speed_label: Label
var _gear_label: Label
var _rpm_bar: ProgressBar
var _rpm_fill: StyleBoxFlat
var _gauge: SpeedoGauge
var _status: Label
var _message: Label
var _splits: Label
var _lamps: Array[ColorRect] = []
var _progress: Array[ProgressBar] = []
var _pause_panel: Control
var _results_panel: PanelContainer
var _message_timer: float = 0.0


func setup(manager: RaceManager, player: Racer, rival: Racer, config: RaceConfig, hint: String) -> void:
	_manager = manager
	_player = player
	_rival = rival
	_config = config
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top(root)
	_build_dash(root)
	_message = UITheme.label(hint, 34, UITheme.WHITE)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.position.y = 150
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(_message)
	_splits = UITheme.label("", 22, UITheme.WHITE)
	_splits.position = Vector2(MARGIN, 190)
	root.add_child(_splits)
	var controls := UITheme.label(UserSettings.controls_hint(), 16, UITheme.STEEL.lightened(0.4))
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, MARGIN)
	root.add_child(controls)
	_pause_panel = _menu_panel(root, tr("PAUSE"), [[tr("RESUME"), toggle_pause], [tr("RETRY"), retry_requested.emit], [tr("MENU"), menu_requested.emit]])
	manager.light_changed.connect(_on_light)
	player.split_reached.connect(_on_split)
	player.finished.connect(func(_r: Racer) -> void: _flash(tr("FINISH")))


func _build_top(root: Control) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, MARGIN)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(box)
	var lamps := HBoxContainer.new()
	lamps.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(lamps)
	for i in _config.amber_count + 1:
		var lamp := ColorRect.new()
		lamp.custom_minimum_size = LAMP_SIZE
		lamp.color = UITheme.GRAPHITE
		lamps.add_child(lamp)
		_lamps.append(lamp)
	_time_label = UITheme.label("0.000", 40, UITheme.WHITE)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_time_label)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UITheme.box(UITheme.ORANGE, Color.TRANSPARENT))
	badge.position = Vector2(MARGIN, MARGIN)
	badge.add_child(UITheme.label(GameSettings.track().display_name, 18, UITheme.WHITE))
	root.add_child(badge)
	var bars := VBoxContainer.new()
	bars.position = Vector2(MARGIN, MARGIN + 48)
	root.add_child(bars)
	for racer in [_player, _rival]:
		var row := HBoxContainer.new()
		var name_label := UITheme.label(racer.display_name, 18, UITheme.ORANGE if racer.is_player else UITheme.WHITE)
		name_label.custom_minimum_size.x = 140
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(320, 18)
		bar.max_value = _config.distance_m
		bar.show_percentage = false
		var fill := UITheme.box(UITheme.ORANGE if racer.is_player else UITheme.STEEL, Color.TRANSPARENT)
		fill.set_content_margin_all(0)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		bars.add_child(row)
		_progress.append(bar)


func _build_dash(root: Control) -> void:
	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_gauge = SpeedoGauge.new()
	var data: MotoData = _player.sim.data
	_gauge.setup(_player.sim.top_speed() * KMH, data.max_rpm, data.rev_limit_rpm * 0.94)
	box.add_child(_gauge)
	_status = UITheme.label("", 18, UITheme.ORANGE)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)


## Telemetría de la repetición (la pone race_screen); vacía = carrera en vivo.
var replay_snap: Dictionary = {}

func _process(delta: float) -> void:
	if not replay_snap.is_empty():
		_gauge.feed(replay_snap.speed, replay_snap.rpm, replay_snap.gear, delta)
		_time_label.text = "%.3f" % replay_snap.get("clock", 0.0)
		_status.text = ""
		return
	var sim: MotoSimulation = _player.sim
	_gauge.feed(sim.speed, sim.engine.rpm, sim.transmission.gear, delta)
	var flags: PackedStringArray = []
	if sim.wheelspin:
		flags.append(tr("WHEELSPIN"))
	if sim.wheelie_ratio > 1.0:
		flags.append(tr("WHEELIE"))
	if sim.clutch_slipping:
		flags.append(tr("CLUTCH"))
	_status.text = " · ".join(flags)
	for i in _progress.size():
		_progress[i].value = [_player, _rival][i].sim.distance
	var green: float = _manager.countdown.green_time
	if _player.has_finished():
		_time_label.text = "%.3f" % _player.total_time()
	else:
		_time_label.text = "%.3f" % maxf(0.0, _manager.race_time - green)
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _results_panel == null:
		toggle_pause()


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	_pause_panel.visible = get_tree().paused


func flash_false_start() -> void:
	_flash(tr("FALSE_START"), UITheme.RED)


func show_results(ranking: Array[Racer], is_record: bool, prize: int) -> void:
	var won: bool = ranking[0] == _player and _player.is_valid()
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 28)
	for header in [tr("COL_RIDER"), tr("COL_REACTION")] + Array(_config.split_names) + [tr("COL_ET"), tr("COL_TRAP"), ""]:
		grid.add_child(UITheme.label(header, 18, UITheme.STEEL.lightened(0.4)))
	for racer in ranking:
		var color: Color = UITheme.ORANGE if racer.is_player else UITheme.WHITE
		grid.add_child(UITheme.label(racer.display_name, 22, color))
		grid.add_child(UITheme.label(_fmt(racer.reaction_time), 22, color))
		for split in _config.split_names:
			grid.add_child(UITheme.label(_fmt(racer.splits.get(split, Racer.NOT_SET)), 22, color))
		grid.add_child(UITheme.label(_fmt(racer.elapsed_time), 22, color))
		grid.add_child(UITheme.label("%d km/h" % roundi(racer.trap_speed * KMH), 22, color))
		var status: String = tr("DQ") if racer.false_start else ("" if racer.has_finished() else tr("DNF"))
		grid.add_child(UITheme.label(status, 22, UITheme.RED))
	var title: String = tr("RES_WIN") if won else tr("RES_LOSE")
	title += "   %s: $%d" % [tr("PRIZE"), prize]
	if is_record:
		title += "   " + tr("RES_NEW_RECORD")
	_results_panel = _menu_panel(_pause_panel.get_parent(), title, [["VER REPETICIÓN", replay_requested.emit], [tr("RETRY"), retry_requested.emit], [tr("MENU"), menu_requested.emit]], grid)
	_results_panel.visible = true


func _menu_panel(root: Control, title: String, buttons: Array, content: Control = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.visible = false
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var heading := UITheme.label(title, 40, UITheme.RED)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	if content:
		box.add_child(content)
	for entry in buttons:
		var b: Button = UITheme.button(entry[0], entry[1])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)
	return panel


func _on_light(index: int) -> void:
	for i in _lamps.size():
		var is_green: bool = index == _config.amber_count
		if i == _config.amber_count:
			_lamps[i].color = UITheme.GREEN if is_green else UITheme.GRAPHITE
		else:
			_lamps[i].color = UITheme.AMBER if i <= index and not is_green else UITheme.GRAPHITE
	if index == _config.amber_count and not _player.false_start:
		_flash(tr("GO"), UITheme.GREEN)


func _on_split(split_name: String, time: float) -> void:
	_splits.text += "%s  %.3f\n" % [split_name, time]


func _flash(text: String, color: Color = UITheme.WHITE) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	_message_timer = MESSAGE_TIME


func _fmt(value: float) -> String:
	return "—" if value == Racer.NOT_SET else "%.3f" % value


## Modo repetición: oculta los resultados y muestra el rótulo; al terminar vuelven los resultados.
var _replay_tag: Label

func set_replay(on: bool) -> void:
	if _results_panel:
		_results_panel.visible = not on
	if _replay_tag == null:
		_replay_tag = UITheme.label("● REPETICIÓN   ·   Esc para salir", 24, UITheme.RED)
		_replay_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_replay_tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_replay_tag.offset_top = 112
		_pause_panel.get_parent().add_child(_replay_tag)
	_replay_tag.visible = on
	if not on:
		replay_snap = {}
