shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform float phase = 0.0;
uniform float opacity = 1.0;

float hash(vec2 q) {
	return fract(sin(dot(q,vec2(27.619,112.77)))*43758.5453);
}
float noise(vec2 q) {
	vec2 p=floor(q), a=fract(q);
	a=a*a*(3.0-2.0*a);
	return mix(mix(hash(p),hash(p+vec2(1.0,0.0)),a.x),mix(hash(p+vec2(0.0,1.0)),hash(p+vec2(1.0)),a.x),a.y);
}
void fragment(){
	float t=UV.x;
	float y=(UV.y*2.0-1.0);
	float travel=TIME*3.0+phase;
	float turb=noise(vec2(t*8.5-travel,y*2.55+phase));
	float fine=noise(vec2(t*19.0-2.0*travel,y*4.8+phase));
	float shift=(noise(vec2(t*7.0-0.8*travel,phase))-0.5)*0.48*smoothstep(0.08,0.55,t);
	float w=0.72+0.23*turb+0.1*fine;
	float rim=abs(y-shift)/w;
	float tail=1.0-smoothstep(0.68+0.18*turb,0.99,t);
	float curl=clamp((0.48+0.55*turb+0.24*fine),0.0,1.0);
	float density=(1.0-smoothstep(0.24,0.98,rim))*tail*curl;
	float heat=clamp((1.0-rim)*1.35-t*0.72+0.30*turb,0.0,1.0);
	vec3 hot=mix(vec3(0.94,0.11,0.012),vec3(1.0,0.49,0.045),smoothstep(0.10,0.63,heat));
	hot=mix(hot,vec3(1.0,0.88,0.38),smoothstep(0.67,1.0,heat));
	ALBEDO=hot;
	ALPHA=min(0.73,density*0.79)*opacity;
}
