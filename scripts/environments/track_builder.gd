class_name TrackBuilder
extends RefCounted
## Pista profesional de drag racing: materiales PBR, barreras, torres de iluminación, edificios,
## gradas con público, vegetación y atrezo. Elementos repetidos con MultiMesh; densidad según perfil.

const LANE_OFFSET: float = 2.6
const ROAD_WIDTH: float = 12.0
const SHOULDER: float = 3.0
const RUN_UP: float = 60.0
const RUN_OFF: float = 320.0
const BARRIER_LENGTH: float = 1.55
const TOWER_SPACING: float = 50.0
const TOWER_HEIGHT: float = 16.0
const STAND_LENGTH: float = 80.0
const STAND_ROWS: int = 8
const CROWD_PER_ROW: int = 70
const SCENERY_SEED: int = 4242
const RUBBER_LENGTH: float = 80.0

static var _rng := RandomNumberGenerator.new()


static func build(root: Node3D, config: RaceConfig, conditions: TrackConditions) -> void:
	_rng.seed = SCENERY_SEED
	Atmosphere.build(root, conditions)
	var length: float = config.distance_m + RUN_UP + RUN_OFF
	var center_z: float = RUN_UP - length * 0.5
	match conditions.venue:
		TrackConditions.Venue.URBAN_NIGHT:
			VenueBuilder.urban_night(root, config, conditions, length, center_z)
		TrackConditions.Venue.DESERT_HIGHWAY:
			VenueBuilder.desert_highway(root, config, conditions, length, center_z)
		TrackConditions.Venue.AIRFIELD:
			VenueBuilder.airfield(root, config, conditions, length, center_z)
		_:
			VenueBuilder.drag_strip(root, config, conditions, length, center_z)
	_finish_gantry(root, -config.distance_m)
	for i in config.split_marks_m.size():
		if config.split_marks_m[i] < config.distance_m:
			_board(root, config.split_names[i], -config.split_marks_m[i])
	AssetLibrary.weather_all(root)
	_horizon(root, conditions, center_z)
	# Reflejos del entorno para motos y asfalto: una captura al cargar (sin coste por cuadro).
	var probe := ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(70.0, 40.0, length)
	probe.position = Vector3(0, 12.0, center_z)
	probe.origin_offset = Vector3(0, -10.0, length * 0.5 - RUN_UP - 5.0)
	probe.box_projection = false
	probe.max_distance = 400.0
	probe.mesh_lod_threshold = 8.0
	root.add_child(probe)


static func lane_x(lane: int) -> float:
	return LANE_OFFSET if lane == 0 else -LANE_OFFSET


## Líneas: central (doble amarilla en carretera), bordes, salida y cuadros de meta.
static func _markings(root: Node3D, config: RaceConfig, length: float, center_z: float, center: Color, double: bool) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.92, 0.9)
	paint.roughness = 0.55
	var center_paint := paint.duplicate() as StandardMaterial3D
	center_paint.albedo_color = center
	for x in ([-0.12, 0.12] if double else [0.0]):
		_box(root, Vector3(0.12 if double else 0.18, 0.005, length), Vector3(x, 0.002, center_z), center_paint)
	for x in [-ROAD_WIDTH * 0.5 + 0.25, ROAD_WIDTH * 0.5 - 0.25]:
		_box(root, Vector3(0.15, 0.005, length), Vector3(x, 0.002, center_z), paint)
	_box(root, Vector3(ROAD_WIDTH, 0.005, 0.3), Vector3(0, 0.002, 0), paint)
	for i in 30:
		var cell: float = ROAD_WIDTH / 30.0
		for row in 3:
			if (i + row) % 2 == 0:
				_box(root, Vector3(cell, 0.006, cell), Vector3(-ROAD_WIDTH * 0.5 + cell * (i + 0.5), 0.003, -config.distance_m + cell * (row - 1)), paint)


