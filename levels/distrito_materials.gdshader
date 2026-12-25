shader_type spatial;
// Muse 01-04 PRUEBA: procedural noise + normal perturb (approx, no texture)
// + roughness variation + baked-style AO approx (crevice/ground darkening).
// Mobile renderer safe: hash noise, no textures, no ray tracing.
uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float noise_scale = 1.4;
uniform float noise_strength = 0.16;
uniform float normal_strength = 0.35;
uniform float roughness_base = 0.85;
uniform float roughness_variation = 0.18;
uniform float metallic_base = 0.0;
uniform float ao_strength = 0.35;
uniform vec4 emission_color : source_color = vec4(0,0,0,1);
uniform float emission_energy = 0.0;
uniform float quality = 1.0; // 0 Performance, 1 Balanced, 2 Quality
varying vec3 world_pos;
varying vec3 world_normal;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// Triplanar-lite: pick projection by dominant normal axis (cheap, mobile).
	vec3 an = abs(world_normal);
	vec2 uv = an.y > 0.6 ? world_pos.xz : (an.x > an.z ? world_pos.zy : world_pos.xy);
	float n1 = vnoise(uv * noise_scale);
	float n2 = quality > 0.5 ? vnoise(uv * noise_scale * 4.7 + 13.1) : n1;
	float n3 = quality > 1.5 ? vnoise(uv * noise_scale * 13.0 + 41.7) : n2;
	float grain = n1 * 0.55 + n2 * 0.30 + n3 * 0.15;
	vec3 albedo = base_color.rgb * (1.0 - noise_strength + grain * noise_strength * 2.0);
	// 04 AO approx: dark crevices (low noise pockets) + ground-contact band.
	float crevice = smoothstep(0.42, 0.12, n1) * 0.6 + smoothstep(0.35, 0.1, n2) * 0.4;
	float ground = (1.0 - smoothstep(0.0, 1.6, world_pos.y)) * step(0.25, abs(world_normal.y) * 0.0 + (1.0 - abs(world_normal.y)));
	float ao = 1.0 - ao_strength * clamp(crevice * 0.7 + ground * 0.45, 0.0, 1.0);
	ALBEDO = albedo * ao;
	// 02 normal perturb approx from noise gradient (screen-space derivative).
	if (quality > 0.5 && normal_strength > 0.001) {
		float gx = dFdx(grain); float gy = dFdy(grain);
		NORMAL = normalize(NORMAL + (TANGENT * gx + BINORMAL * gy) * normal_strength * 24.0);
	}
	// 03 roughness: wet-smooth patches vs dry rough, by material base.
	ROUGHNESS = clamp(roughness_base + (grain - 0.5) * roughness_variation * 2.0, 0.05, 1.0);
	METALLIC = metallic_base;
	SPECULAR = 0.35;
	EMISSION = emission_color.rgb * emission_energy;
}
