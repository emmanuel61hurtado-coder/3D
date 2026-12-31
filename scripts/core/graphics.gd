extends Node
## Gestor gráfico (autoload): perfil activo y su aplicación al viewport y a cada Environment.

signal profile_changed

const PROFILES: PackedStringArray = ["pc_low", "pc_medium", "pc_high", "pc_ultra", "android_low", "android_medium", "android_high", "pc_cinematic"]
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
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH if profile.soft_shadows else RenderingServer.SHADOW_QUALITY_HARD)
	# Efectos de pantalla a media resolución: casi la misma imagen a una fracción del coste.
	var high: bool = profile.soft_shadows
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if high else RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if high else 48, 48 if high else 32)
	RenderingServer.environment_set_volumetric_fog_filter_active(high)
	SaveManager.settings["quality"] = index
	SaveManager.save()
	profile_changed.emit()


## Activa en el Environment solo los efectos que permite el perfil.
func configure(env: Environment) -> void:
	# ACES Filmic con blanco alto: altas luces que se comprimen como en película.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 8.0
	# Oclusión ambiental que también oscurece la luz directa: asienta objetos sobre el suelo
	# (equivalente a sombras de contacto, que Godot no ofrece como efecto separado).
	env.ssao_enabled = profile.ssao
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.8
	env.ssao_light_affect = 0.35
	env.ssao_ao_channel_affect = 1.0
	env.ssil_enabled = profile.ssil
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.sdfgi_enabled = profile.sdfgi
	env.sdfgi_use_occlusion = true
	env.ssr_enabled = profile.ssr
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	env.volumetric_fog_enabled = profile.volumetric_fog and env.volumetric_fog_density > 0.0
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_ambient_inject = 0.3
	# Bloom solo en fuentes intensas (umbral HDR alto): faros, farolas, luces del árbol.
	env.glow_enabled = profile.glow
	env.glow_hdr_threshold = 1.6
	env.glow_hdr_scale = 2.0
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Solo niveles de baja resolución: halo amplio y suave a una fracción del coste.
	for level in 7:
		env.set_glow_level(level, 0.0)
	env.set_glow_level(3, 0.7)
	env.set_glow_level(5, 0.5)


## Lente real: desenfoque lejano suave; exposición fija (la da cada pista).
func camera_attributes() -> CameraAttributesPractical:
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = profile.dof
	attr.dof_blur_far_distance = 180.0
	attr.dof_blur_far_transition = 220.0
	attr.dof_blur_amount = 0.04
	return attr


## Capa de posproceso de lente (aberración cromática, viñeta, grano) bajo el HUD.
func add_lens(root: Node) -> void:
	if not profile.lens_fx:
		return
	var layer := CanvasLayer.new()
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Aberración cromática (copia de pantalla) solo en Alto/Ultra; viñeta y grano multiplicativos siempre.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/lens.gdshader") if profile.dof else preload("res://shaders/lens_mul.gdshader")
	rect.material = mat
	layer.add_child(rect)
	root.add_child(layer)


func configure_light(light: DirectionalLight3D) -> void:
	light.directional_shadow_max_distance = profile.shadow_distance_m
	# Sombras nítidas solo cerca de la cámara: 2 cascadas salvo en Alto/Ultra.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if profile.soft_shadows else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_split_1 = 0.06 if profile.soft_shadows else 0.25
	light.directional_shadow_split_2 = 0.18
	light.directional_shadow_split_3 = 0.45
	light.directional_shadow_blend_splits = profile.soft_shadows
	light.shadow_bias = 0.03
	light.shadow_normal_bias = 1.2
	light.shadow_blur = 1.0
	# Diámetro angular real del sol (0,53°): penumbra física con filtro suave (PCSS).
	light.light_angular_distance = 0.53


func _aniso(level: int) -> Viewport.AnisotropicFiltering:
	match level:
		16: return Viewport.ANISOTROPY_16X
		8: return Viewport.ANISOTROPY_8X
		4: return Viewport.ANISOTROPY_4X
		2: return Viewport.ANISOTROPY_2X
	return Viewport.ANISOTROPY_DISABLED


# ───────── Resolución dinámica ─────────
# Con "Resolución 3D: Automática" baja la resolución interna del 3D si el juego cae de ~57 FPS durante
# un segundo y medio, y la recupera poco a poco cuando sobra rendimiento. Mantiene los 60 FPS en GPUs
# integradas sin tocar la interfaz (la UI se dibuja siempre a resolución nativa).
const DYN_MIN_SCALE: float = 0.5
var _dyn_time: float = 0.0
var _dyn_frames: int = 0
var _dyn_low: int = 0
var _dyn_high: int = 0


func _process(delta: float) -> void:
	if profile == null or float(UserSettings.get_value("render_scale", 0.0)) > 0.0:
		return
	_dyn_time += delta
	_dyn_frames += 1
	if _dyn_time < 0.5:
		return
	var fps: float = _dyn_frames / _dyn_time
	_dyn_time = 0.0
	_dyn_frames = 0
	var target: float = 60.0 if Engine.max_fps == 0 else minf(60.0, Engine.max_fps)
	var vp: Viewport = get_tree().root
	_dyn_low = _dyn_low + 1 if fps < target - 3.0 else 0
	_dyn_high = _dyn_high + 1 if fps >= target - 1.0 else 0
	if _dyn_low >= 3 and vp.scaling_3d_scale > DYN_MIN_SCALE:
		vp.scaling_3d_scale = maxf(DYN_MIN_SCALE, vp.scaling_3d_scale - 0.1)
		_dyn_low = 0
	elif _dyn_high >= 10 and vp.scaling_3d_scale < profile.render_scale:
		vp.scaling_3d_scale = minf(profile.render_scale, vp.scaling_3d_scale + 0.05)
		_dyn_high = 0
