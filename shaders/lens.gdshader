shader_type canvas_item;
// Lente física simulada: aberración cromática radial mínima, viñeta óptica y grano de sensor.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float aberration = 0.0016;
uniform float vignette = 0.28;
uniform float grain = 0.025;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	vec2 shift = d * r2 * aberration * 8.0;
	vec3 c;
	c.r = texture(screen, uv + shift).r;
	c.g = texture(screen, uv).g;
	c.b = texture(screen, uv - shift).b;
	c *= 1.0 - vignette * smoothstep(0.1, 0.7, r2 * 1.6);
	float g = fract(sin(dot(uv * vec2(1920.0, 1080.0) + fract(TIME) * 91.7, vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
