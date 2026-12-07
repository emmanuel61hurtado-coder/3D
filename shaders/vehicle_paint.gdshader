shader_type spatial;
// PBR del modelo + recoloreado de los paneles pintados (píxeles saturados) preservando luminancia,
// de modo que goma, metal, plástico negro y cromados no cambian.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 paint_color : source_color = vec3(1.0);
uniform float paint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.9;
uniform float wear : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	float mx = max(base.r, max(base.g, base.b));
	float mn = min(base.r, min(base.g, base.b));
	float sat = (mx - mn) / max(mx, 1e-4);
	float panel = smoothstep(0.30, 0.55, sat) * smoothstep(0.06, 0.18, mx);
	float mask = panel * paint_amount;
	float lum = dot(base, vec3(0.2126, 0.7152, 0.0722));
	float target_lum = max(dot(paint_color, vec3(0.2126, 0.7152, 0.0722)), 0.02);
	vec3 painted = clamp(paint_color * (lum / target_lum) * 0.85 + paint_color * 0.15, 0.0, 1.0);
	ALBEDO = mix(base, painted, mask) * (1.0 - wear * 0.25);
	ROUGHNESS = mix(orm.g, 0.25, mask * 0.5) + wear * 0.2;
	METALLIC = orm.b;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	// Laca transparente sobre toda la pintura (de fábrica o personalizada): reflejo nítido del entorno.
	CLEARCOAT = clearcoat_amount * panel;
	CLEARCOAT_ROUGHNESS = 0.08 + wear * 0.3;
	// Metal cepillado (escape, motor): reflejo anisótropo estirado.
	ANISOTROPY = smoothstep(0.6, 0.9, orm.b) * 0.65;
	// Goma: negro neutro, no metálico, sin brillo plástico.
	float rubber = (1.0 - smoothstep(0.04, 0.12, mx)) * (1.0 - smoothstep(0.1, 0.3, orm.b));
	ROUGHNESS = mix(ROUGHNESS, max(ROUGHNESS, 0.88), rubber);
}
