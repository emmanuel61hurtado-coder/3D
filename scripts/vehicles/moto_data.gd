class_name MotoData
extends Resource
## Parámetros físicos de una moto. Unidades SI. Valores de referencia documentados en cada .tres.

@export var display_name: String = ""
@export var category: StringName = &""
@export_group("Modelo 3D")
@export_file("*.glb", "*.gltf") var model_path: String = ""   ## vacío = geometría procedural provisional
@export_file("*.glb", "*.gltf") var rival_model_path: String = ""
@export var body_mirrors: bool = false   ## los espejos vienen fundidos en la carrocería del modelo (no se añaden otros)
@export var modular: bool = false   ## GLB de Blender con piezas sueltas y montajes D2T_MOUNT_* (no una sola malla)   ## variante visual para el rival (misma física)
@export var paintable: bool = false                           ## el modelo tiene paneles pintados recoloreables
@export_group("Ficha técnica")
@export var displacement_cc: int = 0
@export var engine_layout: String = ""
@export var fuel_system: String = ""
@export var cooling: String = ""
@export var suspension: String = ""
@export var tires: String = ""
@export_group("Mecánica real")
enum BodyStyle { NAKED, SPORT, MOTARD, CRUISER, SCRAMBLER, CUB, MX, CAFE, ADVENTURE, GP2T }
enum Induction { CARBURETOR, INJECTION }
@export var body_style: BodyStyle = BodyStyle.NAKED
@export var induction: Induction = Induction.INJECTION
@export var bore_mm: float = 0.0
@export var stroke_mm: float = 0.0
@export var cylinders: int = 1
@export var compression_ratio: float = 0.0
@export var primary_ratio: float = 0.0       ## reducción primaria (cigüeñal → embrague)
@export var front_sprocket: int = 0          ## piñón (dientes)
@export var rear_sprocket: int = 0           ## corona (dientes)
@export var chain: String = ""               ## paso de cadena (428, 520, 525, 530) o «Correa»
@export var price: int = 0
@export_group("Masa y geometría")
@export var mass_kg: float = 0.0           ## moto + piloto
@export var wheelbase_m: float = 0.0
@export var cg_height_m: float = 0.0
@export var cg_to_rear_m: float = 0.0      ## distancia horizontal del eje trasero al centro de gravedad
@export var wheel_radius_m: float = 0.0
@export_group("Motor")
@export var torque_curve: Curve            ## x: rpm / max_rpm, y: fracción del par máximo
@export var peak_torque_nm: float = 0.0
@export var idle_rpm: float = 0.0
@export var max_rpm: float = 0.0
@export var rev_limit_rpm: float = 0.0
@export var limiter_hysteresis_rpm: float = 0.0
@export var engine_friction_nm_per_krpm: float = 0.0   ## pérdidas mecánicas internas (freno motor)
@export var throttle_response_per_s: float = 0.0       ## velocidad de apertura del acelerador
@export var rpm_rise_rate: float = 0.0     ## rpm/s en vacío (inercia)
@export var rpm_fall_rate: float = 0.0
@export var start_temp_c: float = 0.0
@export var max_temp_c: float = 0.0
@export var heat_rate_c_per_s: float = 0.0
@export var cool_rate_c_per_s: float = 0.0
@export var overheat_torque_factor: float = 1.0
@export_group("Transmisión")
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array()
@export var final_drive: float = 0.0            ## total = primaria × corona / piñón
@export var drivetrain_efficiency: float = 0.0
@export var shift_time_s: float = 0.0
@export var clutch_engage_rpm: float = 0.0
@export var clutch_capacity_nm: float = 0.0             ## par máximo que transmite el embrague
@export var flywheel_boost: float = 0.0                 ## par extra de la inercia al soltar el embrague, fracción del par motor
@export var auto_shift_rpm: float = 0.0
@export_group("Agarre y resistencias")
@export var tire_grip_coef: float = 0.0
@export var tire_kinetic_ratio: float = 0.0             ## agarre al patinar / agarre estático
@export var tire_optimal_temp_c: float = 0.0
@export var tire_temp_window_c: float = 0.0
@export var wheelie_loss_factor: float = 0.0            ## aceleración perdida por exceso de wheelie
@export var drag_coef_area: float = 0.0    ## Cd·A en m²
@export var rolling_resistance: float = 0.0
@export var brake_decel_mps2: float = 0.0
@export_group("Sonido")
@export var sound_cylinders: int = 1
@export_enum("2T:2", "4T:4") var engine_stroke: int = 4   ## arquitectura: vibración, sonido y animación
@export var sound_gain_db: float = 0.0
