class_name Atmosphere
extends RefCounted
## Cielo HDRI, sol/luna, exposición, niebla y efectos de pantalla según condiciones y perfil gráfico.


static func build(root: Node3D, conditions: TrackConditions) -> DirectionalLight3D:
	var env := Environment.new()
	var sky := Sky.new()
	if Graphics.profile.volumetric_clouds and conditions.time_of_day != TrackConditions.TimeOfDay.NIGHT:
		# Nubes volumétricas sobre el HDRI; más cubierto y gris con mal tiempo.
		var cm := ShaderMaterial.new()
		cm.shader = load("res://shaders/sky_clouds.gdshader")
		cm.set_shader_parameter("panorama", load(conditions.sky_path))
		cm.set_shader_parameter("sky_energy", conditions.sky_energy)
		var bad: bool = conditions.weather != TrackConditions.Weather.CLEAR
		cm.set_shader_parameter("coverage", 0.72 if bad else 0.42)
		cm.set_shader_parameter("cloud_tint", Vector3(0.62, 0.64, 0.68) if bad else Vector3(1.0, 1.0, 1.0))
		cm.set_shader_parameter("steps", 32 if Graphics.profile.sdfgi else 24)
		sky.sky_material = cm
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	else:
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = load(conditions.sky_path)
		sky_mat.energy_multiplier = conditions.sky_energy
		sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_exposure = conditions.exposure
	env.fog_enabled = conditions.fog_density > 0.0
	env.fog_density = conditions.fog_density
	env.fog_light_color = conditions.sun_color.lerp(Color(0.6, 0.65, 0.72), 0.6)
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.8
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
	world.camera_attributes = Graphics.camera_attributes()
	root.add_child(world)
	Graphics.add_lens(root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-conditions.sun_elevation_deg, conditions.sun_azimuth_deg, 0)
	sun.light_color = conditions.sun_color
	sun.light_energy = conditions.sun_energy
	sun.shadow_enabled = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	Graphics.configure_light(sun)
	root.add_child(sun)
	return sun
