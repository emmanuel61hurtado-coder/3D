class_name PartVisuals
extends Node3D
## Piezas del taller visibles sobre la moto (hijo de la vista). Cada pieza instalada —o la que se está
## comparando— añade su elemento 3D en su sitio real: escape, filtro, tapa de válvulas, ECU,
## quickshifter, pinzas y discos, franjas de neumático, llantas, muelle del amortiguador, piñón,
## tapa de embrague y alerones. Coordenadas en el espacio del chasis (origen = eje trasero, -Z delante).

var _body: Node3D
var _rear: Node3D
var _front: Node3D
var _wb: float
var _r: float
var _nodes: Dictionary = {}       ## id → Node3D
var _pulse: OmniLight3D
var _pulse_t: float = 0.0
var mirrors: Node3D        ## retrovisores de serie (se ocultan/cambian con piezas de retrovisor)


func setup(body: Node3D, rear: Node3D, front: Node3D, wheelbase: float, radius: float) -> void:
	_body = body
	_rear = rear
	_front = front
	_wb = wheelbase
	_r = radius
	_pulse = OmniLight3D.new()
	_pulse.light_color = Color(1.0, 0.55, 0.15)
	_pulse.omni_range = 1.2
	_pulse.light_energy = 0.0
	body.add_child(_pulse)


## Muestra exactamente las piezas de `ids` (instaladas + vista previa).
func show_parts(ids: Array[StringName]) -> void:
	for id in _nodes.keys():
		if not ids.has(id):
			(_nodes[id] as Node3D).queue_free()
			_nodes.erase(id)
	if mirrors:
		mirrors.visible = not (ids.has(&"mirrors_off") or ids.has(&"mirrors_race"))
	for id in ids:
		if not _nodes.has(id):
			var n: Node3D = _build(id)
			if n:
				_nodes[id] = n


## Destello sobre la zona de la pieza al instalarla o compararla.
func highlight(id: StringName) -> void:
	_pulse.position = anchor(id)
	_pulse_t = 1.0


func _process(delta: float) -> void:
	_pulse_t = maxf(_pulse_t - delta * 0.8, 0.0)
	_pulse.light_energy = 6.0 * _pulse_t * (0.6 + 0.4 * sin(_pulse_t * 25.0))


## Punto del chasis donde vive cada pieza (para luz y cámara).
func anchor(id: StringName) -> Vector3:
	match id:
		&"exhaust_sport", &"exhaust_race":
			return Vector3(0.2, 0.15, 0.05)
		&"brakes_race", &"tires_slick", &"tires_sport", &"wheels_light", &"fairing_aero":
			return Vector3(0.1, 0.05, -_wb)
		&"shock_adjustable", &"sprocket_short", &"chain_light":
			return Vector3(0.05, 0.15, -0.25)
		_:
			return Vector3(0.15, 0.15, -_wb * 0.5)


