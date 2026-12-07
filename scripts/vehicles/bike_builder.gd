class_name BikeBuilder
extends RefCounted
## Generador de motos detalladas por estilo y ficha real (cuando no hay modelo .glb).
## Proporciones a partir de MotoData: distancia entre ejes, radio de rueda, cilindrada, diámetro, nº de
## cilindros, 2T/4T, refrigeración. Carrocería con superficies lofted (secciones superelípticas suaves),
## chasis (perimetral, multitubular, cuna, monoviga), motor por arquitectura (mono, bicilíndrico en línea,
## tricilíndrico, tetracilíndrico, V2, 2T con cámara de expansión), escapes por estilo, horquilla
## invertida o convencional, llantas de palos o de radios, discos/tambor, luces y decoración por moto.
## Coordenadas del chasis: origen en el eje trasero, +Y arriba, −Z hacia delante, suelo en y = −r.

const S := MotoData.BodyStyle

## Decoración de serie por moto: [principal, secundario, chasis, llantas]
const LIVERY: Dictionary = {
	"cub_110": ["c41e24", "f1f1ee", "2a2b2e", "bfc3c8"],
	"raptor_125": ["eeeeef", "d0141b", "c9ccd1", "d0141b"],
	"mx_125": ["1a3fa6", "f4f4f4", "3a3d42", "2b2d31"],
	"duo_150": ["161719", "f2c40c", "2b2d31", "161719"],
	"scrambler_200": ["5b6b3c", "c8b48a", "1d1e20", "2b2d31"],
	"latigo_150": ["5fbf1f", "121314", "1d1e20", "121314"],
	"nervio_250": ["f06a0f", "1b1c1e", "f06a0f", "1b1c1e"],
	"garra_450": ["f2f2f2", "f26a10", "f26a10", "1b1c1e"],
	"sport_400": ["3fa535", "111214", "202124", "3fa535"],
	"cafe_500": ["b9bcc0", "1f3e8c", "1b1c1e", "2b2d31"],
	"clasica_350": ["5e1015", "c9a14a", "141414", "bfc3c8"],
	"trazo_700": ["eeeeee", "1b3d8f", "d1d4d8", "1b1c1e"],
	"tridente_900": ["3b3e43", "d11a22", "d11a22", "1b1c1e"],
	"super_600": ["1b3fa8", "ffffff", "9aa0a8", "1b3fa8"],
	"hiper_1000": ["c8102e", "ffffff", "1b1c1e", "1b1c1e"],
	"rayo_250": ["f2f2f2", "0d47a1", "9aa0a8", "f2f2f2"],
	"crucero_1200": ["0d0d0f", "8a1010", "0d0d0f", "c9ccd1"],
	"halcon_1300": ["5a0f16", "c0c3c8", "2b2d31", "1b1c1e"],
}

var root: Node3D            ## cuerpo (suspendido)
var pivot: Node3D           ## basculante / rueda trasera
var moto: MotoData
var r: float                ## radio rueda trasera
var rf: float               ## radio rueda delantera
var wb: float
var paint: StandardMaterial3D
var paint2: StandardMaterial3D
var frame_mat: StandardMaterial3D
var wheel_mat: StandardMaterial3D
var exhaust_mat: StandardMaterial3D
var chrome: StandardMaterial3D
var alu: StandardMaterial3D
var black: StandardMaterial3D
var rubber: StandardMaterial3D
var plastic: StandardMaterial3D
var seat_mat: StandardMaterial3D
var gold: StandardMaterial3D
var glass: StandardMaterial3D
var lamp: StandardMaterial3D
var tail_lamp: StandardMaterial3D
var wheels: Array[Node3D] = []
var bars: Vector3
var hips: Vector3
var grip_half: float = 0.3
var head: Vector3           ## parte alta de la pipa de dirección
var front: Vector3          ## eje delantero
var rake_dir: Vector3       ## eje de la horquilla (de la rueda hacia la pipa)
var swing_pivot: Vector3
var engine_c: Vector3
var seat_y: float
var mirrors: Node3D


func build(body: Node3D, swing: Node3D, data: MotoData) -> void:
	root = body
	pivot = swing
	moto = data
	r = data.wheel_radius_m
	wb = data.wheelbase_m
	var big_front: bool = data.body_style in [S.MX, S.ADVENTURE, S.SCRAMBLER] or data.category == &"clasica_350"
	rf = r * (1.1 if big_front else 1.0)
	if data.body_style == S.MX:
		rf = r * 1.08
	_materials()
	_geometry()
	_wheels()
	_fork()
	_frame()
	_swingarm()
	_engine()
	_exhaust()
	_bodywork()
	_controls()


# ───────────────────────────── materiales ─────────────────────────────
func _materials() -> void:
	var liv: Array = LIVERY.get(String(moto.category), ["8a8d92", "1b1c1e", "2b2d31", "1b1c1e"])
	paint = _paint(Color(liv[0]))
	paint2 = _paint(Color(liv[1]))
	frame_mat = _m(Color(liv[2]), 0.6, 0.35)
	wheel_mat = _m(Color(liv[3]), 0.5, 0.3)
	exhaust_mat = _m(Color(0.62, 0.63, 0.66), 0.95, 0.22)
	chrome = _m(Color(0.88, 0.89, 0.92), 1.0, 0.06)
	alu = _m(Color(0.7, 0.71, 0.74), 0.85, 0.32)
	black = _m(Color(0.035, 0.035, 0.04), 0.2, 0.45)
	rubber = _m(Color(0.03, 0.03, 0.032), 0.0, 0.88)
	plastic = _m(Color(0.06, 0.06, 0.065), 0.0, 0.55)
	seat_mat = _m(Color(0.05, 0.05, 0.055) if moto.body_style != S.SCRAMBLER else Color(0.45, 0.32, 0.2), 0.0, 0.7)
	gold = _m(Color(0.95, 0.68, 0.18), 0.9, 0.25)
	glass = _m(Color(0.25, 0.3, 0.35, 0.35), 0.0, 0.03)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lamp = _m(Color(1.0, 0.97, 0.88), 0.0, 0.1)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.96, 0.85)
	lamp.emission_energy_multiplier = 2.5
	tail_lamp = _m(Color(0.6, 0.02, 0.02), 0.0, 0.2)
	tail_lamp.emission_enabled = true
	tail_lamp.emission = Color(1.0, 0.05, 0.03)
	tail_lamp.emission_energy_multiplier = 1.5


func _paint(c: Color) -> StandardMaterial3D:
	var m := _m(c, 0.25, 0.32)
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.06
	return m


