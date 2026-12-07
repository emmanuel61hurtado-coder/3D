class_name VenueBuilder
extends RefCounted
## Escenarios de drag (ver docs/ESCENARIOS.md): pista oficial, calle urbana nocturna, carretera del
## desierto y aeropuerto abandonado. Atrezo repetido con MultiMesh + MeshKit; densidad según perfil.

const EDGE: float = TrackBuilder.ROAD_WIDTH * 0.5          ## borde del asfalto de carrera
const CLOTHES: PackedColorArray = [Color(0.85, 0.85, 0.85), Color(0.08, 0.08, 0.1), Color(0.6, 0.1, 0.1),
	Color(0.12, 0.2, 0.45), Color(0.9, 0.55, 0.1), Color(0.2, 0.35, 0.2), Color(0.45, 0.45, 0.48), Color(0.95, 0.8, 0.2)]
const CAR_PAINT: PackedColorArray = [Color(0.6, 0.02, 0.02), Color(0.02, 0.02, 0.025), Color(0.8, 0.8, 0.82),
	Color(0.05, 0.15, 0.5), Color(0.85, 0.45, 0.02), Color(0.3, 0.32, 0.34), Color(0.9, 0.75, 0.05), Color(0.1, 0.35, 0.15)]
const VEST: Color = Color(0.85, 1.0, 0.1)
const SPONSORS: PackedStringArray = ["TORQUE LAB", "NITRO GRIP", "APEX OIL", "REDLINE", "VOLTA PISTONS", "DRAGSTER TV"]
const CHUNK_M: float = 40.0
const CROWD_FENCE: String = "res://assets/crowd/crowd_fence.png"
const CROWD_RAIL: String = "res://assets/crowd/crowd_rail.png"
const STAFF_FLAG: String = "res://assets/crowd/staff_flag.png"
const STAFF_MECH_A: String = "res://assets/crowd/staff_mech_a.png"
const STAFF_MECH_B: String = "res://assets/crowd/staff_mech_b.png"
const STAFF_PHOTO: String = "res://assets/crowd/staff_photo.png"
## Alto real de cada franja (m) y hundimiento bajo el suelo (m) para que los pies apoyen.
const CARD_HEIGHT: Dictionary = {CROWD_FENCE: Vector2(2.3, 0.02), CROWD_RAIL: Vector2(1.9, 0.02)}
const SODIUM: Color = Color(1.0, 0.6, 0.25)



# ─────────────────────────────── Pista oficial ───────────────────────────────

static func drag_strip(root: Node3D, config: RaceConfig, conditions: TrackConditions, length: float, center_z: float) -> void:
	var density: float = Graphics.profile.scenery_density
	var asphalt := AssetLibrary.road("asphalt_track", "2k", 6.0, conditions.wetness, 1.0, 5.0)
	TrackBuilder._box(root, Vector3(TrackBuilder.ROAD_WIDTH, 0.04, length), Vector3(0, -0.02, center_z), asphalt)
	var concrete := AssetLibrary.wet(AssetLibrary.pbr("concrete_pavement", "1k", Vector3(0.25, 0.25, 0.25), true), conditions.wetness)
	for side in [-1.0, 1.0]:
		TrackBuilder._box(root, Vector3(TrackBuilder.SHOULDER, 0.05, length), Vector3(side * (EDGE + TrackBuilder.SHOULDER * 0.5), -0.02, center_z), concrete)
	var grass := AssetLibrary.wet(AssetLibrary.pbr("sparse_grass", "1k", Vector3(0.15, 0.15, 0.15), true), conditions.wetness * 0.4)
	TrackBuilder._box(root, Vector3(600, 0.1, length + 400), Vector3(0, -0.1, center_z), grass)
	TrackBuilder._markings(root, config, length, center_z, Color(0.92, 0.92, 0.9), false)
	TrackBuilder._rubber(root)
	TrackBuilder._barriers(root, length, center_z)
	TrackBuilder._light_towers(root, length, center_z, conditions)
	TrackBuilder._buildings(root, config, conditions)
	TrackBuilder._stands(root, -TrackBuilder.STAND_LENGTH * 0.5 - 10.0, density)
	TrackBuilder._stands(root, -config.distance_m + TrackBuilder.STAND_LENGTH * 0.5, density)
	TrackBuilder._props(root)
	var wall_x: float = EDGE + TrackBuilder.SHOULDER + 0.3
	for i in 14:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_banner(root, SPONSORS[i % SPONSORS.size()], Vector3(side * (wall_x - 0.32), 0.45, 30.0 - i * 26.0), side,
			Color.from_hsv(float(i % SPONSORS.size()) / SPONSORS.size(), 0.75, 0.55))
	# Público de pie tras el muro derecho, comisarios con chaleco, fotógrafos y juez de salida.
	_card_strip(root, CROWD_FENCE, 1.0, wall_x + 1.4, 32.0, -64.0, 2)
	_starter(root, Vector3(-EDGE - 1.2, 0, 2.5))


