class_name SpeedoGauge
extends Control
## Velocímetro analógico del HUD (estilo instrumento real): bisel, escala de velocidad con marcas
## mayores/menores, arco de RPM interior con zona roja, aguja con inercia (resorte) y lectura digital.

const START_DEG: float = 135.0
const SWEEP_DEG: float = 270.0
const KMH: float = 3.6

var max_kmh: float = 200.0
var max_rpm: float = 10000.0
var redline_rpm: float = 9000.0
var _speed: float = 0.0          ## km/h
var _rpm: float = 0.0
var _gear: int = 1
var _needle := Spring.new(140.0, 0.6)
var _font: Font


func setup(top_speed_kmh: float, rpm_max: float, redline: float) -> void:
	max_kmh = ceilf(top_speed_kmh * 1.1 / 20.0) * 20.0
	max_rpm = rpm_max
	redline_rpm = redline
	custom_minimum_size = Vector2(250, 250)
	_font = ThemeDB.fallback_font


func feed(speed_mps: float, rpm: float, gear: int, delta: float) -> void:
	_speed = speed_mps * KMH
	_rpm = rpm
	_gear = gear
	_needle.step(clampf(_speed / max_kmh, 0.0, 1.0), delta)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 4.0
	# Bisel metálico y esfera.
	draw_circle(c, r + 4.0, Color(0.55, 0.57, 0.6, 0.9))
	draw_circle(c, r + 1.0, Color(0.08, 0.085, 0.095, 0.95))
	draw_circle(c, r - 2.0, Color(0.02, 0.022, 0.028, 0.92))
	# Arco de RPM interior.
	var rr: float = r * 0.62
	var red_from: float = redline_rpm / max_rpm
	_arc(c, rr, 0.0, red_from, Color(1, 1, 1, 0.12), 7.0)
	_arc(c, rr, red_from, 1.0, Color(0.9, 0.1, 0.12, 0.55), 7.0)
	var f: float = clampf(_rpm / max_rpm, 0.0, 1.0)
	_arc(c, rr, 0.0, minf(f, red_from), Color(0.3, 0.75, 1.0), 7.0)
	if f > red_from:
		_arc(c, rr, red_from, f, Color(1.0, 0.15, 0.15), 7.0)
	# Escala de velocidad.
	var step_major: float = 20.0
	var n: int = int(max_kmh / step_major * 2.0)
	for i in n + 1:
		var v: float = i * step_major * 0.5
		var a: float = _angle(v / max_kmh)
		var dir := Vector2(cos(a), sin(a))
		var major: bool = i % 2 == 0
		draw_line(c + dir * (r - (14.0 if major else 8.0)), c + dir * (r - 3.0), Color(0.92, 0.93, 0.95), 2.5 if major else 1.2, true)
		if major:
			var txt: String = str(int(v))
			var fs: int = 15
			var ts: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(_font, c + dir * (r - 30.0) - Vector2(ts.x * 0.5, -fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.9, 0.9, 0.92))
	# Aguja.
	var na: float = _angle(_needle.value)
	var nd := Vector2(cos(na), sin(na))
	draw_line(c - nd * 12.0, c + nd * (r - 10.0), Color(0, 0, 0, 0.5), 6.0, true)
	draw_line(c - nd * 12.0, c + nd * (r - 12.0), Color(1.0, 0.2, 0.12), 3.5, true)
	draw_circle(c, 9.0, Color(0.12, 0.12, 0.14))
	draw_circle(c, 5.0, Color(0.6, 0.6, 0.65))
	# Lectura digital.
	_center_text(c + Vector2(0, r * 0.32), "%d" % roundi(_speed), 34, Color.WHITE)
	_center_text(c + Vector2(0, r * 0.32 + 18.0), "km/h", 12, Color(0.7, 0.72, 0.76))
	_center_text(c + Vector2(0, -r * 0.22), str(_gear), 24, Color(1.0, 0.5, 0.1))
	_center_text(c + Vector2(0, r * 0.78), "x1000 rpm  %.1f" % (_rpm / 1000.0), 11, Color(0.6, 0.75, 0.9))


func _angle(frac: float) -> float:
	return deg_to_rad(START_DEG + SWEEP_DEG * frac)


func _arc(c: Vector2, radius: float, a0: float, a1: float, col: Color, w: float) -> void:
	if a1 <= a0:
		return
	draw_arc(c, radius, _angle(a0), _angle(a1), maxi(4, int((a1 - a0) * 64.0)), col, w, true)


func _center_text(p: Vector2, txt: String, fs: int, col: Color) -> void:
	var ts: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(_font, p + Vector2(-ts.x * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
