class_name MotoData
extends Resource
## Parámetros físicos de una moto. Unidades SI. Valores de referencia documentados en cada .tres.

@export var display_name: String = ""
@export var category: StringName = &""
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
@export var rpm_rise_rate: float = 0.0     ## rpm/s en vacío (inercia)
@export var rpm_fall_rate: float = 0.0
@export var start_temp_c: float = 0.0
@export var max_temp_c: float = 0.0
@export var heat_rate_c_per_s: float = 0.0
@export var cool_rate_c_per_s: float = 0.0
@export var overheat_torque_factor: float = 1.0
@export_group("Transmisión")
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array()
@export var final_drive: float = 0.0
@export var drivetrain_efficiency: float = 0.0
@export var shift_time_s: float = 0.0
@export var clutch_engage_rpm: float = 0.0
@export var auto_shift_rpm: float = 0.0
@export_group("Agarre y resistencias")
@export var tire_grip_coef: float = 0.0
@export var drag_coef_area: float = 0.0    ## Cd·A en m²
@export var rolling_resistance: float = 0.0
@export var brake_decel_mps2: float = 0.0
@export_group("Sonido")
@export var sound_cylinders: int = 1
@export var sound_gain_db: float = 0.0