# ───────────────────────────── geometría base ─────────────────────────────
func _geometry() -> void:
	var st: int = moto.body_style
	var rake: float = {S.SPORT: 24.0, S.GP2T: 23.5, S.NAKED: 25.0, S.MOTARD: 27.0, S.MX: 27.0, S.CRUISER: 31.0,
		S.CUB: 27.0, S.CAFE: 26.0, S.ADVENTURE: 27.0, S.SCRAMBLER: 26.0}[st]
	var fork_len: float = {S.SPORT: 0.6, S.GP2T: 0.58, S.NAKED: 0.62, S.MOTARD: 0.8, S.MX: 0.86, S.CRUISER: 0.74,
		S.CUB: 0.56, S.CAFE: 0.62, S.ADVENTURE: 0.78, S.SCRAMBLER: 0.66}[st]
	var seat_h: float = {S.SPORT: 0.82, S.GP2T: 0.8, S.NAKED: 0.8, S.MOTARD: 0.9, S.MX: 0.96, S.CRUISER: 0.68,
		S.CUB: 0.76, S.CAFE: 0.79, S.ADVENTURE: 0.86, S.SCRAMBLER: 0.8}[st]
	front = Vector3(0, rf - r, -wb)
	rake_dir = Vector3(0, cos(deg_to_rad(rake)), sin(deg_to_rad(rake)))
	head = front + rake_dir * fork_len
	seat_y = seat_h - r
	swing_pivot = Vector3(0, 0.12 if st != S.CRUISER else 0.06, -wb * 0.4 if st != S.MX else -wb * 0.42)
	var eng_y: float = -r + (0.36 if st in [S.MX, S.MOTARD, S.ADVENTURE] else 0.3)
	engine_c = Vector3(0, eng_y, -wb * 0.56)
	if st == S.CUB:
		engine_c = Vector3(0, -r + 0.26, -wb * 0.42)
	hips = Vector3(0, seat_y + 0.06, -wb * 0.2 if st != S.CRUISER else -wb * 0.12)


# ───────────────────────────── ruedas ─────────────────────────────
func _wheels() -> void:
	var st: int = moto.body_style
	var wire: bool = st in [S.MX, S.CUB, S.SCRAMBLER, S.ADVENTURE] or moto.category == &"clasica_350"
	var rear_w: float = {S.SPORT: 0.18, S.GP2T: 0.15, S.NAKED: 0.16, S.MOTARD: 0.16, S.MX: 0.1, S.CRUISER: 0.18,
		S.CUB: 0.08, S.CAFE: 0.15, S.ADVENTURE: 0.15, S.SCRAMBLER: 0.12}[st]
	if moto.displacement_cc >= 800 and st in [S.SPORT, S.NAKED]:
		rear_w = 0.19
	if moto.displacement_cc <= 160 and st in [S.SPORT, S.NAKED, S.GP2T]:
		rear_w = 0.13
	var front_w: float = clampf(rear_w * 0.7, 0.07, 0.12)
	for i in 2:
		var w := Node3D.new()
		var rad: float = r if i == 0 else rf
		var width: float = rear_w if i == 0 else front_w
		w.position = Vector3.ZERO if i == 0 else front
		(pivot if i == 0 else root).add_child(w)
		wheels.append(w)
		var profile: float = width * (0.62 if st in [S.SPORT, S.GP2T, S.NAKED] else 0.8)
		var tire := TorusMesh.new()
		tire.inner_radius = rad - profile
		tire.outer_radius = rad
		tire.rings = 48
		tire.ring_segments = 16
		var t := _mi(w, tire, rubber, Vector3.ZERO, Vector3(0, 0, 90))
		t.scale = Vector3(1.0, width / profile, 1.0)
		var rim_r: float = rad - profile * 0.95
		var hoop := TorusMesh.new()
		hoop.inner_radius = rim_r - 0.018
		hoop.outer_radius = rim_r
		hoop.rings = 40
		_mi(w, hoop, alu if wire else wheel_mat, Vector3.ZERO, Vector3(0, 0, 90)).scale = Vector3(1.0, width * 0.75 / 0.018, 1.0)
		_cyl(w, 0.05, width * 0.6, Vector3.ZERO, Vector3(0, 0, 90), alu)
		if wire:
			for k in 32:
				var a: float = TAU * k / 32.0
				var side: float = 1.0 if k % 2 == 0 else -1.0
				var hub_pt := Vector3(side * 0.04, sin(a + 0.2) * 0.045, cos(a + 0.2) * 0.045)
				var rim_pt := Vector3(side * 0.012, sin(a) * (rim_r - 0.012), cos(a) * (rim_r - 0.012))
				_tube(w, hub_pt, rim_pt, 0.0022, chrome)
		else:
			var spokes: int = 3 if st in [S.SPORT, S.GP2T] and moto.displacement_cc < 700 else (5 if st != S.CRUISER else 10)
			if moto.displacement_cc >= 900:
				spokes = 5
			for k in spokes:
				var a: float = TAU * k / spokes
				for split in ([-0.09, 0.09] if spokes == 5 or spokes == 3 else [0.0]):
					var tip := Vector3(0, sin(a + split) * (rim_r - 0.01), cos(a + split) * (rim_r - 0.01))
					_tube(w, Vector3.ZERO, tip, 0.012 if spokes <= 5 else 0.007, wheel_mat)
		# Frenos: discos (2 delante en motos grandes/deportivas) o tambor
		var drum: bool = st == S.CUB or (st == S.CRUISER and false)
		if drum:
			_cyl(w, 0.07, 0.07, Vector3.ZERO, Vector3(0, 0, 90), alu)
		else:
			var dr: float = rad * (0.55 if i == 1 else 0.42)
			var sides: Array = [0.07] if i == 0 else ([-0.08, 0.08] if moto.displacement_cc >= 250 and st != S.MX else [-0.08])
			for x in sides:
				var disc := TorusMesh.new()
				disc.inner_radius = dr * 0.72
				disc.outer_radius = dr
				disc.rings = 40
				_mi(w, disc, _m(Color(0.6, 0.61, 0.63), 0.9, 0.35), Vector3(x, 0, 0), Vector3(0, 0, 90)).scale = Vector3(1, 0.12, 1)
				_cyl(w, dr * 0.55, 0.004, Vector3(x, 0, 0), Vector3(0, 0, 90), gold if st in [S.SPORT, S.GP2T] else alu)
				var caliper_parent: Node3D = root if i == 1 else pivot
				var c_pos: Vector3 = w.position + Vector3(x + signf(x) * 0.015, dr * 0.55, dr * 0.55)
				if i == 0:
					c_pos = Vector3(x + 0.015, dr * 0.7, -dr * 0.45)
				var cal := _box(caliper_parent, Vector3(0.035, 0.11 if i == 1 else 0.07, 0.06), c_pos, gold if st in [S.SPORT, S.GP2T, S.NAKED] and moto.displacement_cc > 300 else _m(Color(0.75, 0.05, 0.06), 0.4, 0.4))
				cal.rotation.x = -0.75 if i == 1 else 0.6