# ─────────────────────────────── Calle urbana nocturna ───────────────────────────────

static func urban_night(root: Node3D, config: RaceConfig, conditions: TrackConditions, length: float, center_z: float) -> void:
	var density: float = Graphics.profile.scenery_density
	var road := AssetLibrary.road("asphalt_02", "1k", 4.0, maxf(conditions.wetness, 0.3), 0.5)
	TrackBuilder._box(root, Vector3(TrackBuilder.ROAD_WIDTH, 0.04, length), Vector3(0, -0.02, center_z), road)
	var walk := AssetLibrary.wet(AssetLibrary.pbr("concrete_pavement", "1k", Vector3(0.3, 0.3, 0.3), true), conditions.wetness)
	var ground := AssetLibrary.pbr("cracked_concrete", "1k", Vector3(0.12, 0.12, 0.12), true)
	TrackBuilder._box(root, Vector3(400, 0.1, length + 300), Vector3(0, -0.1, center_z), ground)
	for side in [-1.0, 1.0]:
		TrackBuilder._box(root, Vector3(4.0, 0.15, length), Vector3(side * (EDGE + 2.0), 0.0, center_z), walk)
		TrackBuilder._box(root, Vector3(0.2, 0.17, length), Vector3(side * (EDGE + 0.1), 0.0, center_z), walk)
	TrackBuilder._markings(root, config, length, center_z, Color(0.85, 0.85, 0.8), false)
	_warehouses(root, config, 1.0)
	_warehouses(root, config, -1.0)
	_streetlights(root, length, center_z)
	_utility_poles(root, length, center_z)
	var cars: Array[Transform3D] = []
	var vans: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var z: float = 40.0
		while z > -config.distance_m - 120.0:
			var xf := Transform3D(Basis(Vector3.UP, side * 0.25 + PI * (0.0 if side > 0.0 else 1.0)), Vector3(side * (EDGE + 6.0), 0.08, z))
			(vans if TrackBuilder._rng.randf() < 0.2 else cars).append(xf)
			z -= TrackBuilder._rng.randf_range(5.5, 9.0)
	_kit(root, MeshKit.car(), cars, CAR_PAINT, 0.0, 1.0)
	_kit(root, MeshKit.van(), vans, CAR_PAINT, 0.0, 1.0)
	for side in [-1.0, 1.0]:
		_card_strip(root, CROWD_FENCE, side, side * (EDGE + 1.3), 36.0, -150.0, 2, 0.08)
		_card_strip(root, CROWD_FENCE, side, side * (EDGE + 1.3), -config.distance_m + 60.0, -config.distance_m - 40.0, 2, 0.08)
	_starter(root, Vector3(-EDGE - 1.0, 0.08, 2.5))


static func _warehouses(root: Node3D, config: RaceConfig, side: float) -> void:
	var brick := AssetLibrary.pbr("red_brick_03", "1k", Vector3(0.25, 0.25, 0.25), true)
	var rust := AssetLibrary.pbr("rusty_metal_02", "1k", Vector3(0.3, 0.3, 0.3), true)
	var window := StandardMaterial3D.new()
	window.albedo_color = Color(0.1, 0.08, 0.05)
	window.emission_enabled = true
	window.emission = Color(1.0, 0.7, 0.35)
	window.emission_energy_multiplier = 1.2
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.03, 0.035)
	var x0: float = EDGE + 12.0
	var z: float = 50.0
	while z > -config.distance_m - 260.0:
		var d: float = TrackBuilder._rng.randf_range(22.0, 40.0)
		var w: float = TrackBuilder._rng.randf_range(16.0, 26.0)
		var h: float = TrackBuilder._rng.randf_range(8.0, 16.0)
		var cx: float = side * (x0 + w * 0.5)
		var cz: float = z - d * 0.5
		TrackBuilder._box(root, Vector3(w, h, d), Vector3(cx, h * 0.5, cz), brick)
		TrackBuilder._box(root, Vector3(w + 0.6, 0.5, d + 0.6), Vector3(cx, h + 0.25, cz), dark)
		var face: float = side * x0 - side * 0.06
		TrackBuilder._box(root, Vector3(0.12, 4.2, 5.0), Vector3(face, 2.1, cz + d * 0.2), rust)
		for row in int(h / 4.0):
			for col in int(d / 5.0):
				if TrackBuilder._rng.randf() < 0.55:
					TrackBuilder._box(root, Vector3(0.1, 1.4, 2.2), Vector3(face, 5.5 + row * 3.6, z - 2.5 - col * 5.0), window if TrackBuilder._rng.randf() < 0.5 else dark)
		z -= d + TrackBuilder._rng.randf_range(2.0, 8.0)


