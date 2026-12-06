extends Node3D
## Menú principal con moto girando en exhibición. Cada opción cambia algo real.

const GARAGE_SCENE: String = "res://scenes/garage/garage.tscn"
const RACE_SCENE: String = "res://scenes/races/race.tscn"
const SPIN_SPEED: float = 0.35
const SHOWCASE_SUIT: Color = Color("1a1a1a")

var _showcase: Node3D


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
	var box := VBoxContainer.new()
	box.theme = UITheme.build()
	box.position = Vector2(80, 120)
	box.add_theme_constant_override("separation", 14)
	layer.add_child(box)
	box.add_child(UITheme.label(tr("MENU_TITLE"), 64, UITheme.WHITE))
	box.add_child(UITheme.label(tr("MENU_SUB"), 28, UITheme.RED))
	box.add_child(UITheme.label(moto.display_name, 22, UITheme.ORANGE))
	var best: float = SaveManager.get_best(moto.category)
	box.add_child(UITheme.label("%s: %s" % [tr("RECORD"), "%.3f s" % best if best > 0.0 else tr("NO_RECORD")], 20, UITheme.STEEL.lightened(0.5)))
	_option(box, tr("OPT_GEARBOX"), [tr("OPT_AUTO"), tr("OPT_MANUAL")], 0 if GameSettings.automatic else 1,
		func(i: int) -> void: GameSettings.automatic = i == 0)
	_option(box, tr("OPT_MODE"), [tr("OPT_EASY"), tr("OPT_HARD")], 0 if GameSettings.assisted else 1,
		func(i: int) -> void: GameSettings.assisted = i == 0)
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


func _option(parent: Control, title: String, items: Array, selected: int, on_select: Callable) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.label(title, 20)
	l.custom_minimum_size.x = 140
	row.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size.x = 300
	for item in items:
		opt.add_item(item)
	opt.select(selected)
	opt.item_selected.connect(on_select)
	row.add_child(opt)
	parent.add_child(row)