## Goma depositada en la zona de salida: decal oscuro que se desvanece con la distancia.
static func _rubber(root: Node3D) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.02, 0.02, 0.85))
	grad.set_color(1, Color(0.02, 0.02, 0.02, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 1)
	tex.fill_to = Vector2(0, 0)
	for lane in 2:
		var decal := Decal.new()
		decal.texture_albedo = tex
		decal.size = Vector3(1.1, 1.0, RUBBER_LENGTH)
		decal.position = Vector3(lane_x(lane), 0, -RUBBER_LENGTH * 0.5 + 2.0)
		decal.upper_fade = 0.2
		root.add_child(decal)


static func _barriers(root: Node3D, length: float, center_z: float) -> void:
	var count: int = int(length / BARRIER_LENGTH)
	var mesh := _jersey_mesh()
	var concrete := AssetLibrary.pbr("concrete_pavement", "1k", Vector3(0.5, 0.5, 0.5), true)
	for side in [-1.0, 1.0]:
		var xforms: Array[Transform3D] = []
		for i in count:
			var z: float = center_z + length * 0.5 - (i + 0.5) * BARRIER_LENGTH
			xforms.append(Transform3D(Basis(), Vector3(side * (ROAD_WIDTH * 0.5 + SHOULDER + 0.3), 0, z)))
		_multimesh(root, mesh, xforms).material_override = concrete


## Barrera tipo New Jersey de baja poligonización (perfil real de 0,81 m) extruida por SurfaceTool.
static func _jersey_mesh() -> ArrayMesh:
	var profile: PackedVector2Array = [Vector2(-0.30, 0.0), Vector2(-0.30, 0.08), Vector2(-0.20, 0.33),
		Vector2(-0.09, 0.81), Vector2(0.09, 0.81), Vector2(0.20, 0.33), Vector2(0.30, 0.08), Vector2(0.30, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = BARRIER_LENGTH * 0.5 - 0.01
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var quad: Array[Vector3] = [Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half), Vector3(a.x, a.y, half)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(quad[idx].z, quad[idx].y + absf(quad[idx].x)))
			st.add_vertex(quad[idx])
	for z in [-half, half]:
		for i in range(1, profile.size() - 1):
			var tri: Array[Vector2] = [profile[0], profile[i], profile[i + 1]]
			if z > 0.0:
				tri.reverse()
			for p in tri:
				st.set_uv(p)
				st.add_vertex(Vector3(p.x, p.y, z))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _light_towers(root: Node3D, length: float, center_z: float, conditions: TrackConditions) -> void:
	var steel := AssetLibrary.pbr("metal_plate", "1k", Vector3(0.5, 0.5, 0.5), true)
	steel.metallic = 0.8
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1, 0.97, 0.9)
	lamp.emission_enabled = true
	lamp.emission = Color(1, 0.95, 0.85)
	var night: bool = conditions.time_of_day == TrackConditions.TimeOfDay.NIGHT
	var dim: bool = night or conditions.weather != TrackConditions.Weather.CLEAR
	lamp.emission_energy_multiplier = 12.0 if dim else 0.0
	var count: int = int(length / TOWER_SPACING)
	for i in count:
		var z: float = center_z + length * 0.5 - (i + 0.5) * TOWER_SPACING
		for side in [-1.0, 1.0]:
			var x: float = side * (ROAD_WIDTH * 0.5 + SHOULDER + 2.5)
			_cyl(root, 0.18, 0.28, TOWER_HEIGHT, Vector3(x, TOWER_HEIGHT * 0.5, z), steel)
			_box(root, Vector3(2.2, 1.0, 0.3), Vector3(x - side * 0.6, TOWER_HEIGHT, z), steel).rotation_degrees.z = side * 20.0
			_box(root, Vector3(2.0, 0.8, 0.05), Vector3(x - side * 0.65, TOWER_HEIGHT - 0.1, z + 0.18), lamp).rotation_degrees.z = side * 20.0
			if dim:
				var light := SpotLight3D.new()
				light.position = Vector3(x - side * 0.8, TOWER_HEIGHT - 0.3, z)
				light.light_color = Color(1, 0.94, 0.85)
				light.light_energy = 6.0 if night else 3.0
				light.spot_range = 32.0
				light.spot_angle = 58.0
				light.spot_attenuation = 0.8
				light.shadow_enabled = Graphics.profile.night_light_shadows and i % 2 == 0
				light.distance_fade_enabled = true
				light.distance_fade_begin = 140.0
				light.distance_fade_length = 40.0
				root.add_child(light)
				light.look_at(Vector3(-side * 2.0, 0, z - 6.0))


static func _buildings(root: Node3D, config: RaceConfig, conditions: TrackConditions) -> void:
	var metal := AssetLibrary.pbr("corrugated_iron", "1k", Vector3(0.25, 0.25, 0.25), true)
	var brick := AssetLibrary.pbr("brick_wall_02", "1k", Vector3(0.3, 0.3, 0.3), true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.1, 0.12)
	glass.metallic = 0.6
	glass.roughness = 0.05
	var lit: bool = conditions.time_of_day != TrackConditions.TimeOfDay.DAY
	glass.emission_enabled = lit
	glass.emission = Color(1.0, 0.85, 0.6)
	glass.emission_energy_multiplier = 1.5
	var right: float = ROAD_WIDTH * 0.5 + SHOULDER + 14.0
	var z: float = 20.0
	while z > -config.distance_m - 250.0:
		var w: float = _rng.randf_range(18.0, 30.0)
		var d: float = _rng.randf_range(25.0, 45.0)
		var h: float = _rng.randf_range(7.0, 12.0)
		_box(root, Vector3(w, h, d), Vector3(right + w * 0.5 + _rng.randf_range(0, 12), h * 0.5, z - d * 0.5), metal)
		_box(root, Vector3(w + 1.0, 0.4, d + 1.0), Vector3(right + w * 0.5, h + 0.2, z - d * 0.5), metal)
		z -= d + _rng.randf_range(6.0, 20.0)
	# Torre de cronometraje junto a la salida
	var tx: float = -(ROAD_WIDTH * 0.5 + SHOULDER + 8.0)
	_box(root, Vector3(7, 12, 7), Vector3(tx - 3.5, 6, 12), brick)
	_box(root, Vector3(7.4, 2.4, 7.4), Vector3(tx - 3.5, 10.2, 12), glass)
	_box(root, Vector3(8, 0.4, 8), Vector3(tx - 3.5, 12.2, 12), brick)


static func _stands(root: Node3D, z: float, density: float) -> void:
	var concrete := AssetLibrary.pbr("concrete_pavement", "1k", Vector3(0.3, 0.3, 0.3), true)
	var base_x: float = -(ROAD_WIDTH * 0.5 + SHOULDER + 5.0)
	for row in STAND_ROWS:
		_box(root, Vector3(1.1, 0.45 * (row + 1), STAND_LENGTH), Vector3(base_x - row * 1.1, 0.225 * (row + 1), z), concrete)
	var roof_mat := AssetLibrary.pbr("corrugated_iron", "1k", Vector3(0.3, 0.3, 0.3), true)
	_box(root, Vector3(STAND_ROWS * 1.1 + 2.0, 0.25, STAND_LENGTH + 2.0), Vector3(base_x - STAND_ROWS * 0.55, 6.5, z), roof_mat)
	for i in 6:
		_cyl(root, 0.12, 0.12, 6.5, Vector3(base_x - STAND_ROWS * 1.1 - 0.5, 3.25, z - STAND_LENGTH * 0.5 + i * STAND_LENGTH / 5.0), roof_mat)
	var body := CapsuleMesh.new()
	body.radius = 0.2
	body.height = 0.9
	body.radial_segments = 8
	body.rings = 2
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.22
	head.radial_segments = 8
	head.rings = 4
	var bodies: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var colors: PackedColorArray = []
	var per_row: int = int(CROWD_PER_ROW * density)
	for row in STAND_ROWS:
		for i in per_row:
			if _rng.randf() < 0.15:
				continue
			var p := Vector3(base_x - row * 1.1 + _rng.randf_range(-0.15, 0.15), 0.45 * (row + 1) + 0.45,
				z - STAND_LENGTH * 0.5 + (i + _rng.randf()) * STAND_LENGTH / per_row)
			var turn := Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4))
			bodies.append(Transform3D(turn, p))
			heads.append(Transform3D(turn, p + Vector3(0, 0.58, 0)))
			colors.append(Color.from_hsv(_rng.randf(), _rng.randf_range(0.2, 0.75), _rng.randf_range(0.25, 0.85)))
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.9
	var mm := _multimesh(root, body, bodies, colors)
	mm.material_override = cloth
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.55, 0.42)
	skin.roughness = 0.7
	_multimesh(root, head, heads).material_override = skin


