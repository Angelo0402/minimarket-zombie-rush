shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, shadows_disabled;

// Mobile stand-in for subsurface scattering. Native SSS needs Forward+, so this
// overlay adds wrap lighting and back-scatter on existing character meshes.
// A skin mask keeps cloth, weapons, and gear from taking the scatter tint.
uniform float strength : hint_range(0.0, 1.0) = 0.55;
uniform vec3 scatter_color : source_color = vec3(0.78, 0.32, 0.22);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool use_albedo_tex = false;
uniform vec3 albedo_fallback : source_color = vec3(0.82, 0.58, 0.42);

float skin_mask(vec3 c) {
	float human = smoothstep(0.28, 0.48, c.r) * smoothstep(-0.04, 0.10, c.r - c.g) * smoothstep(0.04, 0.16, c.r - c.b) * (1.0 - smoothstep(0.62, 0.88, c.b));
	float undead = smoothstep(0.20, 0.38, c.g) * smoothstep(-0.06, 0.08, c.g - c.r) * (1.0 - smoothstep(0.30, 0.52, c.b));
	return clamp(max(human, undead), 0.0, 1.0);
}

void fragment() {
	vec3 base = use_albedo_tex ? texture(albedo_tex, UV).rgb : albedo_fallback;
	float mask = clamp(0.42 + skin_mask(base) * 0.58, 0.0, 1.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	ALBEDO = scatter_color * (0.38 + fresnel * 0.95) * strength * mask;
	ALPHA = 0.72 * strength * mask;
}

void light() {
	vec3 base = use_albedo_tex ? texture(albedo_tex, UV).rgb : albedo_fallback;
	float mask = clamp(0.42 + skin_mask(base) * 0.58, 0.0, 1.0);
	float wrap = clamp((dot(NORMAL, LIGHT) + 0.70) / 1.70, 0.0, 1.0);
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += scatter_color * LIGHT_COLOR * (wrap * 0.38 + back * 0.62) * ATTENUATION * strength * mask;
}
