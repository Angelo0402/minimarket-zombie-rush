shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying vec3 street;

void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Intersect the reflected sightline with the height of a row of street lamps.
// Each row has just four fixtures; clamping prevents invented lights beyond it.
vec2 reflections(vec2 point, vec2 slope, float height, float first_z, float lamp_x, vec2 ripple) {
	vec2 hit = point + slope * height + ripple;
	float closest = first_z + 12.0 * clamp(floor((hit.y-first_z)/12.0+0.5),0.0,3.0);
	float dz = (hit.y-closest)/(0.52+0.26*abs(slope.y));
	vec2 dx = (vec2(hit.x)+vec2(lamp_x,-lamp_x))/(0.39+0.13*abs(slope.x));
	vec2 falloff = 1.0/(1.0+dx*dx+dz*dz);
	return falloff*falloff;
}

void fragment() {
	vec2 p = street.xz;
	vec3 eye = CAMERA_POSITION_WORLD - street;
	float dist2 = dot(eye,eye);
	float incidence = clamp(eye.y*inversesqrt(max(dist2,0.01)),0.0,1.0);
	vec2 slope = -eye.xz/max(eye.y,0.25);
	float wiggle = sin(p.y*13.5+p.x*3.7+sin(p.x*3.1-p.y*0.7));
	float puddles = smoothstep(-0.9,0.62,sin(p.x*1.17+p.y*0.38)+sin(p.x*1.83-p.y*0.67));
	vec2 ripple = vec2(wiggle*0.14,wiggle*0.24);
	vec2 lamps = reflections(p,slope,3.33-street.y,70.0,4.78,ripple)
		+ reflections(p,slope,3.22-street.y,118.0,4.35,ripple);
	float glancing = (1.0-incidence)*(1.0-incidence);
	float wet = (0.22+0.78*puddles)*(0.76+0.24*wiggle)*(0.48+0.52*glancing);
	vec2 reflected = lamps*wet/(1.0+dist2*0.00065);
	float sky = (0.035+0.13*glancing)*puddles;
	float film = sky+reflected.x+reflected.y;
	vec3 color = sky*vec3(0.055,0.11,0.19)+reflected.x*vec3(0.33,0.84,0.96)+reflected.y*vec3(1.0,0.62,0.26);
	float edge = smoothstep(0.0,0.035,min(UV.x,1.0-UV.x))*smoothstep(0.0,0.025,min(UV.y,1.0-UV.y));
	ALBEDO = color/max(film,0.001);
	ALPHA = edge*min(film,0.78);
}
