class_name ModelRig
extends RefCounted
## Prepara un modelo glTF de una sola malla para animarlo: detecta los ejes de las ruedas,
## separa neumático+llanta de cada rueda y orienta el modelo hacia -Z (avance del juego).
## Resultado cacheado por ruta.

const REAR_TIRE_HALF_WIDTH: float = 0.10
const FRONT_TIRE_HALF_WIDTH: float = 0.07
const RING_INNER: float = 0.40      ## fracción del radio: lo que está dentro (buje, pinza) queda fijo
const RING_OUTER: float = 1.04
const GROUND_BAND: float = 0.012
const REGION: float = 0.38          ## fracción de la longitud para buscar cada rueda

static var _cache: Dictionary = {}


static func get_rig(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var scene: Node = (load(path) as PackedScene).instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var source: ArrayMesh = mi.mesh
	var material: Material = mi.get_active_material(0)
	scene.free()
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(source, 0)
	_normalize(mdt)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in mdt.get_vertex_count():
		lo = lo.min(mdt.get_vertex(i))
		hi = hi.max(mdt.get_vertex(i))
	var length: float = hi.z - lo.z
	# Modelo original: frente en +Z. Ejes: z medio de la huella de cada neumático; radio desde el extremo.
	var rear_z: float = _contact_z(mdt, lo, lo.z, lo.z + length * REGION)
	var front_z: float = _contact_z(mdt, lo, hi.z - length * REGION, hi.z)
	var r_rear: float = rear_z - lo.z
	var r_front: float = hi.z - front_z
	var radius: float = minf(r_rear, r_front)
	var rear := Vector3(0, lo.y + radius, rear_z)
	var front := Vector3(0, lo.y + radius, front_z)
	var tools: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	for st in tools:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in mdt.get_face_count():
		var c := Vector3.ZERO
		for k in 3:
			c += mdt.get_vertex(mdt.get_face_vertex(f, k)) / 3.0
		var target: int = 0
		if _in_ring(c, rear, radius, REAR_TIRE_HALF_WIDTH):
			target = 1
		elif _in_ring(c, front, radius, FRONT_TIRE_HALF_WIDTH):
			target = 2
		var origin: Vector3 = [rear, rear, front][target] if target > 0 else rear
		for k in 3:
			var v: int = mdt.get_face_vertex(f, k)
			var t: Plane = mdt.get_vertex_tangent(v)
			tools[target].set_normal(_flip(mdt.get_vertex_normal(v)))
			tools[target].set_tangent(Plane(-t.x, t.y, -t.z, t.d))
			tools[target].set_uv(mdt.get_vertex_uv(v))
			tools[target].add_vertex(_flip(mdt.get_vertex(v) - origin))
	var meshes: Array[ArrayMesh] = []
	for st in tools:
		st.index()
		meshes.append(st.commit())
	# Tras girar 180°: el eje trasero es el origen y el delantero queda en -Z.
	var rig := {
		"body": meshes[0], "wheel_rear": meshes[1], "wheel_front": meshes[2], "material": material,
		"radius": radius, "wheelbase": front_z - rear_z,
		"top": hi.y - rear.y, "bottom": lo.y - rear.y,
		"seat": _seat(mdt, rear, lerpf(rear_z, front_z, 0.30)),
		"grip": Vector3.ZERO,
	}
	var seat_src: Vector3 = _flip(rig["seat"]) + rear
	rig["grip"] = _grip(mdt, rear, seat_src)
	_cache[path] = rig
	return rig


## Los modelos generados (Tripo) llegan normalizados a 1 unidad y con orientación arbitraria.
## Lleva el eje largo a Z con el frente en +Z (el manillar, lo más ancho de la mitad superior,
## queda hacia delante) y escala a ~metros para que los umbrales absolutos sirvan. La escala
## final la fija luego la distancia entre ejes de la ficha.
const NORMALIZED_LENGTH: float = 2.0

static func _normalize(mdt: MeshDataTool) -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in mdt.get_vertex_count():
		lo = lo.min(mdt.get_vertex(i))
		hi = hi.max(mdt.get_vertex(i))
	var size: Vector3 = hi - lo
	var along_x: bool = size.x > size.z
	var length: float = maxf(size.x, size.z)
	var widest: float = 0.0
	var front: float = 0.0
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		var side: float = v.z if along_x else v.x
		if v.y > lo.y + size.y * 0.55 and absf(side) > widest:
			widest = absf(side)
			front = v.x if along_x else v.z
	var basis := Basis.IDENTITY
	if along_x:
		basis = Basis(Vector3.UP, -PI * 0.5)   # +X → +Z
	if front < 0.0:
		basis = Basis(Vector3.UP, PI) * basis
	var k: float = NORMALIZED_LENGTH / length if length < 1.2 else 1.0
	if basis == Basis.IDENTITY and is_equal_approx(k, 1.0):
		return
	for i in mdt.get_vertex_count():
		mdt.set_vertex(i, basis * mdt.get_vertex(i) * k)
		mdt.set_vertex_normal(i, basis * mdt.get_vertex_normal(i))
		var t: Plane = mdt.get_vertex_tangent(i)
		var tv: Vector3 = basis * t.normal
		mdt.set_vertex_tangent(i, Plane(tv, t.d))


static func _flip(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z)


static func _contact_z(mdt: MeshDataTool, lo: Vector3, z_min: float, z_max: float) -> float:
	var sum: float = 0.0
	var count: int = 0
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		if v.y < lo.y + GROUND_BAND and v.z >= z_min and v.z <= z_max:
			sum += v.z
			count += 1
	return sum / maxi(count, 1)


static func _in_ring(c: Vector3, axle: Vector3, radius: float, half_width: float) -> bool:
	var d: float = Vector2(c.y - axle.y, c.z - axle.z).length()
	return absf(c.x) < half_width and d > radius * RING_INNER and d < radius * RING_OUTER


## Altura del asiento (relativa al eje trasero, ya girada) en la posición dada.
static func _seat(mdt: MeshDataTool, rear: Vector3, z: float) -> Vector3:
	var top: float = -INF
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		if absf(v.x) < 0.08 and absf(v.z - z) < 0.06:
			top = maxf(top, v.y)
	return _flip(Vector3(0, top, z) - rear)


## Puño derecho (relativo al eje trasero, ya girado): punto más exterior en la banda
## donde va el manillar respecto al asiento, excluyendo retrovisores (más altos y anchos).
const GRIP_MAX_HALF_WIDTH: float = 0.40
const GRIP_BAND_LOW: float = -0.05
const GRIP_BAND_HIGH: float = 0.32
const GRIP_AHEAD_MIN: float = 0.35
const GRIP_AHEAD_MAX: float = 0.80

static func _grip(mdt: MeshDataTool, rear: Vector3, seat: Vector3) -> Vector3:
	var best := Vector3(0, seat.y + 0.2, seat.z + 0.55)
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		var ahead: float = v.z - seat.z
		var dy: float = v.y - seat.y
		if v.x > best.x and v.x < GRIP_MAX_HALF_WIDTH and dy > GRIP_BAND_LOW and dy < GRIP_BAND_HIGH 				and ahead > GRIP_AHEAD_MIN and ahead < GRIP_AHEAD_MAX:
			best = v
	return _flip(best - rear)