static func _finish_gantry(root: Node3D, z: float) -> void:
	var steel := AssetLibrary.pbr("metal_plate", "1k", Vector3(0.5, 0.5, 0.5), true)
	var span: float = ROAD_WIDTH + SHOULDER * 2.0
	for x in [-span * 0.5, span * 0.5]:
		_box(root, Vector3(0.5, 7.0, 0.5), Vector3(x, 3.5, z), steel)
	var beam := _box(root, Vector3(span + 0.5, 1.4, 0.6), Vector3(0, 7.0, z), _dark())
	var label := Label3D.new()
	label.text = "META"
	label.font_size = 180
	label.modulate = Color(1, 0.48, 0.1)
	label.position = Vector3(0, 0, 0.31)
	beam.add_child(label)


static func _board(root: Node3D, text: String, z: float) -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * (ROAD_WIDTH * 0.5 + SHOULDER + 1.2)
		_box(root, Vector3(0.1, 2.6, 0.1), Vector3(x, 1.3, z), _dark())
		var board := _box(root, Vector3(1.8, 0.8, 0.08), Vector3(x, 2.6, z), _dark())
		var label := Label3D.new()
		label.text = text
		label.font_size = 90
		label.modulate = Color(1, 0.48, 0.1)
		label.position = Vector3(0, 0, 0.05)
		board.add_child(label)


