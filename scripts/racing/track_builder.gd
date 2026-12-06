class_name TrackBuilder
extends RefCounted
## Construye la pista recta profesional con marcadores propios (sin assets externos).

const LANE_OFFSET: float = 2.6
const ROAD_WIDTH: float = 11.0
const RUN_UP: float = 40.0
const RUN_OFF: float = 300.0
const WALL_HEIGHT: float = 1.0
const STAND_STEP: float = 25.0
const CROWD_PER_ROW: int = 60
const STAND_ROWS: int = 6
const STAND_LENGTH: float = 60.0
const POLE_SPACING: float = 40.0
const CROWD_SEED: int = 1234


static func build(root: Node3D, config: RaceConfig) -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2a4f7a")
	sky_mat.sky_horizon_color = Color("e8a86a")
	sky_mat.ground_horizon_color = Color("8a7360")
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.fog_enabled = true
	environment.fog_density = 0.0015
	env.environment = environment
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.light_color = Color("ffe2b8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	root.add_child(sun)

	var length: float = config.distance_m + RUN_UP + RUN_OFF
	var center_z: float = RUN_UP - length * 0.5
	_box(root, Vector3(400, 0.1, length + 200), Vector3(0, -0.06, center_z), Color("4f5a3a"), 1.0)
	_box(root, Vector3(ROAD_WIDTH, 0.02, length), Vector3(0, 0, center_z), Color("2b2c2e"), 0.85)
	_box(root, Vector3(0.15, 0.025, length), Vector3(0, 0.001, center_z), Color.WHITE, 0.6)
	for x in [-ROAD_WIDTH * 0.5, ROAD_WIDTH * 0.5]:
		_box(root, Vector3(0.4, WALL_HEIGHT, length), Vector3(x + signf(x) * 0.2, WALL_HEIGHT * 0.5, center_z), Color("bcbcbc"), 0.9)
	_box(root, Vector3(ROAD_WIDTH, 0.03, 0.4), Vector3(0, 0.002, 0), Color.WHITE, 0.6)
	_checker(root, -config.distance_m)
	_sign(root, "SALIDA", 0.0)
	for i in config.split_marks_m.size():
		_sign(root, config.split_names[i], -config.split_marks_m[i])
		_box(root, Vector3(ROAD_WIDTH, 0.03, 0.15), Vector3(0, 0.002, -config.split_marks_m[i]), UITheme.ORANGE, 0.6)
	_sign(root, "META", -config.distance_m)
	_stands(root, -STAND_STEP)
	_stands(root, -config.distance_m + STAND_LENGTH * 0.5)
	_poles(root, length, center_z)


static func lane_x(lane: int) -> float:
	return LANE_OFFSET if lane == 0 else -LANE_OFFSET


static func _box(root: Node3D, size: Vector3, pos: Vector3, color: Color, roughness: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi


static func _checker(root: Node3D, z: float) -> void:
	var cells: int = 22
	var cell: float = ROAD_WIDTH / cells
	for i in cells:
		for row in 2:
			var color: Color = Color.WHITE if (i + row) % 2 == 0 else Color.BLACK
			_box(root, Vector3(cell, 0.03, cell), Vector3(-ROAD_WIDTH * 0.5 + cell * (i + 0.5), 0.003, z + cell * (row - 0.5)), color, 0.6)
	var arch := _box(root, Vector3(ROAD_WIDTH + 2.0, 0.6, 0.4), Vector3(0, 6.0, z), UITheme.RED, 0.5)
	for x in [-ROAD_WIDTH * 0.5 - 0.8, ROAD_WIDTH * 0.5 + 0.8]:
		_box(root, Vector3(0.4, 6.0, 0.4), Vector3(x, 3.0, z), UITheme.GRAPHITE, 0.5)
	var label := Label3D.new()
	label.text = "META"
	label.font_size = 160
	label.position = Vector3(0, 0, 0.21)
	arch.add_child(label)


static func _sign(root: Node3D, text: String, z: float) -> void:
	for x in [-ROAD_WIDTH * 0.5 - 1.5, ROAD_WIDTH * 0.5 + 1.5]:
		_box(root, Vector3(2.2, 1.0, 0.1), Vector3(x, 2.2, z), UITheme.GRAPHITE, 0.6)
		var label := Label3D.new()
		label.text = text
		label.font_size = 96
		label.modulate = UITheme.ORANGE
		label.position = Vector3(x, 2.2, z + 0.06)
		root.add_child(label)


static func _stands(root: Node3D, z: float) -> void:
	var base_x: float = -ROAD_WIDTH * 0.5 - 4.0
	for row in STAND_ROWS:
		_box(root, Vector3(1.2, 0.5 * (row + 1), STAND_LENGTH), Vector3(base_x - row * 1.2, 0.25 * (row + 1), z), Color("6d7178"), 0.9)
	_box(root, Vector3(STAND_ROWS * 1.2 + 1, 0.2, STAND_LENGTH), Vector3(base_x - STAND_ROWS * 0.6, 5.5, z), UITheme.RED, 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = CROWD_SEED + int(z)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.2
	mesh.height = 1.1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = STAND_ROWS * CROWD_PER_ROW
	for row in STAND_ROWS:
		for i in CROWD_PER_ROW:
			var pos := Vector3(base_x - row * 1.2, 0.5 * (row + 1) + 0.55, z - STAND_LENGTH * 0.5 + (i + rng.randf()) * STAND_LENGTH / CROWD_PER_ROW)
			var idx: int = row * CROWD_PER_ROW + i
			mm.set_instance_transform(idx, Transform3D(Basis(), pos))
			mm.set_instance_color(idx, Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.8), rng.randf_range(0.4, 0.9)))
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	crowd.material_override = mat
	root.add_child(crowd)


static func _poles(root: Node3D, length: float, center_z: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.2, 8.0, 0.2)
	var count: int = int(length / POLE_SPACING)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count * 2
	for i in count:
		var z: float = center_z + length * 0.5 - i * POLE_SPACING
		mm.set_instance_transform(i * 2, Transform3D(Basis(), Vector3(ROAD_WIDTH * 0.5 + 2.5, 4.0, z)))
		mm.set_instance_transform(i * 2 + 1, Transform3D(Basis(), Vector3(-ROAD_WIDTH * 0.5 - 2.5, 4.0, z)))
	var poles := MultiMeshInstance3D.new()
	poles.multimesh = mm
	poles.visibility_range_end = 250.0
	root.add_child(poles)