static func _streetlights(root: Node3D, length: float, center_z: float) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.22, 0.23, 0.24)
	steel.metallic = 0.7
	steel.roughness = 0.45
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = SODIUM
	lamp.emission_enabled = true
	lamp.emission = SODIUM
	lamp.emission_energy_multiplier = 16.0
	var spacing: float = 28.0
	var count: int = int(length / spacing)
	for i in count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = center_z + length * 0.5 - (i + 0.5) * spacing
		var x: float = side * (EDGE + 3.6)
		TrackBuilder._cyl(root, 0.09, 0.14, 9.0, Vector3(x, 4.5, z), steel)
		TrackBuilder._box(root, Vector3(3.0, 0.12, 0.12), Vector3(x - side * 1.5, 8.9, z), steel)
		TrackBuilder._box(root, Vector3(0.9, 0.12, 0.4), Vector3(x - side * 2.9, 8.8, z), lamp)
		var light := SpotLight3D.new()
		light.position = Vector3(x - side * 2.9, 8.6, z)
		light.light_color = SODIUM
		light.light_energy = 9.0
		light.spot_range = 22.0
		light.spot_angle = 62.0
		light.spot_attenuation = 1.2
		light.shadow_enabled = Graphics.profile.night_light_shadows and i % 3 == 0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 70.0
		light.distance_fade_length = 40.0
		light.rotation_degrees.x = -90.0
		root.add_child(light)


static func _utility_poles(root: Node3D, length: float, center_z: float) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.14, 0.09)
	wood.roughness = 0.95
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.02, 0.02, 0.02)
	var spacing: float = 40.0
	var count: int = int(length / spacing)
	for side in [-1.0, 1.0]:
		var x: float = side * (EDGE + 9.5)
		for i in count:
			var z: float = center_z + length * 0.5 - (i + 0.5) * spacing
			TrackBuilder._cyl(root, 0.13, 0.16, 11.0, Vector3(x, 5.5, z), wood)
			TrackBuilder._box(root, Vector3(2.4, 0.14, 0.14), Vector3(x, 10.4, z), wood)
		for w in [-1.0, 0.0, 1.0]:
			TrackBuilder._box(root, Vector3(0.025, 0.025, count * spacing), Vector3(x + w * 1.05, 10.55 - absf(w) * 0.05, center_z), wire)


# ─────────────────────────────── Carretera del desierto ───────────────────────────────

