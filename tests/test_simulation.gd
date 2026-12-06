extends SceneTree
## Pruebas headless: godot --headless --path . -s res://tests/test_simulation.gd

const DT: float = 1.0 / 120.0
const QUARTER_MILE: float = 402.336
const MAX_TIME: float = 60.0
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
		sim.step(DT, input)
	check(sim.transmission.gear > 2, "sube marchas")
	check(sim.engine.rpm <= base.max_rpm, "rpm limitadas")

	print("FALLOS: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func run_quarter(moto: MotoData) -> float:
	var sim := MotoSimulation.new(moto)
	var input := DriverInput.new()
	input.throttle = 1.0
	var t: float = 0.0
	while t < MAX_TIME:
		input.shift_up = sim.should_upshift(moto.auto_shift_rpm)
		var prev: float = sim.distance
		sim.step(DT, input)
		t += DT
		if sim.distance >= QUARTER_MILE:
			return t - DT * (sim.distance - QUARTER_MILE) / (sim.distance - prev)
	return MAX_TIME


func check(ok: bool, label: String) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
