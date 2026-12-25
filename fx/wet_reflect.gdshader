shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, unshaded;

// Mobile wet reflection. SSR and planar probes need Forward+, so low quality
// paints Fresnel lamp streaks and high quality samples a mirrored SubViewport.
uniform sampler2D reflect_tex : filter_linear_mipmap;
uniform bool use_planar = false;
uniform float strength : hint_range(0.0, 1.0) = 0.42;
uniform vec3 tint : source_color = vec3(0.55, 0.72, 0.92);

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec2 suv = SCREEN_UV;
	vec3 fake = tint * (0.18 + 0.82 * fresnel);
	fake += vec3(0.95, 0.72, 0.38) * smoothstep(0.62, 0.98, sin((suv.x + UV.x) * 36.0) * 0.5 + 0.5) * 0.45;
	fake += vec3(0.35, 0.85, 0.95) * smoothstep(0.70, 1.0, sin((suv.y + UV.y) * 22.0 + TIME * 0.4) * 0.5 + 0.5) * 0.22;
	vec3 planar = texture(reflect_tex, vec2(suv.x, 1.0 - suv.y)).rgb;
	vec3 reflected = use_planar ? mix(fake, planar, 0.82) : fake;
	ALBEDO = reflected * strength * (0.48 + 0.72 * fresnel);
	ALPHA = strength * (0.40 + 0.60 * fresnel);
}
