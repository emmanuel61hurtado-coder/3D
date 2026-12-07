shader_type spatial;
render_mode unshaded, cull_disabled;
// Pantallas y flashes de móviles del público: brillo tenue con destellos breves desfasados por instancia.

varying float v_phase;

void vertex() {
	v_phase = INSTANCE_CUSTOM.a;
}

void fragment() {
	float t = fract(TIME * (0.25 + v_phase * 0.2) + v_phase * 13.0);
	float flash = step(t, 0.025) * 18.0;
	ALBEDO = vec3(0.75, 0.85, 1.0) * (1.2 + flash);
}
