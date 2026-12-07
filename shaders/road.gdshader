shader_type spatial;
// Superficie de carrera PBR sin repetición visible: dos muestreos del escaneado a escalas/rotaciones
// distintas mezclados por ruido macro, desgaste por carril (goma pulida), marcas de frenado/burnout,
// micro-grietas y charcos con reflejo especular cuando hay humedad. Coordenadas en espacio de mundo.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 4.0;            // metros que cubre una repetición del escaneado
uniform float lane_x = 2.6;            // centro de cada carril
uniform float rubber = 1.0;            // goma acumulada (pista preparada) 0..1
uniform float wetness = 0.0;
uniform float albedo_gain = 1.0;      // calibra escaneados oscuros a albedo físico de asfalto (~0,12–0,2 lineal)

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world.xz;
	vec2 uv_a = wp / tile_m;
	vec2 uv_b = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp / (tile_m * 1.37) + 0.37;
	float macro = texture(noise_tex, wp * 0.012).r;
	float mid = texture(noise_tex, wp * 0.09 + 0.5).r;
	float blend = smoothstep(0.35, 0.65, macro);
	vec3 alb = mix(texture(albedo_tex, uv_a).rgb, texture(albedo_tex, uv_b).rgb, blend);
	float rough = mix(texture(rough_tex, uv_a).g, texture(rough_tex, uv_b).g, blend);
	vec3 nrm = mix(texture(normal_tex, uv_a).rgb, texture(normal_tex, uv_b).rgb, blend);
	float ao = mix(texture(ao_tex, uv_a).g, texture(ao_tex, uv_b).g, blend);
	alb *= albedo_gain;
	// Variación de tono por parcheo y envejecimiento.
	alb *= mix(0.82, 1.08, mid) * mix(0.92, 1.04, macro);

	// Carriles: banda de goma oscura y más pulida, más intensa cerca de la salida (z ≈ 0).
	float d = abs(abs(wp.x) - lane_x);
	float lane = exp(-d * d / 0.18);
	float launch = mix(0.25, 1.0, smoothstep(-300.0, -10.0, v_world.z)) * step(v_world.z, 8.0);
	float rub = lane * launch * rubber;
	alb = mix(alb, vec3(0.025), rub * 0.7);
	rough = mix(rough, 0.45, rub * 0.6);

	// Marcas de frenado / burnout: trazos largos en sentido de la marcha.
	float streak = texture(noise_tex, vec2(wp.x * 5.0, wp.y * 0.04)).r;
	float skid = smoothstep(0.62, 0.72, streak) * exp(-d * d / 0.08) * smoothstep(-90.0, -5.0, v_world.z) * step(v_world.z, 6.0);
	alb = mix(alb, vec3(0.015), skid * 0.75 * rubber);

	// Micro-grietas: isolíneas finas de ruido en zonas envejecidas.
	float c = texture(noise_tex, wp * 0.35 + 3.1).r;
	float crack = (1.0 - smoothstep(0.0, 0.012, abs(c - 0.5))) * smoothstep(0.55, 0.75, mid) * (1.0 - rub);
	alb *= 1.0 - crack * 0.6;
	rough = min(1.0, rough + crack * 0.2);

	// Humedad: oscurece, alisa y forma charcos en zonas bajas (macro alto).
	float puddle = smoothstep(0.55, 0.7, macro) * wetness;
	alb *= 1.0 - 0.45 * wetness;
	rough = mix(rough, 0.25, wetness * 0.6);
	rough = mix(rough, 0.03, puddle);
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), puddle);

	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.2;
	AO = ao;
	AO_LIGHT_AFFECT = 0.3;
}