# ───────────────────────────── horquilla y dirección ─────────────────────────────
func _fork() -> void:
	var st: int = moto.body_style
	var inverted: bool = st in [S.SPORT, S.GP2T, S.MX, S.MOTARD] or moto.displacement_cc >= 600
	var spread: float = 0.1 if st != S.CRUISER else 0.12
	var top: Vector3 = head + rake_dir * 0.04
	var lower_clamp: Vector3 = head - rake_dir * 0.14
	for x in [-spread, spread]:
		var axle := front + Vector3(x, 0, 0)
		var split: Vector3 = axle + rake_dir * ((head - front).length() * 0.5)
		if inverted:
			_tube(root, axle, split, 0.022, alu)                     # barras finas abajo
			_tube(root, split - rake_dir * 0.04, top + Vector3(x, 0, 0), 0.03, gold if st in [S.SPORT, S.GP2T] else black)
		else:
			_tube(root, split, top + Vector3(x, 0, 0), 0.02, chrome)  # barras cromadas arriba
			_tube(root, axle, split + rake_dir * 0.03, 0.028, alu if st != S.CRUISER else chrome)
		_cyl(root, 0.03, 0.05, axle, Vector3(0, 0, 90), alu)
	for p in [top, lower_clamp]:
		var clamp := _box(root, Vector3(spread * 2.0 + 0.07, 0.03, 0.07), p, alu)
		clamp.rotation.x = -acos(rake_dir.y) if rake_dir.z > 0 else 0.0
	# Guardabarros delantero
	if st == S.MX or st == S.ADVENTURE:
		var fz: float = lower_clamp.z - 0.05
		_loft(root, [[fz + 0.2, lower_clamp.y - 0.06, 0.07, 0.015], [fz - 0.05, lower_clamp.y - 0.03, 0.08, 0.02],
			[fz - 0.35, lower_clamp.y + 0.02, 0.06, 0.012]], paint2 if st == S.MX else paint, 3.0)
	elif st == S.CRUISER:
		_arc_fender(root, front, rf + 0.05, 0.14, -0.5, 2.3, paint)
	else:
		_arc_fender(root, front, rf + 0.025, 0.11 if st != S.CUB else 0.1, -0.2, 1.7, paint if st in [S.CUB, S.CAFE, S.SCRAMBLER] else plastic)


# ───────────────────────────── chasis ─────────────────────────────
func _frame() -> void:
	var st: int = moto.body_style
	var steer_low: Vector3 = head - rake_dir * 0.16
	var sp: Vector3 = swing_pivot
	if st in [S.SPORT, S.GP2T]:
		# Perimetral de aluminio: dos vigas anchas de la pipa al eje del basculante.
		for x in [-1.0, 1.0]:
			var mid := Vector3(x * 0.17, engine_c.y + 0.27, engine_c.z + 0.05)
			_beam_flat(root, head + Vector3(x * 0.05, -0.05, 0.02), mid, 0.07, 0.025, frame_mat)
			_beam_flat(root, mid, sp + Vector3(x * 0.13, 0.08, 0.0), 0.08, 0.025, frame_mat)
			_box(root, Vector3(0.03, 0.2, 0.12), sp + Vector3(x * 0.13, 0.02, 0.0), frame_mat)
		_tube(root, Vector3(-0.08, seat_y - 0.05, sp.z), Vector3(-0.07, seat_y + 0.02, 0.15), 0.012, frame_mat)
		_tube(root, Vector3(0.08, seat_y - 0.05, sp.z), Vector3(0.07, seat_y + 0.02, 0.15), 0.012, frame_mat)
	elif st == S.CUB:
		# Monoviga (underbone) bajo la plataforma.
		_tube(root, steer_low, Vector3(0, engine_c.y + 0.2, engine_c.z - 0.05), 0.04, frame_mat)
		_tube(root, Vector3(0, engine_c.y + 0.2, engine_c.z - 0.05), Vector3(0, seat_y - 0.1, -0.15), 0.035, frame_mat)
		_tube(root, Vector3(0, seat_y - 0.1, -0.15), Vector3(0, seat_y - 0.05, 0.2), 0.025, frame_mat)
	elif st in [S.NAKED, S.ADVENTURE] and moto.cylinders >= 2 or moto.category == &"garra_450":
		# Multitubular (trellis): celosía de tubos finos.
		for x in [-1.0, 1.0]:
			var upper: Array[Vector3] = [head + Vector3(x * 0.04, -0.02, 0.02), Vector3(x * 0.13, seat_y - 0.07, engine_c.z + 0.05),
				Vector3(x * 0.14, seat_y - 0.1, sp.z - 0.02), Vector3(x * 0.1, seat_y - 0.02, 0.1)]
			var lower: Array[Vector3] = [steer_low + Vector3(x * 0.05, 0, 0), Vector3(x * 0.14, engine_c.y + 0.12, engine_c.z + 0.02),
				sp + Vector3(x * 0.13, 0.05, 0)]
			for k in upper.size() - 1:
				_tube(root, upper[k], upper[k + 1], 0.014, frame_mat)
			for k in lower.size() - 1:
				_tube(root, lower[k], lower[k + 1], 0.014, frame_mat)
			for k in 3:
				_tube(root, upper[mini(k, upper.size() - 1)], lower[mini(k + 1, lower.size() - 1)], 0.011, frame_mat)
	else:
		# Cuna (simple o doble): tubo superior, bajantes por delante del motor y bajo el cárter.
		var downs: Array = [-0.07, 0.07] if st in [S.CRUISER, S.CAFE, S.SCRAMBLER, S.NAKED] else [0.0]
		_tube(root, head + Vector3(0, -0.02, 0.02), Vector3(0, seat_y - 0.06, sp.z + 0.05), 0.022, frame_mat)
		for x in downs:
			var under_front := Vector3(x, engine_c.y - 0.17, engine_c.z - 0.2)
			var under_back := Vector3(x, engine_c.y - 0.17, sp.z - 0.06)
			_tube(root, steer_low + Vector3(x, 0, 0), under_front, 0.02, frame_mat)
			_tube(root, under_front, under_back, 0.02, frame_mat)
			_tube(root, under_back, sp + Vector3(signf(x + 0.0001) * 0.1, 0.05, 0), 0.02, frame_mat)
		for x in [-0.09, 0.09]:
			_tube(root, Vector3(x, seat_y - 0.06, sp.z + 0.05), Vector3(x * 0.8, seat_y - 0.02, 0.18), 0.014, frame_mat)
			_tube(root, sp + Vector3(x, 0.05, 0), Vector3(x * 0.8, seat_y - 0.05, -0.05), 0.013, frame_mat)


