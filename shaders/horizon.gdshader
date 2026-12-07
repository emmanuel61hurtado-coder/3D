shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
// Sin niebla del motor: a 1500 m la perspectiva aérea lo fundiría con el cielo; la bruma va en far_color.
// Horizonte 360° procedural sobre un cilindro abierto alrededor de la pista. Capas de siluetas
// (colinas, mesetas, ciudad con ventanas, arboleda) que repiten sin costura alrededor del anillo.
// La niebla del entorno añade la perspectiva aérea. Estilos: 0 pista, 1 ciudad nocturna, 2 desierto, 3 aeródromo.

uniform int style = 0;
uniform vec3 far_color : source_color = vec3(0.55, 0.6, 0.68);
uniform vec3 near_color : source_color = vec3(0.25, 0.28, 0.3);
uniform vec3 window_color : source_color = vec3(1.0, 0.75, 0.4);
uniform float window_glow = 0.0;
uniform float seed = 1.0;
uniform float ring_height = 260.0;

varying float v_h;
varying float v_u;

void vertex() {
	// Altura normalizada y ángulo desde la geometría (las UV del cilindro no cubren 0..1 en vertical).
	v_h = VERTEX.y / ring_height + 0.5;
	v_u = atan(VERTEX.z, VERTEX.x) / 6.2831853 + 0.5;
}

float hash(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }

// Ruido de valor 1D periódico (period celdas por vuelta completa).
float vnoise(float x, float period) {
	float i = floor(x);
	float f = fract(x);
	float a = hash(mod(i, period));
	float b = hash(mod(i + 1.0, period));
	return mix(a, b, f * f * (3.0 - 2.0 * f));
}

float fbm(float u, float period) {
	float s = 0.0, amp = 0.5;
	for (int o = 0; o < 5; o++) {
		s += vnoise(u * period, period) * amp;
		period *= 2.0;
		amp *= 0.5;
	}
	return s;
}

float hills(float u, float base, float amp, float period) { return base + fbm(u, period) * amp; }

float mesas(float u, float base, float amp, float period) {
	float n = fbm(u, period);
	return base + smoothstep(0.57, 0.61, n) * amp * (0.8 + 0.2 * vnoise(u * period * 8.0, period * 8.0));
}

float trees(float u, float base, float amp) {
	return base + fbm(u, 64.0) * amp * 0.5 + vnoise(u * 1500.0, 1500.0) * amp * 0.5;
}

// Ciudad: devuelve altura de silueta; cell = índice de edificio.
float city(float u, float base, float amp, float count, out float cell) {
	float x = u * count;
	cell = floor(x);
	float r = hash(cell + 7.0);
	float cluster = fbm(u, 6.0);
	return base + pow(r, 2.0) * amp * smoothstep(0.25, 0.7, cluster) + amp * 0.08 * r;
}

void fragment() {
	float u = v_u;
	float h = v_h;             // 0 = base del anillo, 1 = borde superior
	vec3 col = vec3(0.0);
	bool hit = false;
	float layer = 0.0;         // 0 = lejos … 1 = cerca

	if (style == 1) {
		float c1, c2;
		float far_c = city(u, 0.12, 0.75, 420.0, c1);
		float near_c = city(u + 0.37, 0.08, 0.38, 260.0, c2);
		if (h < near_c) {
			hit = true; layer = 1.0;
			vec2 g = vec2(fract(u * 260.0 * 6.0), fract(h * 90.0));
			float lit = step(0.62, hash(floor(u * 260.0 * 6.0) * 3.1 + floor(h * 90.0) * 17.0));
			float win = step(0.25, g.x) * step(g.x, 0.75) * step(0.3, g.y) * step(g.y, 0.8);
			col = mix(near_color, window_color * 1.6, win * lit * window_glow);
		} else if (h < far_c) {
			hit = true; layer = 0.4;
			vec2 g = vec2(fract(u * 420.0 * 5.0), fract(h * 140.0));
			float lit = step(0.7, hash(floor(u * 420.0 * 5.0) * 5.7 + floor(h * 140.0) * 11.0));
			float win = step(0.3, g.x) * step(g.x, 0.7) * step(0.35, g.y) * step(g.y, 0.75);
			col = mix(far_color, window_color, win * lit * window_glow * 0.8);
			// Luces rojas de balizamiento en lo alto de los edificios más altos.
			float top = far_c - h;
			if (far_c > 0.6 && top < 0.012 && fract(u * 420.0) > 0.45 && fract(u * 420.0) < 0.55)
				col = mix(col, vec3(2.5, 0.1, 0.05), step(0.5, fract(TIME * 0.6 + hash(c1))) * window_glow);
		}
	} else if (style == 2) {
		float far_m = mesas(u, 0.07, 0.4, 9.0);
		float near_r = hills(u + 0.21, 0.04, 0.1, 11.0);
		if (h < near_r) { hit = true; layer = 1.0; col = near_color; }
		else if (h < far_m) {
			hit = true; layer = 0.4;
			// Estratos horizontales de la roca.
			col = far_color * (0.95 + 0.05 * sin(h * 160.0 + vnoise(u * 300.0, 300.0) * 2.0));
		}
	} else {
		float far_h = hills(u, 0.08, style == 3 ? 0.35 : 0.45, 5.0);
		float c;
		float town = style == 0 ? city(u + 0.5, 0.0, 0.32, 300.0, c) * step(0.55, fbm(u + 0.1, 4.0)) : 0.0;
		float near_t = trees(u + 0.13, 0.05, style == 3 ? 0.12 : 0.09);
		if (h < near_t) { hit = true; layer = 1.0; col = near_color * vec3(0.85, 1.0, 0.85); }
		else if (h < town) { hit = true; layer = 0.7; col = mix(far_color, near_color, 0.5); }
		else if (h < far_h) { hit = true; layer = 0.3; col = far_color; }
	}

	if (!hit) {
		discard;
	}
	// Leve gradiente vertical (más denso abajo, como bruma a ras de suelo).
	col = mix(col, far_color, (1.0 - layer) * 0.25 * (1.0 - h));
	ALBEDO = col;
}
