class_name UpgradeManager
extends RefCounted
## Construye la moto efectiva: copia del recurso base + modificadores de las piezas instaladas.


static func apply(base: MotoData, parts: Array[PartData]) -> MotoData:
	var moto: MotoData = base.duplicate(true)
	for part in parts:
		moto.peak_torque_nm *= part.torque_mult * part.displacement_mult
		moto.displacement_cc = roundi(moto.displacement_cc * part.displacement_mult)
		if part.rpm_curve_shift != 0.0 and moto.torque_curve:
			moto.torque_curve = _shift_curve(moto.torque_curve, part.rpm_curve_shift)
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


## Levas/lumbreras: mueve los puntos interiores de la curva de par a lo largo del rango de rpm.
static func _shift_curve(src: Curve, shift: float) -> Curve:
	var c := Curve.new()
	for i in src.point_count:
		var pt: Vector2 = src.get_point_position(i)
		if pt.x > 0.0 and pt.x < 1.0:
			pt.x = clampf(pt.x + shift * pt.x * (1.0 - pt.x) * 2.0, 0.02, 0.98)
		c.add_point(pt)
	return c
