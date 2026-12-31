class_name CameraManager
extends Camera3D
## Cámara física de 1.ª/3.ª persona con mezcla suave entre ambas.
## 1.ª persona: va en los ojos del casco (hereda agachado e inercia del piloto) y añade vibración del
## motor (2T más aguda), rugosidad del asfalto, cabeceo por aceleración y tirón en cada cambio.
## 3.ª persona: retraso con resorte en el lanzamiento y la frenada. FOV que se abre con la velocidad.
## TV: cámaras fijas a pie de pista cada 70 m (alternando lados) que siguen a la moto con zoom óptico;
## se activa sola al cruzar la meta como plano de repetición en directo.

signal mode_changed(first_person: bool)

const BLEND_SPEED: float = 6.0
const FOV_FIRST: float = 70.0       ## vertical; ≈ 102° horizontal en 16:9 (campo visual real desde el casco)
const FOV_THIRD: float = 52.0
const FOV_SPEED_KICK: float = 7.0   ## grados extra a velocidad máxima
const FOV_SPEED_REF: float = 50.0   ## m/s
const LOOK_PER_MPS2: float = 0.006  ## rad de cabeceo de mirada por m/s²
const SHAKE_ENGINE: float = 0.0022  ## rad
const SHAKE_ROAD: float = 0.00005   ## rad por m/s
const LAG_PER_MPS2: float = 0.05    ## m de retraso de la cámara exterior por m/s²

var first_person: bool = true
var tv: bool = false
const TV_SPACING: float = 70.0
var _view: MotorcycleView
var _blend: float = 0.0
var _look := Spring.new(35.0, 0.7)
var _lag := Spring.new(18.0, 0.85)
var _noise := FastNoiseLite.new()


func follow(view: MotorcycleView) -> void:
	_view = view
	current = true
	_noise.frequency = 1.0
	_apply(0.0)


## Ciclo: 1.ª persona → 3.ª persona → TV → 1.ª persona.
func toggle() -> void:
	if tv:
		tv = false
		first_person = true
	elif first_person:
		first_person = false
	else:
		tv = true
	mode_changed.emit(first_person and not tv)


func set_tv(enabled: bool) -> void:
	tv = enabled
	mode_changed.emit(first_person and not tv)


func _process(delta: float) -> void:
	var target: float = 0.0 if first_person else 1.0
	_blend = move_toward(_blend, target, BLEND_SPEED * delta)
	_apply(delta)


func _apply(delta: float) -> void:
	if _view == null:
		return
	if tv:
		_apply_tv()
		return
	var t: float = smoothstep(0.0, 1.0, _blend)
	var tel: MotoTelemetry = _view.telemetry
	var look: float = _look.step(clampf(tel.accel * LOOK_PER_MPS2, -0.06, 0.08), delta)
	if tel.shift_event != 0:
		_look.kick(-0.35 * tel.shift_event)
	var lag: float = _lag.step(clampf(tel.accel * LAG_PER_MPS2, -0.6, 0.8), delta)
	var two_stroke: bool = tel.stroke == 2
	var engine_amp: float = SHAKE_ENGINE * tel.rpm_frac * (1.6 if two_stroke else 1.0)
	var road_amp: float = SHAKE_ROAD * tel.speed
	var tt: float = tel.time
	var hf: float = 40.0 if two_stroke else 26.0
	var shake := Vector3(
		_noise.get_noise_1d(tt * hf) * engine_amp + _noise.get_noise_1d(tt * 9.0 + 100.0) * road_amp,
		_noise.get_noise_1d(tt * hf + 200.0) * engine_amp * 0.5,
		_noise.get_noise_1d(tt * 7.0 + 300.0) * road_amp * 0.6) * (1.0 - t * 0.7)
	var fp: Transform3D = _view.first_person_anchor.global_transform
	fp.basis = fp.basis * Basis.from_euler(Vector3(look, 0, 0) + shake)
	var tp: Transform3D = _view.third_person_anchor.global_transform
	tp.origin += tp.basis.z * lag
	global_transform = fp.interpolate_with(tp, t)
	var kick: float = FOV_SPEED_KICK * clampf(tel.speed / FOV_SPEED_REF, 0.0, 1.0)
	fov = lerpf(FOV_FIRST, FOV_THIRD, t) + kick
	_view.set_first_person(_blend < 0.5)


func _apply_tv() -> void:
	var target: Vector3 = _view.third_person_anchor.get_parent().global_position + Vector3(0, 0.5, 0)
	var idx: float = floorf(-target.z / TV_SPACING)
	var side: float = 1.0 if int(idx) % 2 == 0 else -1.0
	var pos := Vector3(side * 7.5, 1.4, -(idx + 0.85) * TV_SPACING)
	look_at_from_position(pos, target)
	var dist: float = pos.distance_to(target)
	# Zoom óptico: encuadre de ~4 m de alto sin importar la distancia.
	fov = clampf(rad_to_deg(2.0 * atan(2.2 / maxf(dist, 0.1))), 9.0, 55.0)
	_view.set_first_person(false)
