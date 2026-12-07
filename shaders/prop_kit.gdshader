shader_type spatial;
// Atrezo combinado de MeshKit. INSTANCE_CUSTOM: rgb = color de la instancia, a = fase de animación.

uniform float cheer = 0.0;
uniform float emission = 0.0;

varying vec3 v_tint;
varying vec4 v_mat;

void vertex() {
	v_tint = INSTANCE_CUSTOM.rgb;
	v_mat = vec4(UV, UV2);
	if (cheer > 0.0) {
		float phase = INSTANCE_CUSTOM.a * 6.2832;
		float hop = pow(max(sin(TIME * (5.0 + INSTANCE_CUSTOM.a * 2.0) + phase), 0.0), 2.0) * cheer;
		VERTEX.y += hop * 0.05;
		VERTEX.x += UV2.x * sin(TIME * 6.0 + phase) * 0.08 * cheer;
		VERTEX.y += UV2.x * hop * 0.08;
	}
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, COLOR.rgb * v_tint, COLOR.a);
	ROUGHNESS = v_mat.x;
	METALLIC = v_mat.y;
	EMISSION = COLOR.rgb * v_mat.w * emission;
}