static func desert_highway(root: Node3D, config: RaceConfig, conditions: TrackConditions, length: float, center_z: float) -> void:
	var density: float = Graphics.profile.scenery_density
	var road := AssetLibrary.road("asphalt_02", "1k", 4.0, conditions.wetness, 0.35)
	TrackBuilder._box(root, Vector3(TrackBuilder.ROAD_WIDTH, 0.04, length), Vector3(0, -0.02, center_z), road)
	var sand := AssetLibrary.pbr("aerial_sand", "1k", Vector3(0.08, 0.08, 0.08), true)
	TrackBuilder._box(root, Vector3(1600, 0.1, length + 1400), Vector3(0, -0.07, center_z), sand)
	TrackBuilder._markings(root, config, length, center_z, Color(0.95, 0.72, 0.1), true)
	# Las mesetas y cordilleras lejanas las dibuja el horizonte 360° (TrackBuilder._horizon).
	var scrub: Array[Transform3D] = []
	for i in int(900 * density):
		var x: float = TrackBuilder._rng.randf_range(14.0, 400.0) * (-1.0 if TrackBuilder._rng.randf() < 0.5 else 1.0)
		var s: float = TrackBuilder._rng.randf_range(0.4, 1.3)
		scrub.append(Transform3D(Basis(Vector3.UP, TrackBuilder._rng.randf() * TAU).scaled(Vector3(s, s * 0.55, s)), Vector3(x, 0.1 * s, TrackBuilder._rng.randf_range(center_z - length * 0.6, 120.0))))
	var bush := SphereMesh.new()
	bush.radius = 0.7
	bush.height = 1.1
	bush.radial_segments = 7
	bush.rings = 3
	var bush_mat := StandardMaterial3D.new()
	bush_mat.albedo_color = Color(0.32, 0.3, 0.17)
	bush_mat.roughness = 1.0
	var scrub_mmi := TrackBuilder._multimesh(root, bush, scrub)
	scrub_mmi.material_override = bush_mat
	scrub_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Vallas metálicas portátiles, público detrás y camionetas con gente en la caja.
	var fence: Array[Transform3D] = []
	var crowd: Array[Transform3D] = []
	var pickups: Array[Transform3D] = []
	var cars: Array[Transform3D] = []
	var bed_people: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var fx: float = side * (EDGE + 3.0)
		var zf: float = 40.0
		while zf > -config.distance_m - 30.0:
			if zf < -140.0 and zf > -config.distance_m + 70.0:
				fence.append(Transform3D(Basis(), Vector3(fx, 0, zf)))
			zf -= 2.5
		_card_strip(root, CROWD_FENCE, side, fx, 40.0, -140.0, 2)
		_card_strip(root, CROWD_FENCE, side, fx, -config.distance_m + 70.0, -config.distance_m - 30.0, 2)
		var zp: float = 30.0
		while zp > -config.distance_m - 60.0:
			var xf := Transform3D(Basis(Vector3.UP, side * PI * 0.5 + TrackBuilder._rng.randf_range(-0.2, 0.2)), Vector3(side * (EDGE + 11.0 + TrackBuilder._rng.randf_range(0, 3)), 0, zp))
			if TrackBuilder._rng.randf() < 0.6:
				pickups.append(xf)
				for k in 2:
					var local := Vector3(TrackBuilder._rng.randf_range(-0.5, 0.5), 1.12, -1.2 - k * 0.8)
					bed_people.append(_facing(xf * local, side))
			else:
				cars.append(xf)
			zp -= TrackBuilder._rng.randf_range(7.0, 12.0)
	_kit(root, _fence_mesh(), fence, PackedColorArray([Color(0.7, 0.72, 0.74)]), 0.0, 0.0)
	_kit(root, MeshKit.pickup(), pickups, CAR_PAINT, 0.0, 0.0)
	_kit(root, MeshKit.car(), cars, CAR_PAINT, 0.0, 0.0)
	crowd.append_array(bed_people)
	_crowd(root, crowd, 0.8, false)
	var cones: Array[Transform3D] = []
	for i in 16:
		cones.append(Transform3D(Basis(), Vector3((-1.0 if i % 2 == 0 else 1.0) * (EDGE + 0.6), 0, 6.0 - (i / 2) * 6.0)))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.17
	cone.height = 0.7
	cone.radial_segments = 10
	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color(1.0, 0.35, 0.02)
	cone_mat.roughness = 0.5
	var cmm := TrackBuilder._multimesh(root, cone, cones)
	cmm.material_override = cone_mat
	cmm.position.y = 0.35
	for p in [Vector3(-EDGE - 9.0, 0, 18.0), Vector3(EDGE + 9.0, 0, -6.0), Vector3(-EDGE - 9.0, 0, -config.distance_m + 20.0)]:
		_tent(root, p, Color(0.75, 0.12, 0.1) if p.x < 0.0 else Color(0.1, 0.25, 0.6))
	_starter(root, Vector3(-EDGE - 1.2, 0, 2.5))


