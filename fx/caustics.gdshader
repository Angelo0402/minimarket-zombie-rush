shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, unshaded;

// Animated light pattern for water only. Not a ray-traced caustic.
uniform float strength : hint_range(0.0, 1.0) = 0.7;
uniform float speed = 0.55;

void fragment() {
	vec2 p = UV * 14.0;
	float t = TIME * speed;
	float c = sin(p.x * 1.7 + t) * sin(p.y * 1.3 - t * 0.8);
	c += sin((p.x + p.y) * 2.6 - t * 1.4);
	c += sin(p.x * 3.1 - p.y * 2.2 + t * 0.7);
	c = smoothstep(0.05, 0.92, c * 0.33 + 0.5);
	float sparkle = pow(c, 1.35);
	ALBEDO = vec3(0.45, 0.88, 0.92) * sparkle * strength;
	ALPHA = sparkle * 0.85 * strength;
}
