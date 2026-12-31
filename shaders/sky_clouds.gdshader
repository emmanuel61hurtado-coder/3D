shader_type sky;
// Cielo HDRI + nubes volumétricas: raymarching por una capa de nubes (1,5–3,5 km) con ruido fbm 3D,
// absorción de Beer, dispersión Henyey-Greenstein hacia el sol y sombra propia (marcha hacia la luz).
// En el paso de cubemap (iluminación/reflejos) se omiten las nubes: el radiance queda estable y barato.

uniform sampler2D panorama : source_color, filter_linear, hint_default_black;
uniform float sky_energy = 1.0;
uniform float coverage : hint_range(0.0, 1.0) = 0.45;
uniform float density = 0.9;
uniform float cloud_bottom = 1500.0;
uniform float cloud_top = 3500.0;
uniform vec2 wind = vec2(9.0, 3.0);
uniform vec3 cloud_tint : source_color = vec3(1.0);
uniform float ambient_light = 0.55;
uniform int steps = 28;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}

float cloud_density(vec3 p) {
	vec3 q = p * 0.00045 + vec3(wind.x, 0.0, wind.y) * TIME * 0.0006;
	float h = clamp((p.y - cloud_bottom) / (cloud_top - cloud_bottom), 0.0, 1.0);
	// Perfil vertical: base plana y cimas redondeadas.
	float shape = smoothstep(0.0, 0.12, h) * smoothstep(1.0, 0.45, h);
	float n = fbm(q);
	float detail = fbm(q * 4.0 + 13.0) * 0.25;
	return clamp((n - detail - (1.0 - coverage)) * shape * 3.0, 0.0, 1.0) * density;
}

float hg(float c, float g) {
	return (1.0 - g * g) / (12.566 * pow(1.0 + g * g - 2.0 * g * c, 1.5));
}

vec3 panorama_sample(vec3 d) {
	vec2 uv = vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.14159265);
	return texture(panorama, uv).rgb * sky_energy;
}

void sky() {
	vec3 bg = panorama_sample(EYEDIR);
	if (AT_CUBEMAP_PASS || EYEDIR.y < 0.02) {
		COLOR = bg;
	} else {
		vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.6, 0.2));
		vec3 sun_col = LIGHT0_ENABLED ? LIGHT0_COLOR * LIGHT0_ENERGY : vec3(1.0);
		float t0 = cloud_bottom / EYEDIR.y;
		float t1 = cloud_top / EYEDIR.y;
		float len = min(t1 - t0, 9000.0);
		float dt = len / float(steps);
		float trans = 1.0;
		vec3 light = vec3(0.0);
		float phase = mix(hg(dot(EYEDIR, sun_dir), 0.6), hg(dot(EYEDIR, sun_dir), -0.25), 0.3);
		// Desfase por píxel para evitar bandas.
		float jitter = hash(EYEDIR * 1000.0 + fract(TIME));
		vec3 sky_amb = panorama_sample(vec3(0.0, 1.0, 0.0)) * ambient_light + bg * 0.15;
		for (int i = 0; i < steps; i++) {
			vec3 p = EYEDIR * (t0 + (float(i) + jitter) * dt);
			float d = cloud_density(p);
			if (d > 0.01) {
				// Sombra propia: 4 muestras hacia el sol.
				float shadow = 0.0;
				for (int j = 1; j <= 4; j++) {
					shadow += cloud_density(p + sun_dir * float(j) * 180.0);
				}
				float beer = exp(-shadow * 1.6);
				float powder = 1.0 - exp(-d * 4.0);
				vec3 lum = sun_col * beer * powder * phase * 6.0 + sky_amb;
				float absorb = exp(-d * dt * 0.0035);
				light += trans * (1.0 - absorb) * lum * cloud_tint;
				trans *= absorb;
				if (trans < 0.02) {
					break;
				}
			}
		}
		// Las nubes lejanas se funden con el horizonte (perspectiva aérea).
		float fade = smoothstep(0.02, 0.18, EYEDIR.y);
		COLOR = mix(bg, bg * trans + light, fade);
	}
}
