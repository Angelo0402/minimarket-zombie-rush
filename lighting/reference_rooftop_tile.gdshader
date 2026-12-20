shader_type spatial;
render_mode diffuse_burley;
varying vec3 wp;

float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
}

void vertex(){
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 p=wp.xz;
	vec2 cell=floor(p*1.62);
	vec2 local=fract(p*1.62);
	vec2 edge=min(local,1.0-local);
	float grout=1.0-smoothstep(0.012,0.034,min(edge.x,edge.y));
	float h=hash21(cell);
	float pixel=hash21(floor(p*17.0));
	float puddle=smoothstep(0.30,0.78,sin(p.x*2.9+p.y*1.4)*sin(p.y*0.64+p.x*0.91)*0.5+0.5);
	float west=exp(-0.48*pow(abs(p.x+6.4),1.25))*exp(-0.13*abs(p.y-12.5));
	float east=exp(-0.58*pow(abs(p.x-6.4),1.19))*exp(-0.12*abs(p.y-3.0));
	vec3 tile=mix(vec3(0.11,0.068,0.20),vec3(0.233,0.157,0.31),h*0.78+pixel*0.22);
	ALBEDO=mix(tile,vec3(0.055,0.038,0.091),grout*0.78);
	EMISSION=(vec3(0.34,0.035,0.35)*west+vec3(0.76,0.25,0.045)*east)*puddle*(0.7+pixel*0.3)*0.79;
	ROUGHNESS=mix(0.82,0.31,puddle);
	SPECULAR=0.6;
}