static func _fence_mesh() -> ArrayMesh:
	var parts: Array[Dictionary] = []
	var rail := CylinderMesh.new()
	rail.top_radius = 0.02
	rail.bottom_radius = 0.02
	rail.height = 2.4
	rail.radial_segments = 6
	for y in [0.15, 1.05]:
		parts.append(MeshKit.part(rail, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0)), Color.WHITE, true, 0.35, 0.9))
	var bar := CylinderMesh.new()
	bar.top_radius = 0.01
	bar.bottom_radius = 0.01
	bar.height = 0.9
	bar.radial_segments = 4
	for i in 13:
		parts.append(MeshKit.part(bar, Transform3D(Basis(), Vector3(0, 0.6, -1.1 + i * 0.183)), Color.WHITE, true, 0.35, 0.9))
	var foot := BoxMesh.new()
	foot.size = Vector3(0.7, 0.04, 0.05)
	for z in [-1.1, 1.1]:
		parts.append(MeshKit.part(foot, Transform3D(Basis(), Vector3(0, 0.02, z)), Color.WHITE, true, 0.35, 0.9))
	return MeshKit.combine(parts)


static func _tent(root: Node3D, pos: Vector3, color: Color) -> void:
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = color
	canvas.roughness = 0.85
	var roof := PrismMesh.new()
	roof.size = Vector3(3.2, 0.7, 3.2)
	var mi := MeshInstance3D.new()
	mi.mesh = roof
	mi.material_override = canvas
	mi.position = pos + Vector3(0, 2.55, 0)
	root.add_child(mi)
	var leg := StandardMaterial3D.new()
	leg.albedo_color = Color(0.7, 0.7, 0.72)
	leg.metallic = 0.8
	for dx in [-1.5, 1.5]:
		for dz in [-1.5, 1.5]:
			TrackBuilder._cyl(root, 0.03, 0.03, 2.2, pos + Vector3(dx, 1.1, dz), leg)


# ─────────────────────────────── Aeropuerto abandonado ───────────────────────────────

