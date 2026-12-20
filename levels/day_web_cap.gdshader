shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float angular = UV.x * 12.0;
	float spoke = min(fract(angular), 1.0 - fract(angular));
	float row = (UV.y + 0.052 * cos(angular * 6.2831853)) * 4.0;
	float rung = min(fract(row), 1.0 - fract(row));
	float line = max(1.0 - smoothstep(0.035, 0.070, spoke), 1.0 - smoothstep(0.028, 0.064, rung));
	vec3 yellow = mix(vec3(0.82, 0.56, 0.121), vec3(1.0, 0.78, 0.242), step(0.4, fract(floor(angular) * 0.71 + floor(row) * 0.28)));
	ALBEDO = mix(yellow, vec3(0.045, 0.035, 0.024), line);
	ROUGHNESS = 0.87;
}
