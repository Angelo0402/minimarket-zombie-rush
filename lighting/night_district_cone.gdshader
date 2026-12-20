shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 edge_limits = vec4(11.0);
uniform float center_limit = 11.0;
varying vec3 cone_local;
void vertex(){ cone_local = VERTEX; }
float coarse(vec2 p){ return fract(sin(dot(p, vec2(79.91,42.23)))*25918.41); }
void fragment(){
	// Local plane Z points toward the display's aim direction. Read four side rays
	// plus the center ray from the existing cover volumes, not a depth buffer.
	float d = 5.7-cone_local.z;
	float side = cone_local.x;
	float a = atan(side,max(0.11,d));
	float u = clamp(a*4.584 + 2.0, 0.0, 4.0);
	float lim = mix(edge_limits.x,edge_limits.y,u);
	if(u >= 1.0) lim=mix(edge_limits.y,center_limit,u-1.0);
	if(u >= 2.0) lim=mix(center_limit,edge_limits.z,u-2.0);
	if(u >= 3.0) lim=mix(edge_limits.z,edge_limits.w,u-3.0);
	float r = length(vec2(side,d));
	float cutoff = 1.0-smoothstep(lim-0.72,lim+0.06,r);
	float lip = 1.0-smoothstep(0.365,0.49,abs(a));
	float center = 1.0-smoothstep(0.045,0.41,abs(a));
	float distance_fade = 1.0-smoothstep(2.4,11.4,r);
	float hot = exp(-r*0.29)*center;
	float asphalt=0.71+0.29*coarse(floor(vec2(side,d)*12.0));
	ALBEDO=mix(vec3(0.20,0.63,1.0),vec3(0.76,0.90,1.0),center*0.65+hot*0.32);
	ALPHA=(0.22+0.27*center+hot*0.26)*lip*cutoff*distance_fade*asphalt*smoothstep(0.13,0.66,r);
}
