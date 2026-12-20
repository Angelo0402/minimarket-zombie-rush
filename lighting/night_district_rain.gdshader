shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform float rain_clock = 0.0;
uniform vec2 field_center = vec2(0.0);
varying float brightness;
void vertex(){
	float phase = INSTANCE_CUSTOM.x;
	float speed = mix(0.83,1.41,INSTANCE_CUSTOM.y);
	float h = fract(phase - rain_clock * speed);
	// Wrap horizontal field in a camera-sized square; every fixed streak has its own phase.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 p = mod(center.xz + vec2(0.70,0.43)*h - field_center + 14.0,28.0)-14.0;
	vec3 delta=vec3(field_center.x+p.x-center.x,0.46 + h*7.6,field_center.y+p.y-center.z);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*delta;
	brightness=INSTANCE_CUSTOM.z * smoothstep(0.02,0.13,h) * (1.0-smoothstep(0.78,1.0,h));
}
void fragment(){
	ALBEDO=vec3(0.63,0.77,0.92);
	float vertical = smoothstep(0.0,0.3,UV.y)*(1.0-smoothstep(0.56,1.0,UV.y));
	ALPHA=vertical * brightness * 0.49;
}