# ───────────────────────────── basculante y amortiguación ─────────────────────────────
func _swingarm() -> void:
	var st: int = moto.body_style
	var twin_shock: bool = st in [S.CRUISER, S.CUB, S.SCRAMBLER] or moto.category in [&"clasica_350", &"cafe_500"]
	var arm_mat: StandardMaterial3D = alu if st in [S.SPORT, S.GP2T, S.MX, S.MOTARD, S.ADVENTURE] or moto.displacement_cc >= 400 else frame_mat
	var sp_local: Vector3 = swing_pivot - Vector3.ZERO
	for x in [-0.09, 0.09]:
		if st in [S.SPORT, S.GP2T] and moto.displacement_cc >= 400:
			_beam_flat(pivot, Vector3(x, 0, 0), sp_local + Vector3(x * 1.2, 0, 0), 0.075, 0.03, arm_mat)
		else:
			_tube(pivot, Vector3(x, 0, 0), sp_local + Vector3(x * 1.1, 0, 0), 0.024, arm_mat)
	_tube(pivot, sp_local + Vector3(-0.11, 0, 0), sp_local + Vector3(0.11, 0, 0), 0.025, arm_mat)
	# Cadena / correa y corona
	var sprocket_r: float = 0.05 * float(moto.rear_sprocket) / 40.0 + 0.04
	_cyl(pivot, sprocket_r, 0.008, Vector3(-0.1, 0, 0), Vector3(0, 0, 90), alu)
	var chain_mat: StandardMaterial3D = _m(Color(0.25, 0.25, 0.27), 0.8, 0.5) if moto.chain != "Correa" else rubber
	var fsp := Vector3(-0.1, swing_pivot.y + 0.02, swing_pivot.z - 0.05)
	_tube(pivot, Vector3(-0.1, sprocket_r, 0), fsp + Vector3(0, 0.035, 0), 0.006, chain_mat)
	_tube(pivot, Vector3(-0.1, -sprocket_r, 0), fsp - Vector3(0, 0.035, 0), 0.006, chain_mat)
	# Amortiguadores
	var spring := _m(Color(0.85, 0.1, 0.1) if st in [S.SPORT, S.GP2T, S.MOTARD] else (Color(1, 0.75, 0.05) if st in [S.MX, S.ADVENTURE] else Color(0.15, 0.15, 0.16)), 0.6, 0.3)
	if twin_shock:
		for x in [-0.12, 0.12]:
			var a := Vector3(x, 0.03, -0.04)
			var b := Vector3(x * 0.9, seat_y - 0.08, -0.12)
			_tube(root, a, b, 0.018, chrome)
			_coil(root, a.lerp(b, 0.2), b.lerp(a, 0.25), 0.028, 8, spring)
	else:
		var a := Vector3(0, swing_pivot.y + 0.03, swing_pivot.z + 0.12)
		var b := Vector3(0, seat_y - 0.1, swing_pivot.z + 0.05)
		_tube(root, a, b, 0.02, alu)
		_coil(root, a.lerp(b, 0.25), b.lerp(a, 0.2), 0.035, 7, spring)


# ───────────────────────────── motor ─────────────────────────────
func _engine() -> void:
	var st: int = moto.body_style
	var n: int = maxi(moto.cylinders, 1)
	var bore: float = moto.bore_mm / 1000.0 if moto.bore_mm > 0.0 else 0.06
	var air: bool = moto.cooling.begins_with("Aire")
	var two_t: bool = moto.engine_stroke == 2
	var case_w: float = clampf(0.16 + n * bore * 1.15, 0.22, 0.5)
	var e: Vector3 = engine_c
	var case_mat: StandardMaterial3D = black if st in [S.SPORT, S.GP2T, S.NAKED, S.MX, S.MOTARD, S.ADVENTURE] else alu
	if st == S.CRUISER or moto.category in [&"clasica_350", &"cafe_500", &"scrambler_200", &"cub_110"]:
		case_mat = alu
	# Cárter (loft redondeado) + tapas laterales de embrague y alternador
	_loft(root, [[e.z + 0.2, e.y - 0.02, case_w * 0.5, 0.12], [e.z, e.y, case_w * 0.5, 0.15], [e.z - 0.2, e.y - 0.03, case_w * 0.48, 0.12]], case_mat, 4.0)
	_cyl(root, 0.1, 0.03, e + Vector3(case_w * 0.5 + 0.01, 0.0, 0.03), Vector3(0, 0, 90), alu)
	_cyl(root, 0.085, 0.03, e + Vector3(-case_w * 0.5 - 0.01, 0.0, -0.04), Vector3(0, 0, 90), alu)
	# Cilindros por arquitectura
	if st == S.CUB:
		_cylinder(e + Vector3(0, 0.05, -0.15), Vector3(0, 0.2, -1).normalized(), bore, 0.12, true, two_t)
	elif moto.engine_layout.contains("V") and n == 2:
		for ang in [-24.0, 24.0]:
			var d := Vector3(0, cos(deg_to_rad(ang)), sin(deg_to_rad(ang)))
			_cylinder(e + Vector3(0, 0.12, sin(deg_to_rad(ang)) * 0.06), d, bore, 0.2 if st == S.CRUISER else 0.15, air, two_t)
	else:
		var tilt: float = {S.SPORT: 32.0, S.GP2T: 28.0, S.NAKED: 22.0, S.CAFE: 12.0, S.ADVENTURE: 18.0}.get(st, 10.0)
		var d := Vector3(0, cos(deg_to_rad(tilt)), -sin(deg_to_rad(tilt)))
		for k in n:
			var x: float = (k - (n - 1) * 0.5) * bore * 1.2
			_cylinder(e + Vector3(x, 0.12, -0.04), d, bore, 0.14 if n > 1 else 0.16, air, two_t, k == 0, n)
	# Radiador (refrigeración líquida)
	if not air:
		var rad_c := Vector3(0, e.y + 0.22, e.z - 0.27)
		if st in [S.MX, S.MOTARD]:
			for x in [-0.14, 0.14]:
				_box(root, Vector3(0.04, 0.2, 0.17), Vector3(x, rad_c.y + 0.05, rad_c.z + 0.05), black).rotation.y = x * 2.0
		else:
			var rad := _box(root, Vector3(case_w + 0.12, 0.26 if n > 1 else 0.18, 0.04), rad_c, black)
			rad.rotation.x = deg_to_rad(-15)
			_box(root, Vector3(case_w + 0.08, 0.22 if n > 1 else 0.14, 0.01), rad_c + Vector3(0, 0, -0.025), _m(Color(0.18, 0.18, 0.19), 0.7, 0.6)).rotation.x = deg_to_rad(-15)
	# Carburador o cuerpo de inyección + filtro
	var intake := Vector3(0, e.y + 0.24, e.z + 0.12)
	if moto.induction == MotoData.Induction.CARBURETOR:
		_cyl(root, 0.03, 0.07, intake + Vector3(0.05, 0, 0), Vector3(0, 0, 90), alu)
		_cyl(root, 0.022, 0.06, intake + Vector3(0.05, 0.05, 0), Vector3.ZERO, alu)


func _cylinder(base: Vector3, dir: Vector3, bore: float, height: float, air: bool, two_t: bool, first: bool = true, count: int = 1) -> void:
	var rad: float = bore * 0.62 + 0.012
	var top: Vector3 = base + dir * height
	var cyl_mat: StandardMaterial3D = alu if air or moto.body_style in [S.CRUISER, S.CAFE] else black
	_tube(root, base, top, rad, cyl_mat)
	if air:
		for k in 8:
			var p: Vector3 = base.lerp(top, (k + 0.5) / 8.0)
			var fin := _cyl(root, rad * 1.55, 0.006, p, Vector3.ZERO, alu)
			fin.basis = _align(dir)
	# Culata y tapa de válvulas (pintada en 4T de serie de calle)
	var head_mat: StandardMaterial3D = alu if air else black
	var h := _box(root, Vector3(rad * 2.3, 0.06, rad * 2.2), top + dir * 0.03, head_mat)
	h.basis = _align(dir) * Basis.from_scale(Vector3.ONE)
	if not two_t:
		var cover_mat: StandardMaterial3D = paint2 if moto.body_style in [S.NAKED, S.SPORT] and moto.cylinders >= 3 else (chrome if moto.body_style == S.CRUISER else black)
		var cv := _box(root, Vector3(rad * 2.2 if count == 1 else rad * 2.3, 0.04, rad * 1.8), top + dir * 0.075, cover_mat)
		cv.basis = _align(dir)
	else:
		_cyl(root, 0.008, 0.03, top + dir * 0.08, Vector3.ZERO, alu)   # bujía


