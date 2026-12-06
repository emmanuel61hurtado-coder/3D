class_name Showroom
extends RefCounted
## Escenario de exhibición (menú y garaje): fondo, luces y plataforma.

const PLATFORM_RADIUS: float = 2.2


static func build(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = UITheme.GRAPHITE
	env.environment.ambient_light_color = UITheme.STEEL
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	root.add_child(env)
	var key := SpotLight3D.new()
	key.position = Vector3(2, 4, 2)
	key.spot_range = 12.0
	key.light_energy = 8.0
	key.shadow_enabled = true
	root.add_child(key)
	key.look_at(Vector3.ZERO)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 140, 0)
	fill.light_energy = 0.4
	root.add_child(fill)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2, 1.5, -2)
	rim.light_color = UITheme.RED
	rim.light_energy = 3.0
	root.add_child(rim)
	var platform := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = PLATFORM_RADIUS
	cyl.bottom_radius = PLATFORM_RADIUS
	cyl.height = 0.05
	platform.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = UITheme.STEEL.darkened(0.4)
	mat.metallic = 0.6
	mat.roughness = 0.3
	platform.material_override = mat
	platform.position.y = -0.03
	root.add_child(platform)
