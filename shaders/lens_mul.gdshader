shader_type canvas_item;
render_mode blend_mul;
// Viñeta óptica y grano de sensor como capa multiplicativa: sin copia de pantalla (coste mínimo).

uniform float vignette = 0.28;
uniform float grain = 0.025;

void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float v = 1.0 - vignette * smoothstep(0.1, 0.7, dot(d, d) * 1.6);
	float g = fract(sin(dot(SCREEN_UV * vec2(1920.0, 1080.0) + fract(TIME) * 91.7, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(vec3(v * (1.0 + (g - 0.5) * grain * 2.0)), 1.0);
}
