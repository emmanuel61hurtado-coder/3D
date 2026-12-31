extends Node3D
## Monta la carrera: pista, motos, cámaras, sonido y HUD. Conecta sistemas por señales.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const TREE_DISTANCE: float = 18.0      ## pórtico de salida por delante de la línea, visible desde la moto
const PLAYER_SUIT: Color = Color("1a1a1a")
const RIVAL_SUIT: Color = Color("e0e0e0")
const RIVAL_VOLUME_OFFSET_DB: float = -4.0

var _manager: RaceManager
var _player: Racer
var _rival: Racer
var _views: Array[MotorcycleView] = []
var _camera: CameraManager
var _tree: StartTreeView
var _hud: RaceHUD
var _false_start_shown: Dictionary = {}


func _ready() -> void:
	get_tree().paused = false
	var config: RaceConfig = GameSettings.race_config()
	var track: TrackConditions = GameSettings.track()
	var assists: AssistSettings = GameSettings.assists()
	var moto: MotoData = GameSettings.selected_moto()
	var player_moto: MotoData = Workshop.new(SaveManager).effective(moto)
	var catalog: CustomizationCatalog = GameSettings.catalog()
	TrackBuilder.build(self, config, track)
	_tree = StartTreeView.new()
	_tree.build(config.amber_count)
	_tree.position.z = -TREE_DISTANCE
	add_child(_tree)

	var player_driver := PlayerDriver.new(assists)
	var profile: AIProfile = GameSettings.opponent_profile()
	var seed_value: int = Time.get_ticks_usec()
	_player = Racer.new(tr("YOU"), true, player_moto, player_driver, config, track, assists)
	_rival = Racer.new(profile.display_name, false, moto, OpponentAI.new(profile, seed_value), config, track)
	_manager = RaceManager.new()
	add_child(_manager)
	var racers: Array[Racer] = [_player, _rival]
	_manager.setup(config, racers, seed_value)

	for i in racers.size():
		var view := MotorcycleView.new()
		add_child(view)
		view.build(moto, SaveManager.get_look(moto.category) if i == 0 else _rival_look(catalog, seed_value), catalog, PLAYER_SUIT if i == 0 else RIVAL_SUIT, i > 0)
		view.position.x = TrackBuilder.lane_x(i)
		var audio := EngineAudio.new()
		view.add_child(audio)
		audio.attach(racers[i].sim)
		if i > 0:
			audio.volume_db += RIVAL_VOLUME_OFFSET_DB
		_views.append(view)
		if i == 0:
			view.enable_cockpit()
			var installed: Array[StringName] = []
			for part in Workshop.new(SaveManager).installed_parts(moto):
				installed.append(part.id)
			view.part_visuals().show_parts(installed)
		view.update_from(racers[i].sim, 0.0, 0.0)
		view.set_night(track.time_of_day == TrackConditions.TimeOfDay.NIGHT)
		view.set_surface(track.weather == TrackConditions.Weather.RAIN, track.venue == TrackConditions.Venue.DESERT_HIGHWAY)
	_camera = CameraManager.new()
	add_child(_camera)
	_camera.follow(_views[0])

	_hud = RaceHUD.new()
	add_child(_hud)
	_hud.setup(_manager, _player, _rival, config, _hint(assists))
	_hud.retry_requested.connect(func() -> void: get_tree().reload_current_scene())
	_hud.menu_requested.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	_hud.replay_requested.connect(_start_replay)
	_manager.light_changed.connect(func(index: int) -> void: _tree.show_light(index, _manager.countdown.green_index()))
	_manager.results_ready.connect(_on_results)
	_manager.start()


const REPLAY_FIELDS: PackedStringArray = ["speed", "accel", "rpm", "rpm_frac", "gear", "shift_event", "throttle", "brake",
	"clutch", "wheelspin", "lift", "rear_omega", "front_omega", "stroke", "cylinders", "finished", "time"]
var _replay: Array = []          ## fotogramas: [[z, telemetría] por moto]
var _replaying: bool = false
var _replay_i: int = 0
var _tail_frames: int = 150