# ───────────────────────────── escapes ─────────────────────────────
func _exhaust() -> void:
	var st: int = moto.body_style
	var e: Vector3 = engine_c
	var n: int = maxi(moto.cylinders, 1)
	var port := Vector3(0, e.y + 0.18, e.z - 0.18)
	if moto.engine_stroke == 2:
		# Cámara de expansión (vientre ancho) + silenciador
		var chambers: Array = [0.0] if n == 1 else [-0.1, 0.1]
		for x in chambers:
			var path: Array[Vector3]
			if st == S.MX:
				path = [port + Vector3(x, 0, 0), Vector3(0.05, e.y + 0.05, e.z - 0.28), Vector3(0.14, e.y + 0.15, e.z - 0.05), Vector3(0.16, seat_y - 0.12, -0.25)]
			else:
				path = [port + Vector3(x, 0, 0), Vector3(x, e.y - 0.16, e.z - 0.15), Vector3(x * 1.2, e.y - 0.18, swing_pivot.z), Vector3(x * 1.2 + 0.06 * signf(x + 0.001), seat_y - 0.14, -0.08)]
			var radii: Array[float] = [0.022, 0.06, 0.04, 0.02]
			_pipe(path, radii, exhaust_mat if st != S.MX else _m(Color(0.25, 0.24, 0.26), 0.8, 0.4))
			var end: Vector3 = path[path.size() - 1]
			var sil_dir: Vector3 = Vector3(0, 0.25, 1).normalized()
			_tube(root, end, end + sil_dir * 0.3, 0.035, _m(Color(0.1, 0.1, 0.11), 0.4, 0.3) if st == S.GP2T else alu)
		return
	match st:
		S.SPORT, S.GP2T:
			var collector := Vector3(0.0, e.y - 0.17, e.z + 0.05)
			for k in n:
				var x: float = (k - (n - 1) * 0.5) * 0.05
				_pipe([port + Vector3(x, 0, 0), Vector3(x, e.y - 0.12, e.z - 0.22), collector], [0.016, 0.018, 0.022], exhaust_mat)
			var can_a := Vector3(0.14, e.y - 0.1, swing_pivot.z + 0.02)
			_pipe([collector, Vector3(0.1, e.y - 0.15, swing_pivot.z - 0.08), can_a], [0.025, 0.027, 0.03], exhaust_mat)
			var can := _tube(root, can_a, can_a + Vector3(0.03, 0.12, 0.32), 0.055, _m(Color(0.12, 0.12, 0.13), 0.6, 0.25))
			_cyl(root, 0.03, 0.04, can_a + Vector3(0.03, 0.12, 0.32) + Vector3(0, 0.015, 0.03), Vector3(-70, 0, 0), alu)
		S.CRUISER:
			for k in 2:
				var y_off: float = -0.03 * k
				_pipe([port + Vector3(0.06, 0.05 * k, 0.1 * k), Vector3(0.14, e.y - 0.08 + y_off, e.z + 0.05), Vector3(0.15, e.y - 0.1 + y_off, 0.0), Vector3(0.15, e.y - 0.06 + y_off, 0.3)], [0.026, 0.03, 0.04, 0.045], chrome)
		S.CAFE, S.SCRAMBLER:
			var high: bool = st == S.SCRAMBLER
			for x in ([0.13] if n == 1 else [-0.13, 0.13]):
				var end := Vector3(x, (seat_y - 0.2) if high else (e.y - 0.05), 0.15)
				_pipe([port + Vector3(x * 0.4, 0, 0), Vector3(x, e.y - 0.05, e.z - 0.1), Vector3(x, (seat_y - 0.25) if high else (e.y - 0.1), -0.25)], [0.022, 0.024, 0.026], chrome)
				_tube(root, Vector3(x, (seat_y - 0.25) if high else (e.y - 0.1), -0.25), end, 0.045, chrome if not high else black)
		S.CUB:
			_pipe([port + Vector3(0.0, -0.1, 0.05), Vector3(0.08, e.y - 0.12, e.z), Vector3(0.12, e.y - 0.08, 0.1)], [0.018, 0.022, 0.03], chrome)
			_tube(root, Vector3(0.12, e.y - 0.08, -0.1), Vector3(0.13, e.y - 0.04, 0.22), 0.045, chrome)
		S.ADVENTURE, S.MOTARD:
			_pipe([port, Vector3(0.1, e.y - 0.05, e.z - 0.05), Vector3(0.15, seat_y - 0.25, -0.25)], [0.022, 0.026, 0.028], exhaust_mat)
			_tube(root, Vector3(0.15, seat_y - 0.25, -0.25), Vector3(0.16, seat_y - 0.1, 0.12), 0.05, alu)
		_:
			# Naked: colector bajo el motor y silenciador corto lateral
			for k in n:
				var x: float = (k - (n - 1) * 0.5) * 0.05
				_pipe([port + Vector3(x, 0, 0), Vector3(x, e.y - 0.14, e.z - 0.1), Vector3(0.05, e.y - 0.18, e.z + 0.12)], [0.016, 0.018, 0.022], exhaust_mat)
			_pipe([Vector3(0.05, e.y - 0.18, e.z + 0.12), Vector3(0.13, e.y - 0.12, swing_pivot.z)], [0.024, 0.028], exhaust_mat)
			_tube(root, Vector3(0.13, e.y - 0.12, swing_pivot.z), Vector3(0.15, e.y - 0.02, swing_pivot.z + 0.25), 0.05, _m(Color(0.12, 0.12, 0.13), 0.6, 0.25))


