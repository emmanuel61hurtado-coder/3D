class_name WorkshopRoom
extends RefCounted
## Taller mecánico sobre la sala del garaje: banco de trabajo, panel perforado de herramientas, moto a
## medio armar en caballete (sin rueda delantera, motor desmontado sobre soporte), neumático suelto,
## cuadros enmarcados de las pistas y del piloto, y vitrina de trofeos: un trofeo por cada moto con
## récord guardado, con placa que muestra el tiempo real.

const WALL_Z: float = -GarageRoom.D * 0.5 + 0.12
const COVERS: PackedStringArray = ["drag_strip", "urban_night", "desert_sunset", "airfield"]


static func build(root: Node3D, motos: Array[MotoData], current: MotoData) -> void:
	GarageRoom.build(root)
	_workbench(root)
	_pegboard(root)
	_frames(root)
	_trophies(root, motos)
	_project_bike(root, motos, current)


static func _workbench(root: Node3D) -> void:
	var wood := _mat(Color(0.32, 0.22, 0.14), 0.6)
	var steel := _mat(Color(0.25, 0.26, 0.28), 0.4, 0.8)
	_box(root, Vector3(3.6, 0.06, 0.8), Vector3(1.0, 0.92, WALL_Z + 0.5), wood)
	for x in [-0.7, 2.7]:
		for z in [0.15, 0.8]:
			_box(root, Vector3(0.06, 0.9, 0.06), Vector3(x, 0.45, WALL_Z + z), steel)
	_box(root, Vector3(3.4, 0.04, 0.7), Vector3(1.0, 0.25, WALL_Z + 0.5), steel)
	# Motor desmontado sobre el banco: bloque, culata, cárter y tubos.
	var alu := _mat(Color(0.62, 0.63, 0.66), 0.35, 0.9)
	var black := _mat(Color(0.05, 0.05, 0.06), 0.5, 0.3)
	_box(root, Vector3(0.34, 0.26, 0.3), Vector3(0.2, 1.1, WALL_Z + 0.5), alu)
	_box(root, Vector3(0.3, 0.1, 0.26), Vector3(0.2, 1.28, WALL_Z + 0.5), black)
	_box(root, Vector3(0.38, 0.08, 0.32), Vector3(0.2, 0.99, WALL_Z + 0.5), black)
	for i in 4:
		_cyl(root, 0.018, 0.3, Vector3(0.45 + i * 0.05, 1.08, WALL_Z + 0.55), Vector3(0, 0, 60), alu)
	# Herramientas sueltas, caja de herramientas y bidón de aceite.
	_box(root, Vector3(0.5, 0.22, 0.26), Vector3(1.7, 1.06, WALL_Z + 0.45), _mat(Color(0.6, 0.04, 0.06), 0.35, 0.5))
	_box(root, Vector3(0.52, 0.03, 0.04), Vector3(1.7, 1.2, WALL_Z + 0.45), steel)
	_cyl(root, 0.08, 0.22, Vector3(2.4, 1.06, WALL_Z + 0.5), Vector3.ZERO, _mat(Color(0.9, 0.7, 0.1), 0.4))
	for i in 3:
		_box(root, Vector3(0.22, 0.012, 0.025), Vector3(1.0 + i * 0.07, 0.957, WALL_Z + 0.75), steel).rotation.y = 0.3 * i


