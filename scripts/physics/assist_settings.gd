class_name AssistSettings
extends Resource
## Ayudas de conducción. Solo limitan o automatizan entradas; nunca cambian la física.

@export var display_name: String = ""
@export var manual_clutch: bool = false     ## el piloto controla el embrague (si no, embrague automático)
@export var auto_shift: bool = false
@export var launch_hold: bool = false       ## la moto se retiene hasta acelerar tras la verde
@export var traction_control: bool = false
@export var anti_wheelie: bool = false
@export var configurable: bool = false      ## el jugador puede activar/desactivar TC y anti-wheelie
