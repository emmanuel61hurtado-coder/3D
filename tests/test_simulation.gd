extends SceneTree
## Pruebas headless: godot --headless --path . -s res://tests/test_simulation.gd

const MOTO_PATH: String = "res://data/motorcycles/street_125.tres"

var _failures: int = 0


func _init() -> void:
	var base: MotoData = load(MOTO_PATH)
	var et: float = run_quarter(base)
	print("Street 125 ET: %.3f s" % et)
	check(et > 15.0 and et < 23.0, "ET creíble para Street 125")
	check(is_equal_approx(et, run_quarter(base)), "determinista")

	var stronger: MotoData = base.duplicate(true)
	stronger.peak_torque_nm *= 1.2
	check(run_quarter(stronger) < et, "más par = menos tiempo")
	var slick: MotoData = base.duplicate(true)
	slick.tire_grip_coef = 0.3
	check(run_quarter(slick) > et, "menos agarre = más tiempo")
	check(is_equal_approx(base.peak_torque_nm, 10.5), "recurso original intacto")

	var sim := MotoSimulation.new(base)
	var input := DriverInput.new()
	input.throttle = 1.0
	for i in 1200:
		input.shift_up = sim.should_upshift(base.auto_shift_rpm)
		sim.step(1.0 / 60.0, input)
	check(sim.transmission.gear > 2, "sube marchas")
	check(sim.engine.rpm <= base.max_rpm, "rpm limitadas")

	var sport: float = run_quarter(load("res://data/motorcycles/sport_300.tres"))
	print("Sport 300 ET: %.3f s" % sport)
	check(sport < et - 3.0, "categoría superior más rápida")

	print("FALLOS: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func run_quarter(moto: MotoData) -> float:
	return QuarterMileEstimator.estimate(moto)["et"]


func check(ok: bool, label: String) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
