class_name DynoChart
extends Control
## Banco de potencia: curvas de par (Nm) y potencia (CV) frente a rpm, de serie (gris) y preparada (roja),
## calculadas con la curva de par real de cada moto hasta su limitador.

var _stock: MotoData
var _tuned: MotoData
var _font: Font


func show_motos(stock: MotoData, tuned: MotoData) -> void:
	_stock = stock
	_tuned = tuned
	_font = ThemeDB.fallback_font
	queue_redraw()


static func torque_at(m: MotoData, rpm: float) -> float:
	return m.peak_torque_nm * m.torque_curve.sample(clampf(rpm / m.max_rpm, 0.0, 1.0))


static func hp_at(m: MotoData, rpm: float) -> float:
	return torque_at(m, rpm) * rpm * TAU / 60.0 / 1000.0 * 1.36


func _draw() -> void:
	if _stock == null:
		return
	var pad := Vector2(46, 18)
	var area := Rect2(pad, size - pad * 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.035, 0.9))
	var max_rpm: float = maxf(_stock.rev_limit_rpm, _tuned.rev_limit_rpm)
	var max_t: float = 0.0
	var max_p: float = 0.0
	for m in [_stock, _tuned]:
		for i in 61:
			var rpm: float = m.rev_limit_rpm * i / 60.0
			max_t = maxf(max_t, torque_at(m, rpm))
			max_p = maxf(max_p, hp_at(m, rpm))
	var top: float = maxf(max_t, max_p) * 1.15
	for k in 5:
		var y: float = area.end.y - area.size.y * k / 4.0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(1, 1, 1, 0.07))
		draw_string(_font, Vector2(4, y + 4), str(roundi(top * k / 4.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.62, 0.66))
	for k in 5:
		var x: float = area.position.x + area.size.x * k / 4.0
		draw_string(_font, Vector2(x - 14, size.y - 2), "%dk" % roundi(max_rpm * k / 4.0 / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.62, 0.66))
	for pair in [[_stock, Color(0.6, 0.62, 0.66, 0.8)], [_tuned, Color(1.0, 0.18, 0.2)]]:
		var m: MotoData = pair[0]
		var torque := PackedVector2Array()
		var power := PackedVector2Array()
		for i in 61:
			var rpm: float = maxf(m.idle_rpm, m.rev_limit_rpm * i / 60.0)
			var x: float = area.position.x + area.size.x * rpm / max_rpm
			torque.append(Vector2(x, area.end.y - area.size.y * torque_at(m, rpm) / top))
			power.append(Vector2(x, area.end.y - area.size.y * hp_at(m, rpm) / top))
		draw_polyline(torque, pair[1], 2.0, true)
		draw_polyline(power, (pair[1] as Color).lightened(0.3), 2.0, true)
	draw_string(_font, Vector2(area.position.x + 6, 14), "Nm (línea baja) · CV (línea alta) · gris = serie · rojo = preparada", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.77, 0.8))
