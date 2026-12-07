shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;
// Impostor fotorrealista de personas (recortes RGBA del pack del usuario). Iluminado por la escena,
// recorte alfa, oclusión de contacto en los pies y leve balanceo. billboard = gira sobre Y hacia la cámara
// (personal suelto); sin billboard = franja fija de público mirando a la pista (MultiMesh).
// INSTANCE_CUSTOM: r = fase de animación, g > 0.5 = espejo horizontal (variedad).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool billboard = false;
uniform float sway = 0.03;
uniform float contact = 0.12;      // fracción inferior oscurecida (pies sobre el suelo)
uniform float excite_gain = 1.0;    // cuánto amplifica el ánimo global el balanceo (bandera del juez: alto)
global uniform float crowd_excitement;

varying float v_flip;

void vertex() {
	v_flip = INSTANCE_CUSTOM.g;
	float phase = INSTANCE_CUSTOM.r * 6.2832;
	float up = clamp(1.0 - UV.y, 0.0, 1.0);
	float s = sway * (0.4 + crowd_excitement * excite_gain);
	float speed = 1.0 + crowd_excitement;
	VERTEX.x += sin(TIME * 2.6 * speed + phase) * s * pow(up, 1.6);
	VERTEX.y += abs(cos(TIME * 3.9 * speed + phase)) * s * 0.4 * up;
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
			vec4(0.0, 1.0, 0.0, 0.0),
			vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
			MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	vec2 uv = vec2(v_flip > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec4 tex = texture(albedo_tex, uv);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float feet = smoothstep(0.0, contact, 1.0 - UV.y);
	ALBEDO = tex.rgb * mix(0.55, 1.0, feet);
	// Normal hacia la cámara: la tarjeta se ilumina igual por ambas caras (sin cara trasera negra).
	NORMAL = vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
