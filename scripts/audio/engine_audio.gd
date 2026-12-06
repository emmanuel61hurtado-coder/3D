class_name EngineAudio
extends AudioStreamPlayer3D
## Sonido de motor sintetizado (recurso propio): frecuencia de encendido según RPM y cilindros.

const MIX_RATE: float = 22050.0
const BUFFER_S: float = 0.1
const STROKE_FACTOR: float = 0.5   ## 4 tiempos: una explosión por cilindro cada 2 vueltas
const IDLE_GAIN: float = 0.35
const NOISE_GAIN: float = 0.12
const LIMITER_GAIN: float = 0.4

var _sim: MotoSimulation
var _playback: AudioStreamGeneratorPlayback
var _phase: float = 0.0
var _rng := RandomNumberGenerator.new()


func attach(sim: MotoSimulation) -> void:
	_sim = sim
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = BUFFER_S
	stream = gen
	volume_db = sim.data.sound_gain_db
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	stop()
	_playback = null


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var freq: float = _sim.engine.rpm / 60.0 * _sim.data.sound_cylinders * STROKE_FACTOR
	var load: float = lerpf(IDLE_GAIN, 1.0, _sim.throttle)
	if _sim.engine.limiter_active:
		load *= LIMITER_GAIN
	var step: float = freq / MIX_RATE
	for i in _playback.get_frames_available():
		_phase = fmod(_phase + step, 1.0)
		var p: float = _phase * TAU
		var s: float = sin(p) * 0.5 + sin(p * 2.0) * 0.25 + sin(p * 3.0) * 0.12 + (1.0 - _phase * 2.0) * 0.18
		s = (s + _rng.randf_range(-1.0, 1.0) * NOISE_GAIN * _sim.throttle) * load
		_playback.push_frame(Vector2(s, s))