# ───────────────────────────── carrocería ─────────────────────────────
func _bodywork() -> void:
	var st: int = moto.body_style
	var tank_front: float = head.z + 0.1
	var tank_back: float = hips.z - 0.12
	var tank_top: float = seat_y + (0.03 if st != S.CRUISER else 0.07)   ## centro del depósito
	match st:
		S.SPORT, S.GP2T:
			_loft(root, [[tank_front, tank_top - 0.06, 0.13, 0.06], [lerpf(tank_front, tank_back, 0.4), tank_top, 0.18, 0.1],
				[tank_back, tank_top - 0.05, 0.14, 0.08]], paint, 2.6)
			# Carenado frontal (morro, faros) y laterales hasta el quilla
			var nose: float = head.z - 0.36
			_loft(root, [[nose, head.y - 0.12, 0.08, 0.06], [head.z - 0.22, head.y - 0.1, 0.18, 0.15], [head.z - 0.02, head.y - 0.12, 0.22, 0.2],
				[head.z + 0.1, head.y - 0.2, 0.21, 0.16]], paint, 2.4)
			# Carenado lateral envolvente: concha continua del morro a la quilla que tapa el motor.
			var hw: float = 0.15 + moto.cylinders * 0.012
			_loft(root, [[head.z - 0.12, head.y - 0.2, hw * 0.85, 0.13], [head.z + 0.08, engine_c.y + 0.2, hw, 0.2],
				[engine_c.z, engine_c.y + 0.08, hw, 0.21], [engine_c.z + 0.18, engine_c.y + 0.06, hw * 0.9, 0.17],
				[engine_c.z + 0.3, engine_c.y + 0.12, hw * 0.6, 0.1]], paint2, 3.2)
			# Entrada de aire y rejilla lateral
			for x in [-1.0, 1.0]:
				_box(root, Vector3(0.01, 0.07, 0.16), Vector3(x * (hw + 0.002), engine_c.y + 0.16, engine_c.z - 0.08), black)
			_loft(root, [[engine_c.z - 0.15, engine_c.y - 0.16, 0.12, 0.04], [engine_c.z + 0.15, engine_c.y - 0.17, 0.1, 0.03]], paint, 3.0)
			for x in [-0.06, 0.06]:
				_loft(root, [[nose - 0.005, head.y - 0.12, 0.035, 0.022], [nose + 0.06, head.y - 0.1, 0.04, 0.025]], lamp, 2.0, x)
			var screen := _loft(root, [[head.z - 0.22, head.y - 0.01, 0.12, 0.012], [head.z - 0.02, head.y + 0.12, 0.13, 0.008], [head.z + 0.06, head.y + 0.13, 0.1, 0.006]], glass, 2.0)
			screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_seat_and_tail(true)
		S.NAKED:
			_loft(root, [[tank_front, tank_top - 0.05, 0.14, 0.07], [lerpf(tank_front, tank_back, 0.45), tank_top + 0.01, 0.17, 0.1],
				[tank_back, tank_top - 0.06, 0.12, 0.08]], paint, 2.4)
			for x in [-1.0, 1.0]:
				_loft(root, [[tank_front - 0.04, tank_top - 0.14, 0.02, 0.08], [tank_front + 0.18, tank_top - 0.12, 0.02, 0.07]], paint2, 3.0, x * 0.17)
			_headlight_block(head + Vector3(0, -0.05, -0.17), moto.displacement_cc >= 600)
			_seat_and_tail(true)
		S.MOTARD, S.MX:
			_loft(root, [[head.z + 0.05, seat_y + 0.02, 0.1, 0.06], [hips.z - 0.05, seat_y + 0.04, 0.1, 0.06]], paint, 3.0)
			for x in [-1.0, 1.0]:
				_loft(root, [[head.z + 0.02, seat_y - 0.05, 0.015, 0.12], [head.z + 0.3, seat_y - 0.12, 0.015, 0.1]], paint2, 3.0, x * 0.16)
				_loft(root, [[-0.4, seat_y - 0.08, 0.015, 0.1], [0.0, seat_y - 0.02, 0.015, 0.08]], paint2 if st == S.MX else paint, 3.0, x * 0.13)
			_box(root, Vector3(0.2, 0.18, 0.02), head + Vector3(0, -0.08, -0.08), paint2 if st == S.MX else _m(Color(0.95, 0.95, 0.95), 0.0, 0.4)).rotation.x = deg_to_rad(-20)
			_loft(root, [[hips.z - 0.35, seat_y + 0.04, 0.1, 0.035], [0.05, seat_y + 0.06, 0.09, 0.035], [0.15, seat_y + 0.07, 0.06, 0.03]], seat_mat, 3.0)
			_loft(root, [[0.0, seat_y - 0.02, 0.09, 0.015], [0.35, seat_y + 0.12, 0.08, 0.012]], paint if st == S.MX else paint2, 3.0)
			if st == S.MOTARD:
				_headlight_block(head + Vector3(0, -0.05, -0.12), false)
		S.CRUISER:
			_loft(root, [[tank_front, tank_top - 0.06, 0.12, 0.08], [lerpf(tank_front, tank_back, 0.4), tank_top, 0.17, 0.11],
				[tank_back, tank_top - 0.08, 0.11, 0.07]], paint, 2.2)
			_loft(root, [[hips.z - 0.2, seat_y - 0.02, 0.17, 0.05], [hips.z + 0.05, seat_y + 0.02, 0.2, 0.06], [hips.z + 0.18, seat_y + 0.08, 0.12, 0.05]], seat_mat, 2.6)
			_arc_fender(root, Vector3.ZERO, r + 0.06, 0.2, 0.2, 2.4, paint)
			var hl: Vector3 = head + Vector3(0, -0.1, -0.2)
			_cyl(root, 0.1, 0.12, hl, Vector3(90, 0, 0), chrome)
			_cyl(root, 0.085, 0.01, hl + Vector3(0, 0, -0.065), Vector3(90, 0, 0), lamp)
			_cyl(root, 0.03, 0.18, Vector3(0, seat_y - 0.18, engine_c.z + 0.02), Vector3(0, 0, 90), alu)
			_box(root, Vector3(0.1, 0.03, 0.03), Vector3(0, seat_y + 0.0, 0.46), tail_lamp)
		S.CUB:
			# Escudo de piernas + cubierta trasera + plataforma
			_loft(root, [[head.z + 0.05, head.y - 0.1, 0.17, 0.05], [head.z + 0.12, seat_y - 0.2, 0.22, 0.05], [head.z + 0.18, engine_c.y + 0.05, 0.18, 0.04]], paint2, 2.4)
			_loft(root, [[hips.z - 0.25, seat_y - 0.1, 0.12, 0.12], [hips.z, seat_y - 0.05, 0.16, 0.14], [0.25, seat_y - 0.05, 0.12, 0.1]], paint, 2.6)
			_loft(root, [[hips.z - 0.28, seat_y + 0.02, 0.13, 0.04], [0.12, seat_y + 0.04, 0.13, 0.045]], seat_mat, 3.0)
			_box(root, Vector3(0.22, 0.015, 0.3), Vector3(0, seat_y + 0.02, 0.32), alu)
			var hl: Vector3 = head + Vector3(0, 0.05, -0.08)
			_loft(root, [[hl.z - 0.1, hl.y, 0.1, 0.06], [hl.z + 0.06, hl.y + 0.01, 0.12, 0.07]], paint2, 2.2)
			_cyl(root, 0.05, 0.01, hl + Vector3(0, 0, -0.105), Vector3(90, 0, 0), lamp)
			_box(root, Vector3(0.09, 0.03, 0.02), Vector3(0, seat_y - 0.02, 0.46), tail_lamp)
		S.CAFE:
			_loft(root, [[tank_front, tank_top - 0.07, 0.12, 0.07], [lerpf(tank_front, tank_back, 0.5), tank_top - 0.01, 0.15, 0.09],
				[tank_back, tank_top - 0.06, 0.12, 0.07]], paint, 2.2)
			_loft(root, [[tank_front + 0.04, tank_top + 0.075, 0.02, 0.005], [tank_back - 0.04, tank_top + 0.07, 0.02, 0.005]], paint2, 2.0)
			_round_headlight(head + Vector3(0, -0.12, -0.16), 0.085)
			_loft(root, [[hips.z - 0.2, seat_y, 0.12, 0.035], [hips.z + 0.1, seat_y + 0.01, 0.12, 0.035]], seat_mat, 3.0)
			_loft(root, [[hips.z + 0.1, seat_y + 0.03, 0.12, 0.06], [hips.z + 0.3, seat_y + 0.04, 0.08, 0.05]], paint, 2.5)
			_box(root, Vector3(0.09, 0.03, 0.02), Vector3(0, seat_y, hips.z + 0.32), tail_lamp)
			_arc_fender(root, Vector3.ZERO, r + 0.04, 0.12, 0.6, 1.3, paint)
		S.ADVENTURE:
			_loft(root, [[tank_front - 0.02, tank_top - 0.04, 0.16, 0.09], [lerpf(tank_front, tank_back, 0.4), tank_top + 0.02, 0.21, 0.12],
				[tank_back, tank_top - 0.06, 0.14, 0.08]], paint, 2.2)
			for x in [-1.0, 1.0]:
				_loft(root, [[tank_front - 0.06, tank_top - 0.18, 0.02, 0.12], [tank_front + 0.25, tank_top - 0.15, 0.02, 0.1]], paint2, 3.0, x * 0.21)
			_loft(root, [[head.z - 0.25, head.y - 0.05, 0.1, 0.07], [head.z + 0.05, head.y - 0.03, 0.17, 0.12]], paint, 2.4)
			_loft(root, [[head.z - 0.2, head.y + 0.05, 0.13, 0.01], [head.z - 0.05, head.y + 0.32, 0.14, 0.008]], glass, 2.0)
			_loft(root, [[head.z - 0.26, head.y - 0.06, 0.05, 0.03], [head.z - 0.2, head.y - 0.06, 0.06, 0.035]], lamp, 2.0)
			_seat_and_tail(false)
			_box(root, Vector3(0.28, 0.015, 0.3), Vector3(0, seat_y + 0.05, 0.38), black)
			_box(root, Vector3(case_w_guess(), 0.02, 0.4), Vector3(0, engine_c.y - 0.19, engine_c.z), alu)
		S.SCRAMBLER:
			_loft(root, [[tank_front, tank_top - 0.07, 0.12, 0.07], [lerpf(tank_front, tank_back, 0.45), tank_top - 0.01, 0.15, 0.09],
				[tank_back, tank_top - 0.07, 0.11, 0.07]], paint, 2.3)
			_round_headlight(head + Vector3(0, -0.1, -0.15), 0.08)
			_loft(root, [[hips.z - 0.22, seat_y + 0.01, 0.12, 0.035], [hips.z + 0.3, seat_y + 0.02, 0.11, 0.035]], seat_mat, 3.5)
			_arc_fender(root, Vector3.ZERO, r + 0.04, 0.11, 0.5, 1.4, black)
			_box(root, Vector3(0.09, 0.03, 0.02), Vector3(0, seat_y - 0.04, hips.z + 0.42), tail_lamp)
			for x in [-0.12, 0.12]:
				_box(root, Vector3(0.015, 0.12, 0.16), Vector3(x, seat_y - 0.1, -0.12), paint2)


