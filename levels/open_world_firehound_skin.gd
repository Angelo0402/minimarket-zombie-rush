extends RefCounted

## The mesh supplies immutable hide coordinates in UV, independent of bone pose.
static var _cached: ShaderMaterial

static func material() -> Material:
	if _cached != null:
		return _cached
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
void fragment() {
	vec2 p = UV;
	float fold = sin(p.x * 15.0 + p.y * 9.0);
	float mottling = sin(p.y * 26.0 - fold * 2.0) * sin(p.x * 21.0 + fold);
	float line = abs(sin(p.x * 12.0 + p.y * 7.5 + fold + mottling * 0.37));
	float crack = (1.0 - smoothstep(0.024, 0.12, line)) * smoothstep(0.09, 0.79, mottling);
	vec3 hide = COLOR.rgb * (0.79 + 0.17 * mottling);
	ALBEDO = mix(hide, vec3(0.42, 0.075, 0.026), crack * 0.76);
	ROUGHNESS = 0.87 - 0.13 * crack;
	EMISSION = hide * 0.065 + vec3(0.42, 0.052, 0.009) * crack;
}
"""
	_cached = ShaderMaterial.new()
	_cached.shader = shader
	return _cached
