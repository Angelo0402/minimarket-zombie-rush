shader_type sky;

float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float elevation = max(0.0,dir.y);
	float bearing = atan(dir.x,-dir.z);
	float band = floor(elevation*62.0)/62.0;
	vec3 hue = mix(vec3(1.0,0.20,0.39),vec3(0.23,0.05,0.66),smoothstep(0.01,0.61,band));
	hue = mix(hue,vec3(0.095,0.025,0.32),smoothstep(0.30,0.86,band));
	vec2 samplegrid = floor(vec2(bearing*47.0,band*37.0));
	float stripe = hash21(vec2(floor(samplegrid.x/7.0)+samplegrid.y*7.0,samplegrid.y));
	float fringe = hash21(vec2(floor(samplegrid.x/3.0),samplegrid.y+6.0));
	if (samplegrid.y > 3.0 && stripe > 0.54 && fringe > 0.13) {
		hue = mix(hue,vec3(0.98,0.22,0.60),0.32+stripe*0.19);
	}
	vec2 sun_uv = floor(vec2((bearing-0.33)*84.0,(elevation-0.082)*84.0))/84.0;
	float radius = length(sun_uv*vec2(1.0,1.16));
	hue = mix(hue,vec3(1.,0.45,0.15),0.37*(1.0-smoothstep(0.02,0.14,radius)));
	if(radius<0.060) {
		hue = mix(vec3(1.0,0.77,0.26),vec3(1.0,0.31,0.26),smoothstep(0.014,0.056,abs(sun_uv.y)));
	}
	COLOR = hue * 0.69;
}