static func _pegboard(root: Node3D) -> void:
	var board := _mat(Color(0.12, 0.13, 0.15), 0.8)
	_box(root, Vector3(3.6, 1.3, 0.03), Vector3(1.0, 1.85, WALL_Z + 0.02), board)
	var chrome := _mat(Color(0.75, 0.76, 0.8), 0.2, 1.0)
	var red := _mat(Color(0.6, 0.04, 0.06), 0.4, 0.3)
	# Llaves en escalera (tamaños crecientes), destornilladores con mango rojo y martillos.
	for i in 10:
		var len: float = 0.12 + i * 0.018
		_box(root, Vector3(0.022, len, 0.012), Vector3(-0.6 + i * 0.09, 2.3 - len * 0.5, WALL_Z + 0.05), chrome)
	for i in 6:
		_cyl(root, 0.012, 0.18, Vector3(0.45 + i * 0.08, 2.32, WALL_Z + 0.05), Vector3.ZERO, chrome)
		_cyl(root, 0.02, 0.1, Vector3(0.45 + i * 0.08, 2.46, WALL_Z + 0.05), Vector3.ZERO, red)
	for i in 3:
		_box(root, Vector3(0.025, 0.28, 0.02), Vector3(1.2 + i * 0.16, 1.85, WALL_Z + 0.05), _mat(Color(0.3, 0.2, 0.12), 0.6))
		_box(root, Vector3(0.12, 0.04, 0.05), Vector3(1.2 + i * 0.16, 2.0, WALL_Z + 0.06), chrome)
	for i in 5:
		_box(root, Vector3(0.05, 0.05, 0.02), Vector3(1.75 + i * 0.12, 2.3, WALL_Z + 0.05), chrome)
		_cyl(root, 0.015, 0.16, Vector3(1.75 + i * 0.12, 2.18, WALL_Z + 0.05), Vector3.ZERO, red)
	_cyl(root, 0.18, 0.04, Vector3(2.5, 1.6, WALL_Z + 0.06), Vector3(90, 0, 0), _mat(Color(0.05, 0.05, 0.05), 0.6))
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(1.0, 2.9, WALL_Z + 0.9)
	lamp.light_energy = 4.0
	lamp.spot_range = 4.0
	lamp.spot_angle = 55.0
	lamp.light_color = Color(1.0, 0.92, 0.8)
	root.add_child(lamp)
	lamp.look_at(Vector3(1.0, 0.9, WALL_Z + 0.4))


static func _frames(root: Node3D) -> void:
	# Pistas del juego (portadas del pack del usuario) y póster del piloto (fondo del menú).
	var xs: Array[float] = [-5.4, -3.6, -5.4, -3.6]
	var ys: Array[float] = [2.75, 2.75, 1.65, 1.65]
	for i in COVERS.size():
		_frame(root, "res://assets/ui/covers/%s.jpg" % COVERS[i], Vector2(1.5, 0.84), Vector3(xs[i], ys[i], WALL_Z))
	_frame(root, "res://assets/ui/menu_background.png", Vector2(2.0, 1.12), Vector3(4.8, 2.75, WALL_Z))


static func _frame(root: Node3D, tex: String, size: Vector2, pos: Vector3) -> void:
	_box(root, Vector3(size.x + 0.1, size.y + 0.1, 0.04), pos, _mat(Color(0.04, 0.04, 0.045), 0.3, 0.6))
	var pic := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	pic.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex)
	m.roughness = 0.25
	pic.material_override = m
	pic.position = pos + Vector3(0, 0, 0.025)
	root.add_child(pic)