func case_w_guess() -> float:
	return clampf(0.16 + moto.cylinders * 0.08, 0.22, 0.5)


func _seat_and_tail(sporty: bool) -> void:
	var tail_end: float = 0.32 if sporty else 0.38
	var rise: float = 0.12 if sporty else 0.05
	_loft(root, [[hips.z - 0.22, seat_y - 0.005, 0.12, 0.03], [hips.z + 0.05, seat_y + 0.01, 0.13, 0.035], [hips.z + 0.15, seat_y + 0.03, 0.1, 0.03]], seat_mat, 3.0)
	_loft(root, [[hips.z + 0.0, seat_y - 0.04, 0.13, 0.05], [hips.z + 0.25, seat_y + rise * 0.6, 0.11, 0.06], [tail_end, seat_y + rise, 0.05, 0.035]], paint, 2.4)
	_loft(root, [[tail_end - 0.01, seat_y + rise - 0.005, 0.045, 0.012], [tail_end + 0.01, seat_y + rise - 0.005, 0.04, 0.01]], tail_lamp, 2.0)
	# Portamatrículas
	_tube(root, Vector3(0, seat_y + rise * 0.3, tail_end - 0.05), Vector3(0, seat_y - 0.18, tail_end + 0.05), 0.008, black)
	_box(root, Vector3(0.15, 0.1, 0.004), Vector3(0, seat_y - 0.2, tail_end + 0.07), _m(Color(0.9, 0.9, 0.9), 0.0, 0.5)).rotation.x = -0.3


func _headlight_block(p: Vector3, twin: bool) -> void:
	_loft(root, [[p.z - 0.05, p.y, 0.09, 0.07], [p.z + 0.07, p.y + 0.01, 0.1, 0.08]], black, 3.0)
	if twin:
		for x in [-0.035, 0.035]:
			_cyl(root, 0.028, 0.01, p + Vector3(x, 0.0, -0.055), Vector3(90, 0, 0), lamp)
	else:
		_cyl(root, 0.055, 0.01, p + Vector3(0, 0, -0.055), Vector3(90, 0, 0), lamp)


func _round_headlight(p: Vector3, rad: float) -> void:
	_cyl(root, rad, 0.1, p, Vector3(90, 0, 0), chrome)
	_cyl(root, rad * 0.88, 0.01, p + Vector3(0, 0, -0.052), Vector3(90, 0, 0), lamp)
	for x in [-1.0, 1.0]:
		_tube(root, p + Vector3(x * rad, 0, 0.02), head + Vector3(x * 0.1, -0.12, 0), 0.008, chrome)


