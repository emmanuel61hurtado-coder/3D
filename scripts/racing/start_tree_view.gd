class_name StartTreeView
extends Node3D
## Semáforo de salida tipo pórtico (estilo F1): puente de acero de lado a lado de la pista con el panel
## de luces centrado sobre las calles. Columnas de focos con visera: en la cuenta atrás se encienden en
## rojo de una en una; en la verde se apagan los rojos y se enciende la fila verde; salida en falso:
## fila ámbar intermitente. Las luces son emisivas (el bloom las hace brillar) más una luz real suave.

const SPAN: float = TrackBuilder.ROAD_WIDTH + TrackBuilder.SHOULDER * 2.0 + 1.0
const BEAM_Y: float = 5.2
const LAMP_R: float = 0.17
const COL_GAP: float = 0.62
const ROW_GAP: float = 0.44
const ON_ENERGY: float = 6.0

var _reds: Array = []                  ## por columna: materiales de sus focos rojos
var _green: StandardMaterial3D
var _fault: StandardMaterial3D
var _glow: OmniLight3D
var _fault_on: bool = false
var _t: float = 0.0


func build(amber_count: int) -> void:
	var cols: int = maxi(amber_count, 5)
	var steel := _mat(Color(0.16, 0.17, 0.19), 0.8, 0.45)
	var black := _mat(Color(0.015, 0.015, 0.018), 0.1, 0.6)
	# Pilares y viga.
	for side in [-1.0, 1.0]:
		var x: float = side * SPAN * 0.5
		_box(Vector3(0.45, BEAM_Y + 0.5, 0.45), Vector3(x, (BEAM_Y + 0.5) * 0.5, 0), steel)
		_box(Vector3(0.9, 0.12, 0.9), Vector3(x, 0.06, 0), steel)
	_box(Vector3(SPAN + 0.45, 0.42, 0.5), Vector3(0, BEAM_Y + 0.3, 0), steel)
	_box(Vector3(SPAN + 0.45, 0.08, 0.6), Vector3(0, BEAM_Y + 0.55, 0), steel)
	# Diagonales del puente (celosía).
	var n: int = 10
	for i in n:
		var x0: float = -SPAN * 0.5 + SPAN * i / n
		var x1: float = x0 + SPAN / n
		_strut(Vector3(x0, BEAM_Y + 0.12, 0.26), Vector3(x1, BEAM_Y + 0.48, 0.26), steel)
	# Panel central.
	var panel_w: float = cols * COL_GAP + 0.3
	var panel_h: float = 3.0 * ROW_GAP + 0.4
	var panel := Node3D.new()
	panel.position = Vector3(0, BEAM_Y - panel_h * 0.5 + 0.1, 0.3)
	panel.rotation_degrees.x = -6.0                  # ligeramente hacia los pilotos
	add_child(panel)
	_box(Vector3(panel_w, panel_h, 0.28), Vector3.ZERO, black, panel)
	_box(Vector3(panel_w + 0.08, 0.06, 0.34), Vector3(0, panel_h * 0.5, 0), steel, panel)
	_box(Vector3(panel_w + 0.08, 0.06, 0.34), Vector3(0, -panel_h * 0.5, 0), steel, panel)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.5, 0.08), Vector3(side * panel_w * 0.35, panel_h * 0.5 + 0.25, -0.05), steel, panel)
	var x_start: float = -(cols - 1) * COL_GAP * 0.5
	_green = _lamp_mat(Color(0.1, 1.0, 0.3))
	_fault = _lamp_mat(Color(1.0, 0.55, 0.05))
	for c in cols:
		var red := _lamp_mat(Color(1.0, 0.05, 0.03))
		_reds.append(red)
		var x: float = x_start + c * COL_GAP
		_lamp(panel, Vector3(x, ROW_GAP * 1.5, 0.14), red, black)
		_lamp(panel, Vector3(x, ROW_GAP * 0.5, 0.14), red, black)
		_lamp(panel, Vector3(x, -ROW_GAP * 0.5, 0.14), _green, black)
		_lamp(panel, Vector3(x, -ROW_GAP * 1.5, 0.14), _fault, black)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, 0, 1.2)
	_glow.omni_range = 9.0
	_glow.light_energy = 0.0
	_glow.shadow_enabled = false
	panel.add_child(_glow)


func show_light(index: int, green_index: int) -> void:
	var lit_green: bool = index == green_index
	for i in _reds.size():
		# Con menos ámbares que columnas, cada paso enciende las columnas proporcionales.
		var on: bool = not lit_green and index >= 0 and i < ceili(float(index + 1) / float(green_index) * _reds.size())
		(_reds[i] as StandardMaterial3D).emission_energy_multiplier = ON_ENERGY if on else 0.0
	_green.emission_energy_multiplier = ON_ENERGY if lit_green else 0.0
	if lit_green:
		_glow.light_color = Color(0.2, 1.0, 0.4)
		_glow.light_energy = 1.5
	elif index >= 0 and index < green_index:
		_glow.light_color = Color(1.0, 0.1, 0.05)
		_glow.light_energy = 0.6 + 0.9 * float(index + 1) / float(green_index)
	else:
		_glow.light_energy = 0.0


func show_false_start() -> void:
	_fault_on = true
	_glow.light_color = Color(1.0, 0.55, 0.1)
	_glow.light_energy = 1.2


func _process(delta: float) -> void:
	if _fault_on:
		_t += delta
		_fault.emission_energy_multiplier = ON_ENERGY if fmod(_t, 0.5) < 0.28 else 0.0


func _lamp(parent: Node3D, pos: Vector3, mat: StandardMaterial3D, black: StandardMaterial3D) -> void:
	var lens := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = LAMP_R
	m.bottom_radius = LAMP_R
	m.height = 0.04
	m.radial_segments = 20
	lens.mesh = m
	lens.material_override = mat
	lens.position = pos
	lens.rotation_degrees.x = 90
	parent.add_child(lens)
	# Visera (medio tubo encima del foco).
	var hood := MeshInstance3D.new()
	var h := CylinderMesh.new()
	h.top_radius = LAMP_R + 0.025
	h.bottom_radius = LAMP_R + 0.025
	h.height = 0.16
	h.radial_segments = 20
	h.cap_top = false
	h.cap_bottom = false
	hood.mesh = h
	hood.material_override = black
	hood.position = pos + Vector3(0, 0, 0.08)
	hood.rotation_degrees.x = 90
	parent.add_child(hood)


func _lamp_mat(color: Color) -> StandardMaterial3D:
	var m := _mat(color.darkened(0.82), 0.0, 0.15)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _strut(a: Vector3, b: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.06, a.distance_to(b), 0.06)
	mi.mesh = m
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	add_child(mi)


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = self) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m