static func airfield(root: Node3D, config: RaceConfig, conditions: TrackConditions, length: float, center_z: float) -> void:
	var density: float = Graphics.profile.scenery_density
	var slab := AssetLibrary.road("cracked_concrete", "1k", 5.0, conditions.wetness, 0.4)
	TrackBuilder._box(root, Vector3(TrackBuilder.ROAD_WIDTH, 0.04, length), Vector3(0, -0.02, center_z), slab)
	var apron := AssetLibrary.wet(AssetLibrary.pbr("cracked_concrete", "1k", Vector3(0.12, 0.12, 0.12), true), conditions.wetness)
	TrackBuilder._box(root, Vector3(60, 0.05, length + 100), Vector3(0, -0.04, center_z), apron)
	var grass := AssetLibrary.pbr("sparse_grass", "1k", Vector3(0.12, 0.12, 0.12), true)
	TrackBuilder._box(root, Vector3(900, 0.1, length + 800), Vector3(0, -0.1, center_z), grass)
	TrackBuilder._markings(root, config, length, center_z, Color(0.82, 0.82, 0.78), false)
	# Juntas entre losas y maleza creciendo en ellas.
	var joint := StandardMaterial3D.new()
	joint.albedo_color = Color(0.05, 0.05, 0.045)
	joint.roughness = 1.0
	var joints: Array[Transform3D] = []
	var weeds: Array[Transform3D] = []
	var z: float = 50.0
	while z > center_z - length * 0.5:
		joints.append(Transform3D(Basis(), Vector3(0, 0.002, z)))
		for k in 3:
			var x: float = TrackBuilder._rng.randf_range(-30.0, 30.0)
			if absf(x) > 4.2 or TrackBuilder._rng.randf() < 0.3:
				var s: float = TrackBuilder._rng.randf_range(0.3, 0.8)
				weeds.append(Transform3D(Basis(Vector3.UP, TrackBuilder._rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), Vector3(x, 0.0, z)))
		z -= 6.0
	var joint_mesh := BoxMesh.new()
	joint_mesh.size = Vector3(60.0, 0.004, 0.06)
	TrackBuilder._multimesh(root, joint_mesh, joints).material_override = joint
	var weed := SphereMesh.new()
	weed.radius = 0.35
	weed.height = 0.5
	weed.radial_segments = 6
	weed.rings = 3
	var weed_mat := StandardMaterial3D.new()
	weed_mat.albedo_color = Color(0.22, 0.3, 0.12)
	weed_mat.roughness = 1.0
	TrackBuilder._multimesh(root, weed, weeds).material_override = weed_mat
	var rust := AssetLibrary.pbr("rusty_metal_02", "1k", Vector3(0.12, 0.12, 0.12), true)
	for spec in [Vector3(58, 0, 10), Vector3(62, 0, -70), Vector3(58, 0, -150), Vector3(-64, 0, -260)]:
		_hangar(root, spec, rust)
	_control_tower(root, Vector3(-48, 0, -120))
	var planes: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, 2.4), Vector3(38, 0, -40)), Transform3D(Basis(Vector3.UP, -0.7), Vector3(-36, 0, -200)),
		Transform3D(Basis(Vector3.UP, 1.9), Vector3(40, 0, -230))]
	_kit(root, MeshKit.light_aircraft(), planes, PackedColorArray([Color(0.9, 0.88, 0.8), Color(0.75, 0.8, 0.85)]), 0.0, 0.0)
	var rails: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var zr: float = 40.0
		while zr > -config.distance_m - 60.0:
			if zr < -70.0 and zr > -config.distance_m + 40.0:
				rails.append(Transform3D(Basis(), Vector3(side * (EDGE + 4.0), 0, zr)))
			zr -= 4.0
		_card_strip(root, CROWD_RAIL, side, side * (EDGE + 4.0), 40.0, -70.0, 1)
		_card_strip(root, CROWD_RAIL, side, side * (EDGE + 4.0), -config.distance_m + 40.0, -config.distance_m - 60.0, 1)
	_kit(root, _guardrail_mesh(), rails, PackedColorArray([Color(0.55, 0.35, 0.22), Color(0.45, 0.3, 0.2)]), 0.0, 0.0)
	# Grupos de aficionados, furgonetas de equipos, sillas plegables y generadores del árbol portátil.
	var crowd: Array[Transform3D] = []
	var vans: Array[Transform3D] = []
	var chairs: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var zc: float = 30.0
		while zc > -config.distance_m - 20.0:
			var center := Vector3(side * (EDGE + 6.5 + TrackBuilder._rng.randf_range(0, 2)), 0, zc)
			for k in 3:
				chairs.append(Transform3D(Basis(Vector3.UP, side * PI * 0.5), center + Vector3(side * 1.8, 0, -1.5 + k * 1.2)))
			vans.append(Transform3D(Basis(Vector3.UP, TrackBuilder._rng.randf_range(-0.3, 0.3)), center + Vector3(side * 6.0, 0, 0)))
			zc -= TrackBuilder._rng.randf_range(28.0, 45.0)
	_kit(root, MeshKit.van(), vans, CAR_PAINT, 0.0, 0.0)
	_kit(root, _chair_mesh(), chairs, PackedColorArray([Color(0.1, 0.25, 0.5), Color(0.5, 0.1, 0.1), Color(0.15, 0.15, 0.15)]), 0.0, 0.0)
	var genset := StandardMaterial3D.new()
	genset.albedo_color = Color(0.85, 0.6, 0.05)
	genset.roughness = 0.5
	for i in 2:
		TrackBuilder._box(root, Vector3(0.7, 0.6, 1.0), Vector3(-EDGE - 3.0 - i * 1.0, 0.3, 4.0), genset)
	_starter(root, Vector3(-EDGE - 1.2, 0, 2.5))


static func _hangar(root: Node3D, pos: Vector3, rust: StandardMaterial3D) -> void:
	var arch := CylinderMesh.new()
	arch.top_radius = 12.0
	arch.bottom_radius = 12.0
	arch.height = 36.0
	arch.radial_segments = 24
	var mi := MeshInstance3D.new()
	mi.mesh = arch
	mi.material_override = rust
	mi.position = pos + Vector3(signf(pos.x) * 18.0, -2.0, 0)
	mi.rotation.z = PI * 0.5
	root.add_child(mi)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.02, 0.02)
	TrackBuilder._box(root, Vector3(0.2, 7.0, 13.0), Vector3(pos.x - signf(pos.x) * 0.05, 3.5, pos.z), dark)


static func _control_tower(root: Node3D, pos: Vector3) -> void:
	var concrete := AssetLibrary.pbr("cracked_concrete", "1k", Vector3(0.2, 0.2, 0.2), true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06, 0.08, 0.09)
	glass.metallic = 0.5
	glass.roughness = 0.15
	TrackBuilder._box(root, Vector3(5, 18, 5), pos + Vector3(0, 9, 0), concrete)
	TrackBuilder._box(root, Vector3(7.5, 3.2, 7.5), pos + Vector3(0, 19.6, 0), glass)
	TrackBuilder._box(root, Vector3(8.4, 0.5, 8.4), pos + Vector3(0, 21.4, 0), concrete)
	TrackBuilder._box(root, Vector3(14, 5, 10), pos + Vector3(-8, 2.5, 0), concrete)