func _process(delta: float) -> void:
	_update_crowd(delta)
	if _replaying:
		_play_replay(delta)
		return
	var racers: Array[Racer] = [_player, _rival]
	for i in racers.size():
		_views[i].update_from(racers[i].sim, 0.0, delta, racers[i].last_input, racers[i].has_finished())
		if racers[i].false_start and not _false_start_shown.has(i):
			_false_start_shown[i] = true
			_tree.show_false_start()
			if racers[i].is_player:
				_hud.flash_false_start()
	_record()


## Ánimo del público: expectación en la cuenta atrás, estallido en la verde y en la meta.
func _update_crowd(delta: float) -> void:
	var target: float = 0.35
	match _manager.state:
		RaceManager.State.COUNTDOWN:
			target = 0.5
		RaceManager.State.RACING:
			target = 0.75
		RaceManager.State.FINISHED, RaceManager.State.RESULTS:
			target = 0.6
	if _manager.state == RaceManager.State.RACING and _player.sim.distance < 30.0:
		target = 1.0
	if _player.has_finished() and _manager.race_time - _player.finish_time < 3.0:
		target = 1.0
	if _player.has_finished() and not _camera.tv:
		_camera.set_tv(true)
	CrowdMood.set_level(move_toward(CrowdMood.excitement, target, delta * 1.5))


func _unhandled_input(event: InputEvent) -> void:
	if _replaying and event.is_action_pressed(&"ui_cancel"):
		_stop_replay()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"toggle_camera"):
		_camera.toggle()


func _on_results(ranking: Array[Racer]) -> void:
	var is_record: bool = _player.is_valid() and SaveManager.submit_et(_player.sim.data.category, _player.elapsed_time)
	var won: bool = ranking[0] == _player and _player.is_valid()
	var prize: int = RaceRewards.prize(_manager.config, _player, won)
	SaveManager.add_money(prize)
	_hud.show_results(ranking, is_record, prize)
	if ranking[0].is_valid():
		_views[0 if ranking[0] == _player else 1].celebrate()


func _rival_look(catalog: CustomizationCatalog, seed_value: int) -> MotoLook:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var look := MotoLook.new()
	look.paint_index = 0 if rng.randf() < 0.5 else rng.randi_range(1, catalog.paints.size() - 1)
	look.rim_index = rng.randi_range(0, catalog.rims.size() - 1)
	look.fairing_index = rng.randi_range(0, catalog.fairing_names.size() - 1)
	return look


func _hint(assists: AssistSettings) -> String:
	if assists.manual_clutch:
		return tr("HINT_PRO")
	return tr("HINT_EASY") if assists.launch_hold else tr("HINT_HARD")


# ───────────── Repetición ─────────────
## Graba 1,5 s de cuenta atrás, toda la carrera y 2,5 s tras la meta (un fotograma por cuadro).
func _record() -> void:
	match _manager.state:
		RaceManager.State.PREPARATION:
			return
		RaceManager.State.FINISHED, RaceManager.State.RESULTS:
			if _tail_frames <= 0:
				return
			_tail_frames -= 1
	var frame: Array = []
	for v in _views:
		var snap: Dictionary = {}
		for f in REPLAY_FIELDS:
			snap[f] = v.telemetry.get(f)
		frame.append([v.position.z, snap])
	var clock: float = _player.total_time() if _player.has_finished() else _manager.race_time - _manager.countdown.green_time
	frame[0][1]["clock"] = maxf(0.0, clock)
	_replay.append(frame)
	if _manager.state == RaceManager.State.COUNTDOWN and _replay.size() > 90:
		_replay.pop_front()


func _start_replay() -> void:
	if _replay.is_empty():
		return
	_replaying = true
	_replay_i = 0
	_hud.set_replay(true)
	_camera.follow(_views[0])
	_camera.set_tv(true)


func _play_replay(delta: float) -> void:
	if _replay_i >= _replay.size():
		_stop_replay()
		return
	var frame: Array = _replay[_replay_i]
	for i in _views.size():
		_views[i].play_snapshot(frame[i][0], frame[i][1], delta)
	_hud.replay_snap = frame[0][1]
	# Realización: alterna plano de TV y cámara de persecución cada 4 s.
	var tv: bool = (_replay_i / 240) % 2 == 0
	if tv != _camera.tv:
		_camera.first_person = false
		_camera.set_tv(tv)
	_replay_i += 1


func _stop_replay() -> void:
	_replaying = false
	_camera.set_tv(true)
	_hud.set_replay(false)
