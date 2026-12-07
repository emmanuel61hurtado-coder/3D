extends Node
## Gestor gráfico (autoload): perfil activo y su aplicación al viewport y a cada Environment.

signal profile_changed

const PROFILES: PackedStringArray = ["pc_low", "pc_medium", "pc_high", "pc_ultra", "android_low", "android_medium", "android_high"]
const PROFILE_PATH: String = "res://data/quality/%s.tres"
const DEFAULT_PC: int = 1
const DEFAULT_MOBILE: int = 5

var profile: QualityProfile
var profile_index: int


func _ready() -> void:
	var saved: int = SaveManager.settings.get("quality", -1)
	set_profile(saved if saved >= 0 and saved < PROFILES.size() else (DEFAULT_MOBILE if OS.has_feature("mobile") else DEFAULT_PC))


## Perfiles disponibles en esta plataforma.
func available() -> PackedInt32Array:
	var out: PackedInt32Array = []
	var mobile: bool = OS.has_feature("mobile")
	for i in PROFILES.size():
		if (load(PROFILE_PATH % PROFILES[i]) as QualityProfile).for_mobile == mobile or OS.has_feature("editor"):
			out.append(i)
	return out


func set_profile(index: int) -> void:
	profile_index = index
	profile = load(PROFILE_PATH % PROFILES[index])
	var vp: Viewport = get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if profile.use_fsr and not profile.for_mobile else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = profile.render_scale
	vp.msaa_3d = profile.msaa
	vp.use_taa = profile.taa
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if profile.fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = profile.mesh_lod_threshold
	vp.anisotropic_filtering_level = _aniso(profile.anisotropic_filter)
	RenderingServer.directional_shadow_atlas_set_size(profile.shadow_atlas_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if profile.soft_shadows else RenderingServer.SHADOW_QUALITY_HARD)
	SaveManager.settings["quality"] = index
	SaveManager.save()
	profile_changed.emit()


## Activa en el Environment solo los efectos que permite el perfil.
func configure(env: Environment) -> void:
	env.ssao_enabled = profile.ssao
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssil_enabled = profile.ssil
	env.sdfgi_enabled = profile.sdfgi
	env.ssr_enabled = profile.ssr
	env.ssr_max_steps = 48
	env.volumetric_fog_enabled = profile.volumetric_fog and env.volumetric_fog_density > 0.0
	env.glow_enabled = profile.glow


func configure_light(light: DirectionalLight3D) -> void:
	light.directional_shadow_max_distance = profile.shadow_distance_m


func _aniso(level: int) -> Viewport.AnisotropicFiltering:
	match level:
		16: return Viewport.ANISOTROPY_16X
		8: return Viewport.ANISOTROPY_8X
		4: return Viewport.ANISOTROPY_4X
		2: return Viewport.ANISOTROPY_2X
	return Viewport.ANISOTROPY_DISABLED