static func _guardrail_mesh() -> ArrayMesh:
	var parts: Array[Dictionary] = []
	var beam := BoxMesh.new()
	beam.size = Vector3(0.08, 0.32, 4.0)
	parts.append(MeshKit.part(beam, Transform3D(Basis(), Vector3(0, 0.6, 0)), Color.WHITE, true, 0.75, 0.6))
	var post := BoxMesh.new()
	post.size = Vector3(0.12, 0.75, 0.12)
	parts.append(MeshKit.part(post, Transform3D(Basis(), Vector3(0.1, 0.375, 0)), Color(0.3, 0.2, 0.14), false, 0.8, 0.5))
	return MeshKit.combine(parts)


static func _chair_mesh() -> ArrayMesh:
	var parts: Array[Dictionary] = []
	var seat := BoxMesh.new()
	seat.size = Vector3(0.48, 0.04, 0.45)
	parts.append(MeshKit.part(seat, Transform3D(Basis(), Vector3(0, 0.45, 0)), Color.WHITE, true, 0.8))
	var back := BoxMesh.new()
	back.size = Vector3(0.48, 0.45, 0.04)
	parts.append(MeshKit.part(back, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.72, 0.24)), Color.WHITE, true, 0.8))
	var leg := BoxMesh.new()
	leg.size = Vector3(0.03, 0.62, 0.03)
	for x in [-0.22, 0.22]:
		for a in [-0.5, 0.5]:
			parts.append(MeshKit.part(leg, Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0.28, 0)), Color(0.6, 0.6, 0.62), false, 0.4, 0.8))
	return MeshKit.combine(parts)


# ─────────────────────────────── Comunes ───────────────────────────────

