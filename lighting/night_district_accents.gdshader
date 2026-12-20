shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, blend_add;

uniform vec4 tint : source_color = vec4(1.0, 0.14, 0.08, 0.7);
uniform bool plume = false;

float hash(vec2 p) {
	vec3 h=fract(p.xyx*vec3(0.1031,0.11369,0.13787));
	h+=dot(h,h.yzx+19.19);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float lobe(vec2 uv,vec2 center,vec2 span) {
	return 1.0-smoothstep(0.30,1.0,length((uv-center)/span));
}
void fragment() {
	vec2 q=UV;
	float a;
	if(plume) {
		// Frozen composition; no TIME or motion, and a tight translucent bound.
		float body=0.78*lobe(q,vec2(0.64,0.76),vec2(0.20,0.19));
		body+=0.76*lobe(q,vec2(0.57,0.58),vec2(0.27,0.22));
		body+=0.62*lobe(q,vec2(0.43,0.42),vec2(0.32,0.24));
		body+=0.51*lobe(q,vec2(0.29,0.30),vec2(0.25,0.24));
		float breakup=0.38*noise(q*vec2(11.0,8.0))+0.29*noise(q*vec2(25.0,16.0));
		a=clamp(body*(0.39+breakup),0.0,1.0)*tint.a;
		ALBEDO=mix(tint.rgb,tint.rgb*vec3(1.0,0.61,0.70),q.y);
	} else {
		float pool=lobe(q,vec2(0.5),vec2(0.49,0.49));
		float worn=0.64+0.36*hash(floor(q*vec2(50,70)));
		float streak=0.73+0.27*noise(q*vec2(20,4));
		a=pool*worn*streak*tint.a;
		ALBEDO=tint.rgb;
	}
	ALPHA=a;
}