func _build(id: StringName) -> Node3D:
	var root := Node3D.new()
	var chrome := _m(Color(0.85, 0.86, 0.9), 0.12, 1.0)
	var carbon := _m(Color(0.04, 0.04, 0.045), 0.25, 0.4)
	var red := _m(Color(0.8, 0.05, 0.07), 0.3, 0.4)
	var gold := _m(Color(1.0, 0.72, 0.2), 0.2, 1.0)
	var titanium := _m(Color(0.45, 0.5, 0.8), 0.15, 1.0)
	var parent: Node3D = _body
	match id:
		&"exhaust_sport":
			_cyl(root, 0.055, 0.38, Vector3(0.2, 0.2, 0.08), Vector3(-75, 0, 0), chrome)
			_cyl(root, 0.035, 0.05, Vector3(0.2, 0.25, 0.28), Vector3(-75, 0, 0), carbon)
		&"exhaust_race":
			_cyl(root, 0.065, 0.42, Vector3(0.21, 0.22, 0.08), Vector3(-72, 0, 0), carbon)
			_cyl(root, 0.045, 0.08, Vector3(0.21, 0.29, 0.31), Vector3(-72, 0, 0), titanium)
			_cyl(root, 0.03, 0.5, Vector3(0.16, 0.0, -0.3), Vector3(-80, 0, 0), titanium)
		&"air_filter", &"throttle_body":
			var cone := _cyl(root, 0.055, 0.12, Vector3(-0.2, 0.2, -_wb * 0.5), Vector3(0, 0, 90), red)
			(cone.mesh as CylinderMesh).top_radius = 0.035
			if id == &"throttle_body":
				cone.position.x = 0.2
				cone.rotation_degrees.z = -90
				(cone.mesh as CylinderMesh).top_radius = 0.03
				cone.material_override = chrome
		&"pistons_hc", &"camshaft_race":
			_box(root, Vector3(0.24, 0.04, 0.18), Vector3(0, 0.33 if id == &"camshaft_race" else 0.3, -_wb * 0.55), red if id == &"camshaft_race" else gold)
		&"ecu_sport":
			_box(root, Vector3(0.12, 0.04, 0.16), Vector3(0.0, 0.42, -0.25), _m(Color(0.1, 0.35, 0.9), 0.4, 0.5))
		&"quickshifter":
			_cyl(root, 0.012, 0.18, Vector3(-0.2, -0.1, -_wb * 0.25), Vector3(90, 0, 0), _m(Color(1.0, 0.5, 0.1), 0.3, 0.8))
		&"clutch_heavy":
			_cyl(root, 0.09, 0.02, Vector3(0.18, 0.02, -_wb * 0.48), Vector3(0, 0, 90), gold)
		&"brakes_race":
			parent = _front
			for s in [-1.0, 1.0]:
				_cyl(root, _r * 0.72, 0.008, Vector3(s * 0.11, 0, 0), Vector3(0, 0, 90), chrome)
				_box(root, Vector3(0.035, 0.14, 0.08), Vector3(s * 0.125, _r * 0.5, 0.06), gold)
		&"tires_slick", &"tires_sport":
			var col: Color = Color(1.0, 0.85, 0.1) if id == &"tires_slick" else Color(0.9, 0.1, 0.1)
			for w in [_rear, _front]:
				for s in [-1.0, 1.0]:
					var ring := MeshInstance3D.new()
					var t := TorusMesh.new()
					t.inner_radius = _r * 0.8
					t.outer_radius = _r * 0.86
					ring.mesh = t
					ring.material_override = _m(col, 0.5, 0.0)
					ring.rotation_degrees.z = 90
					ring.position.x = s * 0.07
					w.add_child(ring)
					ring.set_meta(&"owned", root)
					root.tree_exiting.connect(ring.queue_free)
		&"wheels_light":
			for w in [_rear, _front]:
				var rim := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = _r * 0.62
				t.outer_radius = _r * 0.68
				rim.mesh = t
				rim.material_override = gold
				rim.rotation_degrees.z = 90
				w.add_child(rim)
				root.tree_exiting.connect(rim.queue_free)
		&"shock_adjustable":
			for i in 7:
				var coil := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.028
				t.outer_radius = 0.04
				coil.mesh = t
				coil.material_override = _m(Color(1.0, 0.8, 0.05), 0.3, 0.6)
				coil.position = Vector3(0, 0.12 + i * 0.03, -0.32 - i * 0.012)
				coil.rotation_degrees.x = 20
				root.add_child(coil)
		&"sprocket_short", &"chain_light":
			parent = _rear
			_cyl(root, _r * (0.42 if id == &"sprocket_short" else 0.38), 0.01, Vector3(-0.1, 0, 0), Vector3(0, 0, 90),
				gold if id == &"sprocket_short" else chrome)
		&"fairing_aero":
			for s in [-1.0, 1.0]:
				var wing := _box(root, Vector3(0.14, 0.015, 0.1), Vector3(s * 0.2, 0.45, -_wb * 0.85), carbon)
				wing.rotation_degrees = Vector3(-8, 0, s * -12)
		&"expansion_2t":
			_cyl(root, 0.06, 0.4, Vector3(0.05, -0.12, -_wb * 0.38), Vector3(-80, 0, 0), _m(Color(0.3, 0.29, 0.31), 0.8, 0.35))
			_cyl(root, 0.035, 0.28, Vector3(0.12, 0.12, -0.12), Vector3(-65, 0, 0), carbon)
		&"carb_big", &"carb_race":
			_cyl(root, 0.035 if id == &"carb_big" else 0.045, 0.09, Vector3(0.1, 0.22, -_wb * 0.45), Vector3(0, 0, 90), _m(Color(0.75, 0.6, 0.3), 0.8, 0.3))
			_cyl(root, 0.045, 0.06, Vector3(0.17, 0.22, -_wb * 0.45), Vector3(0, 0, 90), red)
		&"injectors_hf", &"injectors_race":
			_box(root, Vector3(0.22, 0.02, 0.02), Vector3(0, 0.33, -_wb * 0.48), _m(Color(0.1, 0.35, 0.95), 0.6, 0.3) if id == &"injectors_hf" else red)
		&"reeds_carbon", &"reeds_race":
			_box(root, Vector3(0.08, 0.06, 0.06), Vector3(0.0, 0.12, -_wb * 0.42), carbon)
		&"throttle_quick":
			_cyl(root, 0.02, 0.11, Vector3(0.28, 0.48, -_wb * 0.78), Vector3(0, 0, 90), red)
		&"bigbore_2", &"bigbore_4":
			_cyl(root, 0.075 if id == &"bigbore_2" else 0.085, 0.16, Vector3(0, 0.18, -_wb * 0.6), Vector3(-25, 0, 0), _m(Color(0.85, 0.15, 0.1), 0.6, 0.35) if id == &"bigbore_4" else gold)
		&"head_ported", &"head_race", &"cyl_2t_ported", &"valves_titanium":
			_box(root, Vector3(0.24, 0.05, 0.18), Vector3(0, 0.3, -_wb * 0.6), chrome if id != &"head_race" else red)
		&"shock_drag":
			for i in 5:
				var coil := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.03
				t.outer_radius = 0.045
				coil.mesh = t
				coil.material_override = red
				coil.position = Vector3(0, 0.1 + i * 0.03, -0.32 - i * 0.012)
				root.add_child(coil)
		&"tires_drag":
			var slick := MeshInstance3D.new()
			var tt := TorusMesh.new()
			tt.inner_radius = _r * 0.72
			tt.outer_radius = _r * 1.02
			slick.mesh = tt
			slick.material_override = _m(Color(0.03, 0.03, 0.03), 0.0, 0.95)
			slick.rotation_degrees.z = 90
			slick.scale = Vector3(1, 2.2, 1)
			_rear.add_child(slick)
			root.tree_exiting.connect(slick.queue_free)
		&"fork_cartridge":
			for s in [-1.0, 1.0]:
				_cyl(root, 0.03, 0.04, Vector3(s * 0.1, 0.62, -_wb * 0.8), Vector3.ZERO, gold)
		&"brake_pads", &"brake_master":
			_cyl(root, 0.022, 0.05, Vector3(0.2, 0.55, -_wb * 0.78), Vector3.ZERO, _m(Color(0.95, 0.95, 0.95, 0.7), 0.0, 0.2) if id == &"brake_master" else gold)
		&"chain_race":
			parent = _rear
			_cyl(root, _r * 0.4, 0.012, Vector3(-0.1, 0, 0), Vector3(0, 0, 90), gold)
		&"mirrors_race":
			for s in [-1.0, 1.0]:
				_box(root, Vector3(0.1, 0.035, 0.02), Vector3(s * 0.33, 0.6, -_wb * 0.72), carbon)
		&"mirrors_off":
			pass
		_:
			return null
	parent.add_child(root)
	return root


func _cyl(root: Node3D, r: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	root.add_child(mi)
	return mi


func _box(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi


static func _m(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m