static func _props(root: Node3D) -> void:
	var tyres: Array[Transform3D] = []
	var barrels: Array[Transform3D] = []
	var x: float = ROAD_WIDTH * 0.5 + SHOULDER + 1.4
	for stack in 4:
		for level in 4:
			tyres.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + stack * 0.7, 0.09 + level * 0.17, 14.0 + stack * 0.2)))
	for i in 6:
		barrels.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x + 0.5 + (i % 3) * 0.7, 0, 22.0 + (i / 3) * 0.7)))
	_multimesh(root, AssetLibrary.mesh("old_tyre"), tyres)
	_multimesh(root, AssetLibrary.mesh("barrel_03"), barrels)
	var flood: Node3D = (load(AssetLibrary.MODEL_PATH % ["flood_lights", "flood_lights"]) as PackedScene).instantiate()
	flood.position = Vector3(-(ROAD_WIDTH * 0.5 + 1.0), 0, 6.0)
	flood.rotation_degrees.y = -120
	root.add_child(flood)


static func _multimesh(root: Node3D, mesh: Mesh, xforms: Array[Transform3D], colors: PackedColorArray = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	root.add_child(mmi)
	return mmi


static func _box(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi


static func _cyl(root: Node3D, top: float, bottom: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi


static func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.065, 0.07)
	m.roughness = 0.6
	return m


## Horizonte 360° procedural (shaders/horizon.gdshader): anillo abierto a gran distancia con siluetas
## por escenario. Un único draw call; colores derivados de la hora y el clima de la pista.
static func _horizon(root: Node3D, conditions: TrackConditions, center_z: float) -> void:
	const RADIUS: float = 1500.0
	const HEIGHT: float = 260.0
	var ring := CylinderMesh.new()
	ring.top_radius = RADIUS
	ring.bottom_radius = RADIUS
	ring.height = HEIGHT
	ring.radial_segments = 96
	ring.rings = 1
	ring.cap_top = false
	ring.cap_bottom = false
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/horizon.gdshader")
	var style: int = 0
	var far := Color(0.46, 0.52, 0.6)
	var near := Color(0.13, 0.17, 0.13)
	var glow: float = 0.0
	match conditions.venue:
		TrackConditions.Venue.URBAN_NIGHT:
			style = 1
			far = Color(0.05, 0.06, 0.09)
			near = Color(0.025, 0.025, 0.035)
			glow = 1.0
		TrackConditions.Venue.DESERT_HIGHWAY:
			style = 2
			far = Color(0.8, 0.62, 0.55)
			near = Color(0.6, 0.44, 0.34)
		TrackConditions.Venue.AIRFIELD:
			style = 3
			far = Color(0.5, 0.53, 0.55)
			near = Color(0.2, 0.23, 0.2)
	if conditions.weather != TrackConditions.Weather.CLEAR:
		far = far.lerp(Color(0.62, 0.64, 0.66), 0.5)
		near = near.lerp(Color(0.4, 0.42, 0.43), 0.35)
	if conditions.time_of_day == TrackConditions.TimeOfDay.SUNSET and style != 2:
		far = far.lerp(Color(0.75, 0.5, 0.42), 0.5)
	mat.set_shader_parameter("style", style)
	mat.set_shader_parameter("far_color", far)
	mat.set_shader_parameter("near_color", near)
	mat.set_shader_parameter("window_glow", glow)
	mat.set_shader_parameter("seed", float(conditions.venue) + 1.0)
	mat.set_shader_parameter("ring_height", HEIGHT)
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, HEIGHT * 0.5 - 15.0, center_z)
	mi.extra_cull_margin = RADIUS
	root.add_child(mi)
