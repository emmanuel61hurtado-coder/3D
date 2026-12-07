class_name MeshKit
extends RefCounted
## Mallas procedurales de atrezo (vehículos, público, avioneta, montañas) combinadas en una sola
## superficie con colores por vértice, para instanciarlas en MultiMesh con un único draw call.
## Canales: COLOR.rgb = color base (lineal), COLOR.a = 1 si toma el color de la instancia;
## UV = (rugosidad, metálico); UV2 = (amplitud de animación, emisión).

const KIT_SHADER: Shader = preload("res://shaders/prop_kit.gdshader")

static var _cache: Dictionary = {}


## Parte: malla, transformación, color sRGB, pintable, rugosidad, metálico, animación, emisión.
static func part(mesh: Mesh, xform: Transform3D, color: Color, paint: bool = false, rough: float = 0.6,
		metal: float = 0.0, anim: float = 0.0, emit: float = 0.0) -> Dictionary:
	return {"mesh": mesh, "xform": xform, "color": color, "paint": paint, "rough": rough, "metal": metal, "anim": anim, "emit": emit}


static func combine(parts: Array[Dictionary]) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for p in parts:
		var mesh: Mesh = p.mesh
		var arrays: Array = mesh.surface_get_arrays(0)
		var xf: Transform3D = p.xform
		var base: int = verts.size()
		var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var col: Color = (p.color as Color).srgb_to_linear()
		col.a = 1.0 if p.paint else 0.0
		for i in src_v.size():
			verts.append(xf * src_v[i])
			normals.append((xf.basis * src_n[i]).normalized())
			colors.append(col)
			uv.append(Vector2(p.rough, p.metal))
			uv2.append(Vector2(p.anim, p.emit))
		var src_i = arrays[Mesh.ARRAY_INDEX]
		if src_i == null or (src_i as PackedInt32Array).is_empty():
			for i in src_v.size():
				indices.append(base + i)
		else:
			# Una reflexión (escala negativa) invierte el orden de los triángulos.
			var flip: bool = xf.basis.determinant() < 0.0
			var idx: PackedInt32Array = src_i
			for t in range(0, idx.size(), 3):
				indices.append(base + idx[t])
				indices.append(base + (idx[t + 2] if flip else idx[t + 1]))
				indices.append(base + (idx[t + 1] if flip else idx[t + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = indices
	# LOD progresivo generado (simplificación por error de pantalla), como en un import glTF.
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


## Material compartido: cheer > 0 anima saltos y brazos; emission escala las luces del atrezo.
static func material(cheer: float, emission: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KIT_SHADER
	m.set_shader_parameter("cheer", cheer)
	m.set_shader_parameter("emission", emission)
	m.set_shader_parameter("grime", AssetLibrary.grime_texture())
	return m


## Extruye un perfil lateral (u = largo hacia +Z, y = alto) con el ancho dado (centrado en X).
static func extrude(profile: PackedVector2Array, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = width * 0.5
	var n: int = profile.size()
	var ccw: bool = _area(profile) > 0.0
	for i in n:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % n]
		var quad: Array[Vector3] = [Vector3(-h, a.y, a.x), Vector3(-h, b.y, b.x), Vector3(h, b.y, b.x), Vector3(h, a.y, a.x)]
		var order: Array = [0, 2, 1, 0, 3, 2] if ccw else [0, 1, 2, 0, 2, 3]
		for k in order:
			st.add_vertex(quad[k])
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(profile)
	for t in range(0, tris.size(), 3):
		var tri: Array = [profile[tris[t]], profile[tris[t + 1]], profile[tris[t + 2]]]
		var cw: bool = (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0
		for side in [-1.0, 1.0]:
			var seq: Array = [0, 1, 2] if (side > 0.0) == cw else [0, 2, 1]
			for k in seq:
				st.add_vertex(Vector3(side * h, tri[k].y, tri[k].x))
	st.generate_normals()
	st.index()
	return st.commit()


static func _area(poly: PackedVector2Array) -> float:
	var s: float = 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return s


static func car() -> ArrayMesh:
	return _cached("car", func() -> ArrayMesh:
		var body: PackedVector2Array = [Vector2(-2.2, 0.3), Vector2(2.2, 0.3), Vector2(2.25, 0.58), Vector2(2.1, 0.78),
			Vector2(0.9, 0.88), Vector2(0.3, 1.3), Vector2(-0.9, 1.33), Vector2(-1.7, 0.98), Vector2(-2.25, 0.88), Vector2(-2.27, 0.5)]
		var glass: PackedVector2Array = [Vector2(0.84, 0.9), Vector2(0.32, 1.26), Vector2(-0.88, 1.29), Vector2(-1.62, 0.97), Vector2(-1.6, 0.9)]
		var parts: Array[Dictionary] = [part(extrude(body, 1.76), Transform3D(), Color.WHITE, true, 0.25, 0.6),
			part(extrude(glass, 1.79), Transform3D(), Color(0.05, 0.06, 0.07), false, 0.05, 0.2)]
		parts.append(_slope(Vector2(0.9, 0.88), Vector2(0.3, 1.3), 1.6))
		parts.append(_slope(Vector2(-0.9, 1.33), Vector2(-1.7, 0.98), 1.6))
		parts.append_array(_wheels(1.4, 1.35, 0.8, 0.33))
		parts.append_array(_lamps(2.24, 0.62, 0.62, 0.3))
		return combine(parts))


static func pickup() -> ArrayMesh:
	return _cached("pickup", func() -> ArrayMesh:
		var body: PackedVector2Array = [Vector2(-2.6, 0.45), Vector2(2.6, 0.45), Vector2(2.65, 0.78), Vector2(2.5, 1.1),
			Vector2(1.4, 1.14), Vector2(0.95, 1.78), Vector2(-0.4, 1.8), Vector2(-0.5, 1.12), Vector2(-2.6, 1.12), Vector2(-2.66, 0.75)]
		var glass: PackedVector2Array = [Vector2(1.35, 1.16), Vector2(0.94, 1.74), Vector2(-0.38, 1.76), Vector2(-0.4, 1.16)]
		var parts: Array[Dictionary] = [part(extrude(body, 1.9), Transform3D(), Color.WHITE, true, 0.35, 0.5),
			part(extrude(glass, 1.93), Transform3D(), Color(0.05, 0.06, 0.07), false, 0.05, 0.2)]
		parts.append(_slope(Vector2(1.4, 1.14), Vector2(0.95, 1.78), 1.7))
		parts.append_array(_wheels(1.65, 1.75, 0.86, 0.42))
		parts.append_array(_lamps(2.64, 0.85, 0.66, 0.35))
		return combine(parts))


static func van() -> ArrayMesh:
	return _cached("van", func() -> ArrayMesh:
		var body: PackedVector2Array = [Vector2(-2.5, 0.38), Vector2(2.5, 0.38), Vector2(2.55, 0.95), Vector2(2.15, 1.3),
			Vector2(1.75, 2.05), Vector2(-2.5, 2.1)]
		var glass: PackedVector2Array = [Vector2(2.12, 1.32), Vector2(1.76, 1.98), Vector2(0.9, 1.98), Vector2(0.9, 1.32)]
		var parts: Array[Dictionary] = [part(extrude(body, 1.95), Transform3D(), Color.WHITE, true, 0.4, 0.4),
			part(extrude(glass, 1.98), Transform3D(), Color(0.05, 0.06, 0.07), false, 0.05, 0.2)]
		parts.append(_slope(Vector2(2.15, 1.3), Vector2(1.75, 2.05), 1.75))
		parts.append_array(_wheels(1.7, 1.6, 0.86, 0.36))
		parts.append_array(_lamps(2.54, 0.8, 0.7, 0.3))
		return combine(parts))


## Persona de ~1,75 m. arms_up: brazos en alto (animando o grabando con el móvil).
static func person(arms_up: bool) -> ArrayMesh:
	return _cached("person_%s" % arms_up, func() -> ArrayMesh:
		var skin := Color(0.72, 0.53, 0.4)
		var parts: Array[Dictionary] = []
		for side in [-1.0, 1.0]:
			parts.append(part(_capsule(0.075, 0.85), Transform3D(Basis(), Vector3(side * 0.1, 0.43, 0)), Color(0.12, 0.14, 0.2), false, 0.9))
			parts.append(part(_box(Vector3(0.11, 0.08, 0.26)), Transform3D(Basis(), Vector3(side * 0.1, 0.04, -0.04)), Color(0.08, 0.08, 0.08), false, 0.6))
			var arm_basis := Basis(Vector3.BACK, side * (2.75 if arms_up else 0.12))
			var shoulder := Vector3(side * 0.23, 1.42, 0)
			var arm_xf := Transform3D(arm_basis, shoulder + arm_basis * Vector3(0, -0.32, 0))
			parts.append(part(_capsule(0.055, 0.66), arm_xf, Color.WHITE, true, 0.85, 0.0, 1.0 if arms_up else 0.0))
			var hand_xf := Transform3D(Basis(), shoulder + arm_basis * Vector3(0, -0.66, 0))
			parts.append(part(_sphere(0.05), hand_xf, skin, false, 0.6, 0.0, 1.0 if arms_up else 0.0))
		parts.append(part(_capsule(0.19, 0.68), Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.65)), Vector3(0, 1.17, 0)), Color.WHITE, true, 0.85))
		parts.append(part(_capsule(0.05, 0.14), Transform3D(Basis(), Vector3(0, 1.52, 0)), skin, false, 0.6))
		parts.append(part(_sphere(0.11), Transform3D(Basis().scaled(Vector3(0.9, 1.1, 1.0)), Vector3(0, 1.66, 0)), skin, false, 0.6))
		parts.append(part(_sphere(0.115), Transform3D(Basis().scaled(Vector3(0.95, 0.75, 1.0)), Vector3(0, 1.71, 0.02)), Color(0.07, 0.05, 0.04), false, 0.8))
		return combine(parts))


## Avioneta ligera de ala alta (estilo genérico), 7,3 m de largo, morro hacia +Z.
static func light_aircraft() -> ArrayMesh:
	return _cached("aircraft", func() -> ArrayMesh:
		var fuselage: PackedVector2Array = [Vector2(-4.5, 1.3), Vector2(-1.0, 0.9), Vector2(1.8, 0.75), Vector2(2.7, 1.1),
			Vector2(2.8, 1.5), Vector2(1.6, 2.1), Vector2(0.2, 2.15), Vector2(-4.5, 1.55)]
		var parts: Array[Dictionary] = [part(extrude(fuselage, 1.05), Transform3D(), Color(0.86, 0.84, 0.78), true, 0.55, 0.3)]
		parts.append(part(_box(Vector3(11.0, 0.12, 1.5)), Transform3D(Basis(), Vector3(0, 2.2, 0.6)), Color(0.86, 0.84, 0.78), true, 0.55, 0.3))
		parts.append(part(_box(Vector3(3.4, 0.08, 0.9)), Transform3D(Basis(), Vector3(0, 1.45, -4.2)), Color(0.86, 0.84, 0.78), true, 0.55, 0.3))
		parts.append(part(_box(Vector3(0.08, 1.4, 1.1)), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 2.1, -4.3)), Color(0.7, 0.15, 0.12), false, 0.5, 0.2))
		parts.append(part(_box(Vector3(1.08, 0.5, 1.2)), Transform3D(Basis(), Vector3(0, 1.7, 1.0)), Color(0.05, 0.06, 0.07), false, 0.05, 0.2))
		parts.append(part(_box(Vector3(1.9, 0.12, 0.08)), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0, 1.2, 2.86)), Color(0.15, 0.15, 0.15), false, 0.4, 0.8))
		for side in [-1.0, 1.0]:
			parts.append(part(_box(Vector3(0.05, 0.05, 1.5)), Transform3D(Basis(Vector3.BACK, side * 0.5), Vector3(side * 1.1, 1.65, 0.6)), Color(0.5, 0.5, 0.5), false, 0.5, 0.6))
			parts.append(part(_wheel_mesh(0.22, 0.12), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * 0.9, 0.22, 0.3)), Color(0.05, 0.05, 0.05), false, 0.9))
		parts.append(part(_wheel_mesh(0.16, 0.1), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.16, 2.2)), Color(0.05, 0.05, 0.05), false, 0.9))
		return combine(parts))


