shader_type spatial;
// Atrezo combinado de MeshKit. INSTANCE_CUSTOM: rgb = color de la instancia, a = fase de animación.

uniform float cheer = 0.0;
global uniform float crowd_excitement;
uniform float emission = 0.0;

varying vec3 v_tint;
varying vec4 v_mat;
varying vec3 v_world;
uniform sampler2D grime : hint_default_white, filter_linear_mipmap, repeat_enable;

void vertex() {
	v_tint = INSTANCE_CUSTOM.rgb;
	v_mat = vec4(UV, UV2);
	if (cheer > 0.0) {
		float energy = cheer * (0.3 + crowd_excitement);
		float phase = INSTANCE_CUSTOM.a * 6.2832;
		float hop = pow(max(sin(TIME * (5.0 + INSTANCE_CUSTOM.a * 2.0) + phase), 0.0), 2.0) * energy;
		VERTEX.y += hop * 0.05;
		VERTEX.x += UV2.x * sin(TIME * 6.0 + phase) * 0.08 * energy;
		VERTEX.y += UV2.x * hop * 0.08;
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Desgaste: polvo/suciedad en mancha de baja frecuencia + micro-variación de rugosidad.
	float n = texture(grime, v_world.xz * 0.35 + v_world.y * 0.21).r;
	float fine = texture(grime, v_world.zy * 3.1 + v_world.x * 1.7).r;
	vec3 base = mix(COLOR.rgb, COLOR.rgb * v_tint, COLOR.a);
	float dirt = smoothstep(0.45, 0.85, n) * smoothstep(1.2, 0.0, v_world.y);
	ALBEDO = mix(base * mix(0.85, 1.05, fine), vec3(0.22, 0.2, 0.17), dirt * 0.5);
	ROUGHNESS = clamp(v_mat.x + (fine - 0.5) * 0.3 + dirt * 0.4, 0.04, 1.0);
	METALLIC = v_mat.y;
	EMISSION = COLOR.rgb * v_mat.w * emission;
}
