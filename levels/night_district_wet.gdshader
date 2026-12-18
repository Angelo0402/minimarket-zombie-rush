shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

varying vec3 wp;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(128.5,163.4))) * 41958.7);
}
float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float pool(vec2 xy, vec2 at, vec2 radius) {
	vec2 local = (xy-at)/radius;
	return 1.0-smoothstep(0.62,1.0,dot(local,local)+0.14*grain(xy*5.0));
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float city_skirt = max(smoothstep(12.0,27.0,abs(p.x)), smoothstep(12.0,30.0,abs(p.y-5.5)));
	float coarse = grain(p*1.13);
	float fine = hash(floor(p*49.0));
	float sidewalk = smoothstep(6.77,6.82,abs(p.x));
	float curb = smoothstep(6.73,6.78,abs(p.x)) - smoothstep(6.84,6.88,abs(p.x));
	float seams = max(1.0-smoothstep(0.005,0.027,abs(fract(p.y/1.34)-0.5)),1.0-smoothstep(0.009,0.026,abs(fract(p.x/1.22)-0.5))) * sidewalk;
	float wet = max(pool(p,vec2(-3.30,14.1),vec2(2.1,2.0)),pool(p,vec2(3.7,15.4),vec2(2.0,3.8)));
	wet = max(wet,pool(p,vec2(-3.3,7.6),vec2(2.8,1.8)));
	wet = max(wet,pool(p,vec2(4.1,5.0),vec2(2.6,2.9)));
	wet = max(wet,pool(p,vec2(-0.90,11.2),vec2(2.4,0.88)));
	wet = max(wet,pool(p,vec2(2.86,0.7),vec2(1.96,1.41)));
	wet = max(wet,pool(p,vec2(-2.33,-5.1),vec2(2.45,1.9)));
	vec3 asphalt = vec3(0.103,0.120,0.138) + coarse*0.058 + fine*0.030;
	vec3 concrete = vec3(0.130,0.148,0.153) + coarse*0.072 + fine*0.042;
	vec3 base = mix(asphalt,concrete,sidewalk);
	base *= 1.0-0.32*seams;
	base *= 1.0+0.40*curb;
	float stripe = (1.0-smoothstep(0.047,0.075,abs(p.x))) * step(0.63,fract((p.y+1.6)/3.5));
	float road_edge = (1.0-smoothstep(0.035,0.062,abs(abs(p.x)-5.96))) * (1.0-step(0.96,fract(p.y/6.0)));
	float wear = smoothstep(0.35,0.68,grain(p*10.0)) * (0.52+0.48*fine);
	base = mix(base,vec3(0.29,0.27,0.179),min(1.0,(stripe*1.08+road_edge*0.42)*wear));
	float zig=(grain(vec2(p.y*2.1,3.0))-0.5)*0.9 + sin(p.y*0.56)*0.35;
	float crack = (1.0-smoothstep(0.014,0.044,abs(p.x+1.13+zig))) * smoothstep(0.19,0.56,grain(vec2(p.y*0.26,1.7)));
	float hinge = 4.0+sin(p.x*1.8)*0.21+0.21*grain(p*3.0);
	crack=max(crack, (1.0-smoothstep(0.011,0.032,abs(p.y-hinge))) * smoothstep(0.45,0.63,grain(vec2(p.x*0.33,2.1))));
	base *= (1.0-0.45*crack) * (1.0-0.31*wet);
	float ripples = grain(vec2(p.x*6.0,p.y*21.0)) * 0.055;
	vec3 cold = vec3(0.072,0.15,0.223);
	vec3 amber = vec3(0.194,0.10,0.039);
	float reflected_red = max(pool(p,vec2(-5.65,7.86),vec2(1.05,2.58)),pool(p,vec2(6.14,16.67),vec2(0.64,2.45)));
	float reflected_blue = pool(p,vec2(2.64,10.54),vec2(0.74,4.8));
	base = mix(base, vec3(0.080,0.098,0.120)+grain(p*0.68)*0.024, city_skirt*0.89);
	ALBEDO = base;
	METALLIC = wet*0.12;
	ROUGHNESS = mix(0.88,0.19+ripples,wet);
	SPECULAR = mix(0.24,0.57,wet);
	// Baked color streaks stay legible on the inexpensive compatibility renderer.
	EMISSION = base * 0.20 + wet * (0.14*cold + 0.42*amber*reflected_red + 0.40*cold*reflected_blue) * (0.64+6.0*ripples);
}
