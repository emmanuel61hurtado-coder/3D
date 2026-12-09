class_name EngineAudio
extends AudioStreamPlayer3D
## Sonido de motor sintetizado (recurso propio): frecuencia de encendido según RPM y cilindros.
## La forma de onda se precalcula una vez como ciclo en bucle y la RPM se aplica con pitch_scale:
## mismo timbre que la síntesis muestra a muestra, sin coste de CPU por cuadro.

const MIX_RATE: int = 22050
const BASE_FREQ: float = 50.0        ## frecuencia del ciclo grabado (Hz)
const CYCLES: int = 4                ## ciclos por bucle (evita artefactos de un único periodo)
const STROKE_FACTOR: float = 0.5     ## 4 tiempos: una explosión por cilindro cada 2 vueltas
const IDLE_GAIN: float = 0.35
const NOISE_GAIN: float = 0.12
const LIMITER_GAIN: float = 0.4
const NOISE_SECONDS: float = 0.5

static var _tone: AudioStreamWAV
static var _noise: AudioStreamWAV

var _sim: MotoSimulation
var _noise_player: AudioStreamPlayer3D
var _base_db: float = 0.0


func attach(sim: MotoSimulation) -> void:
	_sim = sim
	_base_db = sim.data.sound_gain_db
	if _tone == null:
		_tone = _build_tone()
		_noise = _build_noise()
	stream = _tone
	bus = UserSettings.ENGINE_BUS
	volume_db = _base_db
	play()
	_noise_player = AudioStreamPlayer3D.new()
	_noise_player.stream = _noise
	_noise_player.volume_db = -80.0
	_noise_player.bus = UserSettings.ENGINE_BUS
	add_child(_noise_player)
	_noise_player.play()


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var freq: float = _sim.engine.rpm / 60.0 * _sim.data.sound_cylinders * STROKE_FACTOR
	pitch_scale = clampf(freq / BASE_FREQ, 0.05, 16.0)
	var load: float = lerpf(IDLE_GAIN, 1.0, _sim.throttle)
	if _sim.engine.limiter_active:
		load *= LIMITER_GAIN
	volume_db = _base_db + linear_to_db(load)
	var noise: float = NOISE_GAIN * _sim.throttle * load / IDLE_GAIN
	_noise_player.volume_db = _base_db + (linear_to_db(noise) if noise > 0.001 else -80.0)


static func _build_tone() -> AudioStreamWAV:
	var period: int = int(MIX_RATE / BASE_FREQ)
	var data := PackedByteArray()
	data.resize(period * CYCLES * 2)
	for i in period * CYCLES:
		var phase: float = float(i % period) / period
		var p: float = phase * TAU
		var s: float = sin(p) * 0.5 + sin(p * 2.0) * 0.25 + sin(p * 3.0) * 0.12 + (1.0 - phase * 2.0) * 0.18
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	return _wav(data, period * CYCLES)


static func _build_noise() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var count: int = int(MIX_RATE * NOISE_SECONDS)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(rng.randf_range(-1.0, 1.0) * 32000.0))
	return _wav(data, count)


static func _wav(data: PackedByteArray, frames: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav
