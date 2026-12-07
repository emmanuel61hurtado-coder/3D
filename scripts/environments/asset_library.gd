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


## Variante mojada: más oscura y lisa (reflejos con SSR en perfiles que lo permiten).
static func wet(base: StandardMaterial3D, wetness: float) -> StandardMaterial3D:
	if wetness <= 0.0:
		return base
	var m: StandardMaterial3D = base.duplicate()
	m.albedo_color = Color.WHITE.darkened(0.45 * wetness)
	m.roughness = lerpf(1.0, 0.12, wetness)
	m.metallic_specular = lerpf(0.5, 0.9, wetness)
	return m
