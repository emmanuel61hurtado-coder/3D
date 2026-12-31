class_name GarageRoom
extends RefCounted
## Taller de exhibición fotorrealista para el garaje: suelo de hormigón pulido (reflejos SSR + sonda),
## paredes de chapa y metal, techo con paneles LED, estantería de neumáticos, armarios de herramientas,
## bidones y plataforma giratoria con anillo rojo. Texturas PBR CC0 de assets/ (ver ASSETS.md).

const W: float = 14.0
const D: float = 11.0
const H: float = 4.6
const PLATFORM_RADIUS: float = 1.9


static func build(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.025)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.65)
	e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	Graphics.configure(e)
	e.tonemap_exposure = 1.35
	env.environment = e
	env.camera_attributes = Graphics.camera_attributes()
	root.add_child(env)
	# Suelo pulido (resina sobre hormigón): mismo PBR con rugosidad baja y tono grafito.
	var floor_mat: StandardMaterial3D = AssetLibrary.pbr("concrete_pavement", "1k", Vector3(0.35, 0.35, 0.35), true).duplicate()
	floor_mat.albedo_color = Color(0.42, 0.43, 0.46)
	floor_mat.roughness = 0.38
	floor_mat.clearcoat_enabled = true
	floor_mat.clearcoat = 0.6
	floor_mat.clearcoat_roughness = 0.15
	_box(root, Vector3(W, 0.1, D), Vector3(0, -0.05, 0), floor_mat)
	# Paredes: fondo de chapa ondulada, laterales de placa metálica, techo oscuro.
	var iron: StandardMaterial3D = AssetLibrary.pbr("corrugated_iron", "1k", Vector3(0.4, 0.4, 0.4), true).duplicate()
	iron.albedo_color = Color(0.32, 0.34, 0.38)
	var plate: StandardMaterial3D = AssetLibrary.pbr("metal_plate", "1k", Vector3(0.5, 0.5, 0.5), true).duplicate()
	plate.albedo_color = Color(0.45, 0.46, 0.5)
	_box(root, Vector3(W, H, 0.2), Vector3(0, H * 0.5, -D * 0.5), iron)
	_box(root, Vector3(0.2, H, D), Vector3(-W * 0.5, H * 0.5, 0), plate)
	_box(root, Vector3(0.2, H, D), Vector3(W * 0.5, H * 0.5, 0), plate)
	_box(root, Vector3(W, 0.2, D), Vector3(0, H, 0), _flat(Color(0.05, 0.05, 0.06), 0.8))
	# Zócalo rojo y franja LED a lo largo del fondo (identidad del juego).
	_box(root, Vector3(W, 0.6, 0.05), Vector3(0, 0.3, -D * 0.5 + 0.13), _flat(Color(0.35, 0.03, 0.05), 0.4, 0.3))
	_box(root, Vector3(W, 0.04, 0.04), Vector3(0, 2.6, -D * 0.5 + 0.14), _glow(Color(1.0, 0.1, 0.12), 6.0))
	var sign := Label3D.new()
	sign.text = "CUARTO DE MILLA  ·  RACE GARAGE"
	sign.font_size = 96
	sign.pixel_size = 0.0022
	sign.modulate = Color(0.95, 0.95, 0.97)
	sign.outline_size = 0
	sign.position = Vector3(0, 3.5, -D * 0.5 + 0.12)
	root.add_child(sign)
	# Paneles LED del techo con luz real.
	for x in [-3.5, 0.0, 3.5]:
		for z in [-2.5, 1.5]:
			_box(root, Vector3(1.6, 0.03, 0.5), Vector3(x, H - 0.12, z), _glow(Color(1, 0.97, 0.92), 5.0))
	var top := SpotLight3D.new()
	top.position = Vector3(0, H - 0.2, 0)
	top.rotation_degrees.x = -90
	top.spot_angle = 50
	top.spot_range = 8
	top.light_energy = 6
	top.shadow_enabled = true
	root.add_child(top)
	_dust(root)
	var key := SpotLight3D.new()
	key.position = Vector3(2.8, 3.4, 3.2)
	key.spot_range = 12
	key.spot_angle = 30
	key.light_energy = 9
	key.shadow_enabled = true
	root.add_child(key)
	key.look_at(Vector3(0, 0.6, 0))
	for side in [-1.0, 1.0]:
		var rim := SpotLight3D.new()
		rim.position = Vector3(side * 3.0, 2.6, -3.0)
		rim.light_color = Color(1.0, 0.25, 0.25) if side < 0 else Color(0.75, 0.85, 1.0)
		rim.light_energy = 3
		rim.spot_range = 9
		rim.spot_angle = 35
		root.add_child(rim)
		rim.look_at(Vector3(0, 0.7, 0))
	# Plataforma giratoria con anillo luminoso.
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = PLATFORM_RADIUS
	cyl.bottom_radius = PLATFORM_RADIUS + 0.05
	cyl.height = 0.08
	cyl.radial_segments = 64
	disc.mesh = cyl
	disc.material_override = _flat(Color(0.2, 0.2, 0.22), 0.55, 0.7)
	disc.position.y = 0.04
	root.add_child(disc)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = PLATFORM_RADIUS + 0.02
	torus.outer_radius = PLATFORM_RADIUS + 0.07
	torus.rings = 64
	ring.mesh = torus
	ring.material_override = _glow(Color(1.0, 0.08, 0.1), 4.0)
	ring.position.y = 0.05
	ring.scale.y = 0.4
	root.add_child(ring)
	# Estantería de neumáticos (pared derecha).
	var shelf_mat := _flat(Color(0.12, 0.12, 0.13), 0.5, 0.8)
	var tyre: Mesh = AssetLibrary.mesh("old_tyre")
	var tx: float = W * 0.5 - 0.45
	for level in 3:
		var y: float = 0.5 + level * 1.0
		_box(root, Vector3(0.6, 0.04, 6.0), Vector3(tx, y, -1.5), shelf_mat)
		for i in 7:
			var t := MeshInstance3D.new()
			t.mesh = tyre
			t.position = Vector3(tx, y + 0.02, -4.2 + i * 0.85 + (level % 2) * 0.2)
			t.rotation_degrees = Vector3(0, 0, 90)
			t.scale = Vector3.ONE * 0.95
			root.add_child(t)
	for z in [-4.5, 1.5]:
		_box(root, Vector3(0.05, 3.0, 0.05), Vector3(tx - 0.28, 1.5, z), shelf_mat)
	# Armarios de herramientas rojos (pared izquierda) con cajones y encimera.
	var cab := _flat(Color(0.55, 0.04, 0.06), 0.3, 0.6)
	var handle := _flat(Color(0.8, 0.8, 0.82), 0.2, 1.0)
	for i in 3:
		var z: float = -3.8 + i * 1.25
		_box(root, Vector3(0.6, 1.0, 1.2), Vector3(-W * 0.5 + 0.45, 0.5, z), cab)
		for d in 4:
			_box(root, Vector3(0.02, 0.02, 0.5), Vector3(-W * 0.5 + 0.76, 0.2 + d * 0.22, z), handle)
	_box(root, Vector3(0.66, 0.04, 3.8), Vector3(-W * 0.5 + 0.45, 1.02, -2.55), _flat(Color(0.3, 0.3, 0.32), 0.35, 0.9))
	var board := _flat(Color(0.18, 0.18, 0.2), 0.7)
	_box(root, Vector3(0.04, 1.2, 3.8), Vector3(-W * 0.5 + 0.13, 1.9, -2.55), board)
	# Bidones en la esquina del fondo.
	var barrel: Mesh = AssetLibrary.mesh("barrel_03")
	for p in [Vector3(-5.6, 0, 3.8), Vector3(-5.0, 0, 4.2), Vector3(5.8, 0, 4.0)]:
		var b := MeshInstance3D.new()
		b.mesh = barrel
		b.position = p
		b.rotation.y = p.x
		root.add_child(b)
	# Relleno de sala: bañadores de pared para que el taller se lea (sin sombras, baratos).
	for p in [Vector3(-5, 3.6, -3.5), Vector3(5, 3.6, -3.5), Vector3(-5, 3.6, 3), Vector3(5, 3.6, 3), Vector3(0, 3.6, -4.5)]:
		var o := OmniLight3D.new()
		o.position = p
		o.omni_range = 7.0
		o.light_energy = 1.6
		o.light_color = Color(1.0, 0.96, 0.9)
		root.add_child(o)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(W - 0.4, H - 0.1, D - 0.4)
	probe.position = Vector3(0, H * 0.5, 0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	root.add_child(probe)


static func _box(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)


static func _flat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Motas de polvo en suspensión bajo los focos: partículas GPU diminutas, lentas y con brillo suave.
static func _dust(root: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.amount = roundi(260 * Graphics.profile.particle_ratio)
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(Vector3(-5, 0, -4), Vector3(10, H, 8))
	p.position = Vector3(0, H * 0.5, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(4.5, H * 0.45, 3.5)
	pm.gravity = Vector3(0, -0.004, 0)
	pm.initial_velocity_min = 0.005
	pm.initial_velocity_max = 0.03
	pm.direction = Vector3(0.3, 0.1, 0.2)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 1))
	fade.add_point(0.8, Color(1, 1, 1, 1))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.006, 0.006)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.95, 0.85, 0.55)
	quad.material = m
	p.draw_pass_1 = quad
	root.add_child(p)
