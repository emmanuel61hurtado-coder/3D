class_name Atmosphere
extends RefCounted
## Cielo HDRI, sol/luna, exposición, niebla y efectos de pantalla según condiciones y perfil gráfico.


static func build(root: Node3D, conditions: TrackConditions) -> DirectionalLight3D:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load(conditions.sky_path)
	sky_mat.energy_multiplier = conditions.sky_energy
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = conditions.exposure
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = conditions.fog_density > 0.0
	env.fog_density = conditions.fog_density
	env.fog_light_color = conditions.sun_color.lerp(Color(0.6, 0.65, 0.72), 0.6)
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.25
	env.volumetric_fog_density = conditions.volumetric_density
	env.volumetric_fog_albedo = Color(0.85, 0.87, 0.9)
	env.volumetric_fog_length = 120.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.05 if conditions.weather == TrackConditions.Weather.CLEAR else 0.85
	Graphics.configure(env)
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-conditions.sun_elevation_deg, conditions.sun_azimuth_deg, 0)
	sun.light_color = conditions.sun_color
	sun.light_energy = conditions.sun_energy
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	Graphics.configure_light(sun)
	root.add_child(sun)
	return sun
