shader_type sky;

// Two authored time-of-day looks over the tropical city. World-ray streaks
// (not camera-space billboards) keep the clouds stable while walking.
uniform vec4 horizon : source_color = vec4(0.94, 0.87, 0.73, 1.0);
uniform vec4 upper : source_color = vec4(0.31, 0.64, 0.88, 1.0);
uniform vec4 cloud_ink : source_color = vec4(1.0, 0.96, 0.85, 1.0);
uniform vec3 sun_at = vec3(0.620, 0.260, 0.740);
uniform float gas_day : hint_range(0.0, 1.0) = 1.0;

float cloud_field(vec2 p) {
	return sin(p.x + sin(p.y * 0.8)) * 0.39
		+ sin(p.y * 1.83 + p.x * 0.53) * 0.27
		+ sin(p.x * 2.35 - p.y * 0.68) * 0.19
		+ sin(p.y * 3.7 + p.x * 1.49) * 0.10;
}

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 wash = mix(horizon.rgb, upper.rgb, pow(h, 0.46));
	vec2 place = EYEDIR.xz / max(0.10, EYEDIR.y + 0.11);
	float veil = cloud_field(place * vec2(2.00, 6.50) + vec2(1.4, 2.0));
	float cover = smoothstep(mix(-0.61, 0.25, gas_day), mix(0.54, 0.73, gas_day), veil);
	cover *= smoothstep(0.015, 0.13, h);
	wash = mix(wash, cloud_ink.rgb, cover * mix(0.54, 0.42, gas_day));
	float sun = max(dot(EYEDIR, normalize(sun_at)), 0.0);
	float halo = pow(sun, 20.0) * 0.27 + pow(sun, 140.0) * 0.18;
	wash = mix(wash, vec3(1.0, 0.69, 0.38), halo * gas_day);
	wash += vec3(1.6, 0.98, 0.46) * smoothstep(0.9985, 0.9995, sun) * gas_day;
	COLOR = wash;
}
