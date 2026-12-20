shader_type spatial;
render_mode cull_disabled;
varying vec2 field;
float hash(vec2 x) { return fract(sin(dot(x,vec2(39.93,13.57)))*43758.11); }
float cloud(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	field=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p=field;
	float grain=hash(floor(p*24.0));
	float tone=cloud(p*0.31);
	float cracks=abs(sin(p.x*0.8+p.y*0.71+cloud(p*1.40)*2.5));
	float ridge=(1.0-smoothstep(0.015,0.072,cracks))*smoothstep(0.46,0.73,cloud(p*0.65+31.0));
	float smear=smoothstep(0.64,0.81,cloud(p*0.36+11.0))*smoothstep(0.25,0.8,tone);
	vec3 base=vec3(0.29,0.299,0.306)*(0.77+grain*0.28+tone*0.31);
	ALBEDO=mix(base,vec3(0.100,0.106,0.10),clamp(ridge*0.75+smear*0.52,0.0,0.8));
	ROUGHNESS=mix(0.89,0.57,smear);
	SPECULAR=0.31;
}