# ───────────────────────────── mandos ─────────────────────────────
func _controls() -> void:
	var st: int = moto.body_style
	var clip_ons: bool = st in [S.SPORT, S.GP2T, S.CAFE]
	if clip_ons:
		bars = head + Vector3(0, -0.04, 0.06)
		grip_half = 0.3
		for x in [-1.0, 1.0]:
			_tube(root, bars + Vector3(x * 0.08, 0.0, 0.0), bars + Vector3(x * grip_half, -0.03, 0.06), 0.012, black)
	else:
		var rise: float = {S.CRUISER: 0.14, S.MX: 0.1, S.MOTARD: 0.09, S.ADVENTURE: 0.1, S.SCRAMBLER: 0.09, S.CUB: 0.06}.get(st, 0.06)
		bars = head + Vector3(0, rise, 0.08 if st != S.CRUISER else 0.2)
		grip_half = {S.CRUISER: 0.4, S.MX: 0.4, S.MOTARD: 0.39, S.ADVENTURE: 0.4, S.CUB: 0.3}.get(st, 0.36)
		_tube(root, head + Vector3(0, 0.04, 0), bars, 0.014, alu)
		for x in [-1.0, 1.0]:
			_tube(root, bars, bars + Vector3(x * grip_half, 0.02, 0.05 if st != S.CRUISER else 0.15), 0.011, black if st != S.CRUISER else chrome)
	for x in [-1.0, 1.0]:
		var g: Vector3 = bars + Vector3(x * (grip_half - 0.05), 0.0, 0.05)
		_cyl(root, 0.017, 0.11, g, Vector3(0, 0, 90), rubber)
		_tube(root, g + Vector3(-x * 0.05, 0.01, -0.02), g + Vector3(x * 0.03, 0.0, -0.08), 0.005, alu)   # manetas
	# Retrovisores
	mirrors = Node3D.new()
	root.add_child(mirrors)
	if st in [S.SPORT, S.GP2T]:
		for x in [-1.0, 1.0]:
			var m: Vector3 = head + Vector3(x * 0.25, 0.02, -0.12)
			_tube(mirrors, m + Vector3(-x * 0.08, -0.02, 0.0), m, 0.008, black)
			_loft(mirrors, [[m.z - 0.03, m.y, 0.07, 0.035], [m.z + 0.02, m.y, 0.065, 0.032]], paint, 2.5, m.x)
	elif st != S.MX:
		for x in [-1.0, 1.0]:
			var base: Vector3 = bars + Vector3(x * (grip_half - 0.1), 0.0, 0.02)
			var m: Vector3 = base + Vector3(x * 0.08, 0.15, -0.04)
			_tube(mirrors, base, m, 0.006, chrome if st in [S.CRUISER, S.CAFE, S.SCRAMBLER] else black)
			var h := _cyl(mirrors, 0.055, 0.025, m, Vector3(90, 0, 0), chrome if st in [S.CRUISER, S.CAFE, S.SCRAMBLER] else black)
			h.scale = Vector3(1.3, 1, 0.85)
	# Estriberas
	for x in [-1.0, 1.0]:
		var peg := Vector3(x * 0.16, -r + (0.32 if st != S.CRUISER else 0.25), -wb * (0.2 if st != S.CRUISER else 0.5))
		_cyl(root, 0.012, 0.09, peg, Vector3(0, 0, 90), alu)


# ───────────────────────────── utilidades de malla ─────────────────────────────
## Superficie lofted: secciones [z, y_centro, semiancho, semialto]; exponente n de la superelipse.
func _loft(parent: Node3D, sections: Array, mat: Material, n: float, x_offset: float = 0.0) -> MeshInstance3D:
	var seg: int = 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for s in sections:
		var ring: Array[Vector3] = []
		for k in seg:
			var a: float = TAU * k / seg
			var c: float = cos(a)
			var sn: float = sin(a)
			var x: float = s[2] * signf(c) * pow(absf(c), 2.0 / n)
			var y: float = s[1] + s[3] * signf(sn) * pow(absf(sn), 2.0 / n)
			ring.append(Vector3(x + x_offset, y, s[0]))
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var a0: Vector3 = rings[i][k]
			var a1: Vector3 = rings[i][(k + 1) % seg]
			var b0: Vector3 = rings[i + 1][k]
			var b1: Vector3 = rings[i + 1][(k + 1) % seg]
			st.add_vertex(a0); st.add_vertex(b0); st.add_vertex(a1)
			st.add_vertex(a1); st.add_vertex(b0); st.add_vertex(b1)
	for end in [0, rings.size() - 1]:
		var ring: Array = rings[end]
		var c := Vector3.ZERO
		for v in ring:
			c += v
		c /= ring.size()
		for k in seg:
			if end == 0:
				st.add_vertex(c); st.add_vertex(ring[k]); st.add_vertex(ring[(k + 1) % seg])
			else:
				st.add_vertex(c); st.add_vertex(ring[(k + 1) % seg]); st.add_vertex(ring[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _pipe(points: Array[Vector3], radii: Array[float], mat: Material) -> void:
	for i in points.size() - 1:
		_tube(root, points[i], points[i + 1], (radii[i] + radii[i + 1]) * 0.5, mat)
		if i > 0:
			_sphere(root, points[i], radii[i], mat)


func _coil(parent: Node3D, a: Vector3, b: Vector3, rad: float, turns: int, mat: Material) -> void:
	var d: Vector3 = (b - a)
	for k in turns:
		var t := TorusMesh.new()
		t.inner_radius = rad * 0.75
		t.outer_radius = rad
		t.rings = 16
		t.ring_segments = 6
		var mi := _mi(parent, t, mat, a + d * (k + 0.5) / turns, Vector3.ZERO)
		mi.basis = _align(d.normalized())


func _arc_fender(parent: Node3D, center: Vector3, rad: float, width: float, a0: float, a1: float, mat: Material) -> void:
	var steps: int = 10
	for k in steps:
		var t0: float = lerpf(a0, a1, float(k) / steps)
		var t1: float = lerpf(a0, a1, float(k + 1) / steps)
		var p0: Vector3 = center + Vector3(0, sin(t0) * rad, -cos(t0) * rad)
		var p1: Vector3 = center + Vector3(0, sin(t1) * rad, -cos(t1) * rad)
		var mid: Vector3 = (p0 + p1) * 0.5
		var b := _box(parent, Vector3(width, 0.006, p0.distance_to(p1) + 0.01), mid, mat)
		b.basis = Basis.looking_at((p1 - p0).normalized(), (mid - center).normalized())


func _beam_flat(parent: Node3D, a: Vector3, b: Vector3, h: float, w: float, mat: Material) -> MeshInstance3D:
	var mi := _box(parent, Vector3(w, h, a.distance_to(b)), (a + b) * 0.5, mat)
	mi.basis = Basis.looking_at((b - a).normalized(), Vector3.UP)
	return mi


func _tube(parent: Node3D, a: Vector3, b: Vector3, rad: float, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rad
	c.bottom_radius = rad
	c.height = maxf(a.distance_to(b), 0.001)
	c.radial_segments = 14
	c.rings = 1
	var mi := _mi(parent, c, mat, (a + b) * 0.5, Vector3.ZERO)
	mi.basis = _align((b - a).normalized())
	return mi


func _align(dir: Vector3) -> Basis:
	if dir.length() < 0.0001:
		return Basis()
	var y: Vector3 = dir.normalized()
	var ref: Vector3 = Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x: Vector3 = y.cross(ref).normalized()
	return Basis(x, y, x.cross(y))


func _cyl(parent: Node3D, rad: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rad
	c.bottom_radius = rad
	c.height = h
	c.radial_segments = 24
	c.rings = 1
	return _mi(parent, c, mat, pos, rot)


func _sphere(parent: Node3D, pos: Vector3, rad: float, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = rad
	s.height = rad * 2.0
	s.radial_segments = 12
	s.rings = 6
	return _mi(parent, s, mat, pos, Vector3.ZERO)


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mi(parent, b, mat, pos, Vector3.ZERO)


func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _m(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m
