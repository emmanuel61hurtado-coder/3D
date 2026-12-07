class_name UpgradeManager
extends RefCounted
## Construye la moto efectiva: copia del recurso base + modificadores de las piezas instaladas.


static func apply(base: MotoData, parts: Array[PartData]) -> MotoData:
	var moto: MotoData = base.duplicate(true)
	for part in parts:
		moto.peak_torque_nm *= part.torque_mult
		var rev_add: float = minf(part.rev_limit_add_rpm, moto.max_rpm - moto.limiter_hysteresis_rpm - moto.rev_limit_rpm)
		moto.rev_limit_rpm += rev_add
		moto.auto_shift_rpm += rev_add
		moto.mass_kg += part.mass_add_kg
		moto.tire_grip_coef *= part.grip_mult
		moto.drag_coef_area *= part.drag_mult
		moto.shift_time_s *= part.shift_time_mult
		moto.final_drive *= part.final_drive_mult
		moto.engine_friction_nm_per_krpm *= part.friction_mult
		moto.throttle_response_per_s *= part.throttle_response_mult
		moto.clutch_capacity_nm *= part.clutch_capacity_mult
		moto.brake_decel_mps2 *= part.brake_mult
		moto.tire_optimal_temp_c += part.tire_temp_add_c
	return moto
