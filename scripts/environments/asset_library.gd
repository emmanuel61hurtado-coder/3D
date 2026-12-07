class_name AssetLibrary
extends RefCounted
## Acceso cacheado a modelos y materiales PBR de assets/ (Poly Haven, CC0; ver ASSETS.md).

const MODEL_PATH: String = "res://assets/models/%s/%s_1k.gltf"
const TEXTURE_PATH: String = "res://assets/textures/%s/%s_%s_%s.jpg"

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


## Primera malla de un modelo glTF (con sus materiales embebidos).
static func mesh(model: String) -> Mesh:
	if not _meshes.has(model):
		var scene: Node = (load(MODEL_PATH % [model, model]) as PackedScene).instantiate()
		var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		_meshes[model] = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
		scene.free()
	return _meshes[model]


## Material PBR completo (albedo, normal, rugosidad, AO) con escala UV o triplanar.
static func pbr(texture: String, res: String, uv_scale: Vector3 = Vector3.ONE, triplanar: bool = false) -> StandardMaterial3D:
	var key: String = "%s|%s|%s|%s" % [texture, res, uv_scale, triplanar]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEXTURE_PATH % [texture, texture, "diff", res])
	m.normal_enabled = true
	m.normal_texture = load(TEXTURE_PATH % [texture, texture, "nor_gl", res])
	m.roughness_texture = load(TEXTURE_PATH % [texture, texture, "rough", res])
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	var ao_path: String = TEXTURE_PATH % [texture, texture, "ao", res]
	if ResourceLoader.exists(ao_path):
		m.ao_enabled = true
		m.ao_texture = load(ao_path)
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_scale = uv_scale
	m.uv1_triplanar = triplanar
	m.uv1_world_triplanar = triplanar
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = m
	return m


## Superficie de carrera con el shader anti-repetición (ver shaders/road.gdshader).
static func road(texture: String, res: String, tile_m: float, wetness: float, rubber: float, gain: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/road.gdshader")
	m.set_shader_parameter("albedo_tex", load(TEXTURE_PATH % [texture, texture, "diff", res]))
	m.set_shader_parameter("normal_tex", load(TEXTURE_PATH % [texture, texture, "nor_gl", res]))
	m.set_shader_parameter("rough_tex", load(TEXTURE_PATH % [texture, texture, "rough", res]))
	var ao_path: String = TEXTURE_PATH % [texture, texture, "ao", res]
	if ResourceLoader.exists(ao_path):
		m.set_shader_parameter("ao_tex", load(ao_path))
	m.set_shader_parameter("noise_tex", grime_texture())
	m.set_shader_parameter("tile_m", tile_m)
	m.set_shader_parameter("lane_x", TrackBuilder.LANE_OFFSET)
	m.set_shader_parameter("wetness", wetness)
	m.set_shader_parameter("rubber", rubber)
	m.set_shader_parameter("albedo_gain", gain)
	return m


## Variante mojada: más oscura y lisa (reflejos con SSR en perfiles que lo permiten).
static func wet(base: StandardMaterial3D, wetness: float) -> StandardMaterial3D:
	if wetness <= 0.0:
		return base
	var m: StandardMaterial3D = base.duplicate()
	m.albedo_color = Color.WHITE.darkened(0.45 * wetness)
	m.roughness = lerpf(1.0, 0.12, wetness)
	m.metallic_specular = lerpf(0.5, 0.9, wetness)
	return m


static var _grime: NoiseTexture2D
static var _grime_normal: NoiseTexture2D


## Ruido tileable compartido para suciedad y micro-variación de rugosidad.
static func grime_texture() -> NoiseTexture2D:
	if _grime == null:
		_grime = _noise(false)
	return _grime


static func _noise(normal: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.as_normal_map = normal
	t.bump_strength = 4.0
	return t


## Envejece los materiales lisos sin texturas (pintura, acero, plástico): rugosidad variable,
## micro-relieve y sin brillo plástico uniforme. Las luces emisivas y los materiales PBR no se tocan.
static func weather_all(root: Node) -> void:
	if _grime_normal == null:
		_grime_normal = _noise(true)
	var done: Dictionary = {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var mat := (node as GeometryInstance3D).material_override as StandardMaterial3D
		if mat == null or done.has(mat) or mat.albedo_texture != null or mat.emission_enabled or mat.vertex_color_use_as_albedo:
			continue
		done[mat] = true
		mat.roughness_texture = grime_texture()
		mat.roughness = clampf(mat.roughness + 0.25, 0.3, 1.0)
		mat.normal_enabled = true
		mat.normal_texture = _grime_normal
		mat.normal_scale = 0.35
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
