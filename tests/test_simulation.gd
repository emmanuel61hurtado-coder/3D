extends SceneTree
## Pruebas headless: godot --headless --path . -s res://tests/test_simulation.gd

const MOTO_PATH: String = "res://data/motorcycles/rxq_street_125.tres"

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

	var sport: float = run_quarter(load("res://data/motorcycles/rxq_cafe_250.tres"))
	print("Sport 300 ET: %.3f s" % sport)
	check(sport < et - 3.0, "categoría superior más rápida")

	# Entorno: calor y humedad reducen densidad → menos potencia
	var temperate: TrackConditions = load("res://data/tracks/drag_strip.tres")
	var hot: TrackConditions = load("res://data/tracks/desert_sunset.tres")
	print("Densidad templado %.4f · calor %.4f" % [temperate.air_density(), hot.air_density()])
	check(absf(TrackConditions.new().air_density() - TrackConditions.REFERENCE_DENSITY) < 0.002, "densidad de referencia 25 °C ≈ 1.184")
	check(hot.air_density() < temperate.air_density(), "calor = aire menos denso")
	var std_conditions := TrackConditions.new()
	std_conditions.track_temp_c = base.tire_optimal_temp_c
	var cold := std_conditions.duplicate()
	cold.track_temp_c = -10.0
	check(cold.grip_factor(base) < std_conditions.grip_factor(base), "pista fría = menos agarre")

	# Moto potente de prueba: provoca patinaje y wheelie
	var beast: MotoData = load("res://data/motorcycles/rxq_cafe_250.tres").duplicate(true)
	beast.peak_torque_nm *= 4.0
	beast.clutch_capacity_nm *= 4.0
	var slick_track := TrackConditions.new()
	slick_track.surface_grip = 0.55
	var raw := launch_distance(beast, slick_track, AssistSettings.new())
	var tc_assist := AssistSettings.new()
	tc_assist.traction_control = true
	var with_tc := launch_distance(beast, slick_track, tc_assist)
	print("Patinaje: 2 s sin TC %.2f m · con TC %.2f m" % [raw, with_tc])
	check(with_tc > raw, "control de tracción evita la pérdida por patinaje")
	var grippy := TrackConditions.new()
	grippy.surface_grip = 1.6
	var aw_assist := AssistSettings.new()
	aw_assist.anti_wheelie = true
	var no_aw := launch_distance(beast, grippy, AssistSettings.new())
	var with_aw := launch_distance(beast, grippy, aw_assist)
	print("Wheelie: sin AW %.2f m · con AW %.2f m" % [no_aw, with_aw])
	check(with_aw > no_aw, "anti-wheelie evita la pérdida por wheelie")

	# Embrague manual: soltar a fondo a altas RPM mueve la moto; con maneta apretada no
	var manual := AssistSettings.new()
	manual.manual_clutch = true
	var msim := MotoSimulation.new(base, null, manual)
	var mi := DriverInput.new()
	mi.throttle = 1.0
	mi.clutch = 1.0
	for i in 120:
		msim.step(1.0 / 60.0, mi)
	check(msim.distance == 0.0 and msim.engine.rpm > 8000.0, "embrague apretado: revoluciona sin avanzar")
	mi.clutch = 0.0
	for i in 120:
		msim.step(1.0 / 60.0, mi)
	check(msim.distance > 1.0, "soltar embrague arranca")

	# Freno motor: sin gas en marcha decelera
	var csim := MotoSimulation.new(base)
	var ci := DriverInput.new()
	ci.throttle = 1.0
	for i in 600:
		ci.shift_up = csim.should_upshift(base.auto_shift_rpm)
		csim.step(1.0 / 60.0, ci)
	var v0: float = csim.speed
	ci.throttle = 0.0
	ci.shift_up = false
	for i in 60:
		csim.step(1.0 / 60.0, ci)
	check(csim.speed < v0, "freno motor y resistencias deceleran")
	var top: float = MotoSimulation.new(base).top_speed() * 3.6
	print("Vel. máx. teórica Street 125: %.0f km/h" % top)
	check(top > 100.0 and top < 140.0, "velocidad máxima coherente")

	print("FALLOS: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func launch_distance(moto: MotoData, track: TrackConditions, assists: AssistSettings) -> float:
	var sim := MotoSimulation.new(moto, track, assists)
	var input := DriverInput.new()
	input.throttle = 1.0
	for i in 120:
		sim.step(1.0 / 60.0, input)
	return sim.distance


func run_quarter(moto: MotoData) -> float:
	return QuarterMileEstimator.estimate(moto)["et"]


func check(ok: bool, label: String) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
