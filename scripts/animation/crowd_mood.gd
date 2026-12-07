class_name CrowdMood
extends RefCounted
## Ánimo global del público (0..1) compartido por shaders (uniforme global crowd_excitement),
## flashes de fotógrafos y bandera del juez. Una sola escritura por cuadro.

static var excitement: float = 0.35


static func set_level(value: float) -> void:
	excitement = value
	RenderingServer.global_shader_parameter_set(&"crowd_excitement", value)
