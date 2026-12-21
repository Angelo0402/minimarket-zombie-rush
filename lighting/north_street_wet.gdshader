shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying vec2 street;
void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float x = street.x;
	float z = street.y;
	float ripple = sin(z*10.8 + sin(x*4.0)) * 0.13 + sin(z*23.0+x*2.0)*0.06;
	float dz = mod(z-70.0+6.0, 12.0)-6.0;
	float dx = abs(x)-4.15+ripple;
	float beam = exp(-dx*dx*2.4-dz*dz*0.16);
	float broken = 0.57+0.43*sin(z*19.0+sin(x*7.1+z));
	float patch = smoothstep(-0.5,0.65,sin(x*1.1+z*0.39)+sin(x*1.7-z*0.8));
	float edge = smoothstep(0.0,0.055,min(UV.x,1.0-UV.x)) * smoothstep(0.0,0.04,min(UV.y,1.0-UV.y));
	vec3 tint = mix(vec3(0.10,0.48,0.58),vec3(0.82,0.35,0.11),step(0.0,x));
	ALBEDO = mix(vec3(0.017,0.040,0.060),tint,beam*(0.5+0.5*broken));
	ALPHA = edge*(0.045*patch + beam*(0.13+0.36*broken)*(0.45+0.55*patch));
}
