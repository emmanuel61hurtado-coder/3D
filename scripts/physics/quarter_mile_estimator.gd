class_name QuarterMileEstimator
extends RefCounted
## Tiempo teórico con conducción ideal. Lo usan el garaje (antes/después) y las pruebas.

const DT: float = 1.0 / 60.0
const DISTANCE_M: float = 402.336
const MAX_TIME_S: float = 60.0


static func estimate(moto: MotoData) -> Dictionary:
	var sim := MotoSimulation.new(moto)
	var input := DriverInput.new()
	input.throttle = 1.0
	var t: float = 0.0
	while t < MAX_TIME_S:
		input.shift_up = sim.should_upshift(moto.auto_shift_rpm)
		var prev: float = sim.distance
		sim.step(DT, input)
		t += DT
		if sim.distance >= DISTANCE_M:
			return {"et": t - DT * (sim.distance - DISTANCE_M) / (sim.distance - prev), "trap": sim.speed}
	return {"et": MAX_TIME_S, "trap": sim.speed}
