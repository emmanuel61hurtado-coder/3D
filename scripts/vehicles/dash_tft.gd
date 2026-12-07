class_name DashTFT
extends Control
## Pantalla TFT del cuadro de la moto (se dibuja en un SubViewport y se proyecta en el tablero 3D):
## barra de RPM segmentada con zona roja, luces de cambio, velocidad grande, marcha y odómetro parcial.

const SEGMENTS: int = 28

var max_rpm: float = 10000.0
var redline_rpm: float = 9000.0
var shift_rpm: float = 8500.0
var _speed: int = 0
var _rpm: float = 0.0
var _gear: int = 1
var _dist: float = 0.0
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font


func feed(speed_kmh: int, rpm: float, gear: int, dist_m: float) -> void:
	if speed_kmh == _speed and gear == _gear and absf(rpm - _rpm) < max_rpm * 0.01:
		return
	_speed = speed_kmh
	_rpm = rpm
	_gear = gear
	_dist = dist_m
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.025))
	# Barra de RPM.
	var seg_w: float = (w - 40.0) / SEGMENTS
	var lit: int = int(clampf(_rpm / max_rpm, 0.0, 1.0) * SEGMENTS)
	for i in SEGMENTS:
		var frac: float = float(i) / SEGMENTS
		var col: Color = Color(0.25, 0.8, 1.0) if frac * max_rpm < redline_rpm else Color(1.0, 0.15, 0.15)
		if i >= lit:
			col = col * Color(1, 1, 1, 0.15)
		var hh: float = 14.0 + frac * 26.0
		draw_rect(Rect2(20.0 + i * seg_w, 58.0 - hh, seg_w - 3.0, hh), col)
	# Luces de cambio.
	var flash: bool = _rpm >= shift_rpm
	for i in 5:
		draw_circle(Vector2(w * 0.5 - 60.0 + i * 30.0, 12.0), 6.0, Color(1.0, 0.1, 0.1) if flash else Color(0.25, 0.05, 0.05))
	# Velocidad y marcha.
	var s: String = str(_speed)
	var fs: int = 86
	var ts: Vector2 = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(_font, Vector2(w * 0.5 - ts.x * 0.5, h - 40.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_string(_font, Vector2(w * 0.5 + ts.x * 0.5 + 6.0, h - 44.0), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.75, 0.8))
	draw_rect(Rect2(w - 82.0, h - 112.0, 62.0, 78.0), Color(1.0, 0.5, 0.1), false, 3.0)
	draw_string(_font, Vector2(w - 70.0, h - 50.0), str(_gear), HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(1.0, 0.55, 0.15))
	draw_string(_font, Vector2(20.0, h - 14.0), "TRIP %.0f m" % _dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.65, 0.7))
	draw_string(_font, Vector2(w - 160.0, h - 14.0), "RPM %d" % roundi(_rpm), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.65, 0.7))
