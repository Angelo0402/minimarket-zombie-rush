shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}
float wet_from(vec2 p,vec2 lamp) {
	vec2 d=abs(p-lamp)/vec2(1.9,2.7);
	return 1.0-smoothstep(0.12,1.0,length(d));
}
void fragment() {
	vec2 p=world_pos.xz;
	float irregular = sin(p.x*4.18+p.y*3.6)*cos(p.y*2.0-p.x*2.9);
	float mask = smoothstep(-0.28,0.58,irregular+0.36*sin(p.x*0.98+p.y*1.27));
	float speckle=hash2(floor(p*vec2(8.0,19.0)));
	float gold = wet_from(p,vec2(-5.11,11.7)); 
	gold+=wet_from(p,vec2(5.02,5.3));
	gold+=0.68*wet_from(p,vec2(-4.6,-4.5));
	float angle = 1.0-smoothstep(0.18,0.9,abs(normalize(INV_VIEW_MATRIX[3].xyz-world_pos).y));
	ALBEDO=vec3(0.89,0.38,0.083);
	ALPHA=clamp(gold*mask*(0.28+speckle*0.72)*(0.19+angle*0.38),0.0,0.48);
}
