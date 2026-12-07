class_name QuarterMileEstimator
extends RefCounted
## Tiempo teórico con conducción ideal (embrague y cambios automáticos). Lo usan garaje, taller y pruebas.

const DT: float = 1.0 / 60.0
const DISTANCE_M: float = 402.336
const MAX_TIME_S: float = 60.0


static func estimate(moto: MotoData, track: TrackConditions = null, distance_m: float = DISTANCE_M) -> Dictionary:
	var sim := MotoSimulation.new(moto, track)
	var input := DriverInput.new()
	input.throttle = 1.0
	var t: float = 0.0
	while t < MAX_TIME_S:
		input.shift_up = sim.should_upshift(moto.auto_shift_rpm)
		var prev: float = sim.distance
		sim.step(DT, input)
		t += DT
		if sim.distance >= distance_m:
			return {"et": t - DT * (sim.distance - distance_m) / (sim.distance - prev), "trap": sim.speed}
	return {"et": MAX_TIME_S, "trap": sim.speed}
