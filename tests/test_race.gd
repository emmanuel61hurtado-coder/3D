extends SceneTree
## Pruebas headless de carrera e IA: godot --headless --path . -s res://tests/test_race.gd

const DT: float = 1.0 / 60.0
const RUNS: int = 20

var _failures: int = 0
var _moto: MotoData = load("res://data/motorcycles/rxq_street_125.tres")
var _config: RaceConfig = load("res://data/races/quarter_mile.tres")


func _init() -> void:
	var a: Array[Racer] = race("champion", "champion", 7)
	var b: Array[Racer] = race("champion", "champion", 7)
	check(is_equal_approx(a[0].elapsed_time, b[0].elapsed_time), "carrera determinista")
	check(a[0].splits.size() == 2 and a[0].trap_speed > 0.0, "parciales y velocidad final")
	var avg := {}
	for id in ["rookie", "competitive", "champion"]:
		var total: float = 0.0
		for s in RUNS:
			var r: Racer = race(id, id, s)[0]
			total += r.total_time() if r.is_valid() else 0.0
		avg[id] = total / RUNS
		print("%s: media desde verde %.3f s" % [id, avg[id]])
	check(avg["rookie"] > avg["competitive"] and avg["competitive"] > avg["champion"], "perfiles ordenados")
	print("FALLOS: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func race(p1: String, p2: String, seed_value: int) -> Array[Racer]:
	var manager := RaceManager.new()
	var racers: Array[Racer] = []
	for id in [p1, p2]:
		var ai := OpponentAI.new(load("res://data/opponents/%s.tres" % id), seed_value * 31 + racers.size())
		racers.append(Racer.new(id, false, _moto, ai, _config))
	manager.setup(_config, racers, seed_value)
	manager.start()
	while manager.state != RaceManager.State.RESULTS:
		manager.advance(DT)
	manager.free()
	return racers


func check(ok: bool, label: String) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
