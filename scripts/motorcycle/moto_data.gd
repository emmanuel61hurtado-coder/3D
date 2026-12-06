class_name MotoData
extends Resource
## Parámetros físicos de una moto. Todas las unidades en SI.

@export var display_name: String = ""
@export var category: StringName = &""
@export_group("Masa y geometría")
@export var mass_kg: float = 0.0           ## moto + piloto
@export var wheelbase_m: float = 0.0
@export var cg_height_m: float = 0.0
@export var cg_to_rear_m: float = 0.0
@export var wheel_radius_m: float = 0.0
@export_group("Motor")
@export var torque_curve: Curve            ## x = rpm normalizado (0..max_rpm), y = par Nm
@export var peak_torque_nm: float = 0.0
@export var idle_rpm: float = 0.0
@export var max_rpm: float = 0.0
@export var rev_limit_rpm: float = 0.0
@export var engine_inertia: float = 0.0    ## kg·m²
@export var max_temp_c: float = 0.0
@export_group("Transmisión")
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array()
@export var final_drive: float = 0.0
@export var drivetrain_efficiency: float = 0.0
@export var shift_time_s: float = 0.0
@export var clutch_engage_rpm: float = 0.0
@export_group("Agarre y resistencias")
@export var tire_grip_coef: float = 0.0
@export var drag_coef_area: float = 0.0    ## Cd·A en m²
@export var rolling_resistance: float = 0.0
