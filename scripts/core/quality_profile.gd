class_name QualityProfile
extends Resource
## Perfil gráfico. Los efectos marcados como solo-PC no existen en el renderizador Mobile (Android).

@export var display_name: String = ""
@export var for_mobile: bool = false
@export_range(0.5, 1.0) var render_scale: float = 1.0
@export var use_fsr: bool = false
@export var msaa: Viewport.MSAA = Viewport.MSAA_DISABLED
@export var taa: bool = false
@export var fxaa: bool = false
@export var shadow_atlas_size: int = 2048
@export var shadow_distance_m: float = 80.0
@export var soft_shadows: bool = false
@export var ssao: bool = false
@export var ssil: bool = false
@export var sdfgi: bool = false
@export var ssr: bool = false
@export var volumetric_fog: bool = false
@export var glow: bool = true
@export var volumetric_clouds: bool = false     ## nubes por raymarching en el cielo
@export var dof: bool = false                    ## profundidad de campo lejana (lente real)
@export var lens_fx: bool = false                ## aberración cromática, viñeta y grano de sensor
@export var mesh_lod_threshold: float = 1.0      ## píxeles; mayor = LOD más agresivo
@export var particle_ratio: float = 1.0          ## multiplicador de partículas (lluvia, humo)
@export var scenery_density: float = 1.0         ## multiplicador de vegetación y público
@export var night_light_shadows: bool = false
@export var anisotropic_filter: int = 4