## Público instanciado (dos poses). cheer anima saltos y brazos; phones añade pantallas/flashes nocturnos.
static func _crowd(root: Node3D, xforms: Array[Transform3D], cheer: float, phones: bool, palette: PackedColorArray = CLOTHES) -> void:
	var up: Array[Transform3D] = []
	var down: Array[Transform3D] = []
	var screens: Array[Transform3D] = []
	for xf in xforms:
		if cheer > 0.0 and TrackBuilder._rng.randf() < 0.4:
			up.append(xf)
			if phones and TrackBuilder._rng.randf() < 0.5:
				var arm := Basis(Vector3.BACK, 2.75)
				screens.append(Transform3D(xf.basis * Basis(Vector3.UP, PI), xf * (Vector3(0.23, 1.42, 0) + arm * Vector3(0, -0.72, 0))))
		else:
			down.append(xf)
	# Sin sombras propias y con distancia de dibujado limitada: el público es lo más numeroso de la escena.
	for first in [_kit(root, MeshKit.person(true), up, palette, cheer, 0.0), _kit(root, MeshKit.person(false), down, palette, cheer * 0.4, 0.0)]:
		for mmi in first.get_parent().get_children():
			(mmi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mmi as GeometryInstance3D).visibility_range_end = 260.0
	if not screens.is_empty():
		var quad := QuadMesh.new()
		quad.size = Vector2(0.07, 0.12)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/phone_flash.gdshader")
		for mmi in _kit(root, quad, screens, PackedColorArray([Color.WHITE]), 0.0, 0.0).get_parent().get_children():
			(mmi as GeometryInstance3D).material_override = mat
			(mmi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Instancias en trozos de CHUNK_M metros: cada trozo se descarta fuera de cámara y elige su LOD.
static func _kit(root: Node3D, mesh: Mesh, xforms: Array[Transform3D], palette: PackedColorArray, cheer: float, emission: float) -> MultiMeshInstance3D:
	var buckets: Dictionary = {}
	for xf in xforms:
		var key: int = floori(xf.origin.z / CHUNK_M)
		if not buckets.has(key):
			buckets[key] = [] as Array[Transform3D]
		(buckets[key] as Array[Transform3D]).append(xf)
	var first: MultiMeshInstance3D = null
	var group := Node3D.new()
	root.add_child(group)
	var mat := MeshKit.material(cheer, emission)
	for key in buckets:
		var mmi := _kit_chunk(group, mesh, buckets[key], palette, mat)
		if first == null:
			first = mmi
	return first if first != null else _kit_chunk(group, mesh, [] as Array[Transform3D], palette, mat)


static func _kit_chunk(root: Node3D, mesh: Mesh, xforms: Array[Transform3D], palette: PackedColorArray, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		var c: Color = palette[TrackBuilder._rng.randi() % palette.size()]
		c.a = TrackBuilder._rng.randf()
		mm.set_instance_custom_data(i, Color(c.srgb_to_linear(), c.a))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	root.add_child(mmi)
	return mmi


## Personal de pista fotorrealista (impostores que giran hacia la cámara): juez de salida con
## bandera a cuadros, mecánicos junto a la línea y fotógrafo en el primer tramo.
static func _starter(root: Node3D, pos: Vector3) -> void:
	_staff(root, STAFF_FLAG, 2.45, pos, 7.0)
	_staff(root, STAFF_MECH_A, 1.7, Vector3(EDGE + 1.6, pos.y, 1.0))
	_staff(root, STAFF_MECH_B, 1.8, Vector3(-EDGE - 2.2, pos.y, -2.5))
	for p in [Vector3(EDGE + 1.3, pos.y, -20.0), Vector3(-EDGE - 1.4, pos.y, -26.0)]:
		_staff(root, STAFF_PHOTO, 1.75, p)
		var flash := PhotoFlash.new()
		flash.position = p + Vector3(-signf(p.x) * 0.3, 1.55, -0.2)
		root.add_child(flash)


static func _staff(root: Node3D, path: String, height: float, pos: Vector3, excite: float = 1.0) -> void:
	var tex: Texture2D = load(path)
	var quad := QuadMesh.new()
	quad.size = Vector2(height * tex.get_width() / tex.get_height(), height)
	quad.center_offset = Vector3(0, height * 0.5, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	var mat := _card_material(tex, true, 0.006)
	mat.set_shader_parameter("excite_gain", excite)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Franja de público fotorrealista (impostores) a lo largo de la pista, mirando hacia ella.
## rows > 1 añade filas escalonadas detrás, espejadas y desplazadas, para dar volumen.
static func _card_strip(root: Node3D, path: String, side: float, x: float, z_from: float, z_to: float, rows: int, y: float = 0.0) -> void:
	var tex: Texture2D = load(path)
	var spec: Vector2 = CARD_HEIGHT[path]
	var height: float = spec.x
	var width: float = height * tex.get_width() / tex.get_height()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.center_offset = Vector3(0, height * 0.5 - spec.y, 0)
	var xforms: Array[Transform3D] = []
	var custom: PackedColorArray = []
	for row in rows:
		var z: float = z_from - row * width * 0.5
		while z - width * 0.5 > z_to:
			var basis := Basis(Vector3.UP, -side * PI * 0.5).scaled(Vector3.ONE * (1.0 + row * 0.04))
			xforms.append(Transform3D(basis, Vector3(x + side * row * 0.9, y, z - width * 0.5)))
			custom.append(Color(TrackBuilder._rng.randf(), 1.0 if (row + xforms.size()) % 2 == 0 else 0.0, 0, 0))
			z -= width * 0.97
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_custom_data(i, custom[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _card_material(tex, false, 0.03)
	root.add_child(mmi)


static func _card_material(tex: Texture2D, billboard: bool, sway: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/crowd_card.gdshader")
	m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("billboard", billboard)
	m.set_shader_parameter("sway", sway)
	return m


static func _banner(root: Node3D, text: String, pos: Vector3, side: float, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	var board := TrackBuilder._box(root, Vector3(0.03, 0.62, 6.0), pos, mat)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.outline_size = 0
	label.modulate = Color.WHITE
	label.position = Vector3(-side * 0.02, 0, 0)
	label.rotation.y = -side * PI * 0.5
	board.add_child(label)


## Persona en pos mirando hacia la pista (side = lado de la pista donde está).
static func _facing(pos: Vector3, side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, side * PI * 0.5 + TrackBuilder._rng.randf_range(-0.35, 0.35)), pos)


static func _spread(z_from: float, z_to: float, count: int) -> Array[float]:
	var out: Array[float] = []
	for i in count:
		out.append(lerpf(z_from, z_to, (i + TrackBuilder._rng.randf()) / maxf(count, 1)))
	return out