static func _trophies(root: Node3D, motos: Array[MotoData]) -> void:
	var glass := _mat(Color(0.7, 0.8, 0.9, 0.12), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shelf := _mat(Color(0.08, 0.08, 0.09), 0.3, 0.7)
	var cx: float = 4.8
	_box(root, Vector3(2.0, 0.05, 0.45), Vector3(cx, 1.3, WALL_Z + 0.25), shelf)
	_box(root, Vector3(2.0, 0.05, 0.45), Vector3(cx, 0.55, WALL_Z + 0.25), shelf)
	_box(root, Vector3(2.0, 0.8, 0.02), Vector3(cx, 0.92, WALL_Z + 0.47), glass)
	var gold := _mat(Color(1.0, 0.76, 0.3), 0.18, 1.0)
	var base := _mat(Color(0.05, 0.05, 0.05), 0.3, 0.2)
	var slot: int = 0
	for moto in motos:
		var best: float = SaveManager.get_best(moto.category)
		var x: float = cx - 0.6 + slot * 0.6
		slot += 1
		if best <= 0.0:
			var empty := Label3D.new()
			empty.text = "%s\n—" % moto.display_name
			empty.font_size = 32
			empty.pixel_size = 0.0018
			empty.modulate = Color(0.6, 0.62, 0.66)
			empty.position = Vector3(x, 1.4, WALL_Z + 0.3)
			root.add_child(empty)
			continue
		_box(root, Vector3(0.18, 0.08, 0.18), Vector3(x, 1.37, WALL_Z + 0.25), base)
		_cyl(root, 0.015, 0.12, Vector3(x, 1.47, WALL_Z + 0.25), Vector3.ZERO, gold)
		var cup := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.09
		c.bottom_radius = 0.035
		c.height = 0.16
		cup.mesh = c
		cup.material_override = gold
		cup.position = Vector3(x, 1.61, WALL_Z + 0.25)
		root.add_child(cup)
		for side in [-1.0, 1.0]:
			var handle := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.03
			t.outer_radius = 0.045
			handle.mesh = t
			handle.material_override = gold
			handle.position = Vector3(x + side * 0.1, 1.62, WALL_Z + 0.25)
			handle.rotation_degrees.x = 90
			root.add_child(handle)
		var plaque := Label3D.new()
		plaque.text = "%s\n%.3f s" % [moto.display_name, best]
		plaque.font_size = 28
		plaque.pixel_size = 0.0016
		plaque.modulate = Color(1.0, 0.85, 0.5)
		plaque.position = Vector3(x, 1.37, WALL_Z + 0.345)
		root.add_child(plaque)


## Proyecto en curso: otra moto del garaje sobre caballetes, sin rueda delantera, con la rueda apoyada al lado.
static func _project_bike(root: Node3D, motos: Array[MotoData], current: MotoData) -> void:
	var other: MotoData = current
	for m in motos:
		if m != current:
			other = m
	var view := MotorcycleView.new()
	root.add_child(view)
	view.build(other, SaveManager.get_look(other.category), GameSettings.catalog(), Color("1a1a1a"))
	view.set_rider_visible(false)
	view.position = Vector3(-3.2, 0.12, -1.6)
	view.rotation_degrees.y = 70
	var wheels: Array = view.get("_wheels")
	if wheels.size() > 1:
		(wheels[1] as Node3D).visible = false
	# Caballete delantero bajo el eje sin rueda y caballete trasero bajo el basculante.
	var stand := _mat(Color(0.7, 0.05, 0.08), 0.4, 0.6)
	var r: float = other.wheel_radius_m
	var front: Vector3 = view.transform * Vector3(0, 0, -other.wheelbase_m)
	var rear: Vector3 = view.transform * Vector3(0, 0, 0.05)
	for p in [front, rear]:
		var h: float = r + 0.12 if p == front else 0.1
		var post := _box(root, Vector3(0.06, h, 0.06), Vector3(p.x, h * 0.5, p.z), stand)
		post.rotation = view.rotation
		var foot := _box(root, Vector3(0.5, 0.05, 0.12), Vector3(p.x, 0.025, p.z), stand)
		foot.rotation = view.rotation
	view.position.y += 0.1
	var tyre := MeshInstance3D.new()
	tyre.mesh = AssetLibrary.mesh("old_tyre")
	tyre.position = Vector3(-1.9, 0.3, -2.6)
	tyre.rotation_degrees = Vector3(0, 30, 75)
	root.add_child(tyre)
	# Gato hidráulico y bandeja de aceite en el suelo.
	_box(root, Vector3(0.3, 0.12, 0.7), Vector3(-2.2, 0.06, -0.8), _mat(Color(0.75, 0.05, 0.08), 0.4, 0.5))
	_cyl(root, 0.35, 0.03, Vector3(-3.0, 0.015, -0.9), Vector3.ZERO, _mat(Color(0.02, 0.02, 0.02), 0.05, 0.2))


static func _box(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi


static func _cyl(root: Node3D, r: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	root.add_child(mi)
	return mi


static func _mat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m
