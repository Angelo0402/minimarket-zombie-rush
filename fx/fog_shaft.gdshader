shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Mobile light shaft. Godot volumetric fog is Forward+ only, so shafts are
// cheap additive cones parented to existing lights.
uniform vec3 shaft_color : source_color = vec3(0.72, 0.82, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.28;

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);
	float edge = pow(1.0 - abs(UV.x - 0.5) * 2.0, 1.35);
	float fade = smoothstep(0.0, 0.16, along) * (1.0 - smoothstep(0.48, 1.0, along));
	float pulse = 0.92 + 0.08 * sin(TIME * 1.4 + UV.y * 6.0);
	ALBEDO = shaft_color * strength * fade * edge * pulse;
	ALPHA = strength * fade * edge * 0.85;
}