## Cordillera lejana: tira de terreno con ruido, base a ras del suelo.
static func ridge(length: float, depth: float, height: float, seed: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.006
	noise.fractal_octaves = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 120
	var nz: int = 14
	for iz in nz + 1:
		for ix in nx + 1:
			var x: float = (float(ix) / nx - 0.5) * length
			var z: float = (float(iz) / nz) * depth
			var edge: float = sin(PI * float(iz) / nz)
			var y: float = maxf(0.0, (noise.get_noise_2d(x, z) * 0.5 + 0.55) * height * edge)
			st.set_uv(Vector2(x, z) * 0.02)
			st.add_vertex(Vector3(x, y, -z))
	for iz in nz:
		for ix in nx:
			var a: int = iz * (nx + 1) + ix
			var b: int = a + nx + 1
			for k in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _slope(a: Vector2, b: Vector2, width: float) -> Dictionary:
	var dir: Vector2 = b - a
	var mid: Vector2 = (a + b) * 0.5
	var normal := Vector2(-dir.y, dir.x).normalized()
	if normal.y < 0.0:
		normal = -normal
	var basis := Basis(Vector3.RIGHT, -atan2(dir.y, dir.x) + (PI if dir.x < 0.0 else 0.0))
	var pos := Vector3(0, mid.y + normal.y * 0.012, mid.x + normal.x * 0.012)
	return part(_box(Vector3(width, 0.015, dir.length())), Transform3D(basis, pos), Color(0.05, 0.06, 0.07), false, 0.05, 0.2)


static func _wheels(front: float, rear: float, track: float, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for z in [front, -rear]:
		for side in [-1.0, 1.0]:
			var xf := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * track, radius, z))
			out.append(part(_wheel_mesh(radius, 0.24), xf, Color(0.04, 0.04, 0.04), false, 0.9))
			out.append(part(_wheel_mesh(radius * 0.62, 0.26), xf, Color(0.6, 0.6, 0.62), false, 0.3, 0.9))
	return out


static func _lamps(front_z: float, y: float, x: float, size: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side in [-1.0, 1.0]:
		out.append(part(_box(Vector3(size, 0.1, 0.04)), Transform3D(Basis(), Vector3(side * x, y, front_z)), Color(1, 0.97, 0.9), false, 0.1, 0.0, 0.0, 6.0))
		out.append(part(_box(Vector3(size, 0.1, 0.04)), Transform3D(Basis(), Vector3(side * x, y + 0.15, -front_z)), Color(0.8, 0.02, 0.02), false, 0.2, 0.0, 0.0, 3.0))
	return out


static func _cached(key: String, build: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = build.call()
	return _cache[key]


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 6
	m.rings = 1
	return m


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 6
	m.rings = 3
	return m


static func _wheel_mesh(radius: float, width: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = width
	m.radial_segments = 14
	m.rings = 1
	return m
