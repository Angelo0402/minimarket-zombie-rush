shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 exterior_paint : source_color = vec4(0.270588,0.325490,0.423529,1.0);
varying vec3 position_world;
varying float side_in;
void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side_in = step(0.9,-sign(position_world.x)*(MODEL_NORMAL_MATRIX*NORMAL).x);
}
void fragment() {
	// Both exact boxes have interior faces at x=±7.00. Keep the
	// original material on their end, cap and outward faces.
	float y = position_world.y;
	float z = position_world.z;
	// Old painted plaster over grout-lined wainscot; no lighting pass or height map.
	float panel = 1.0-smoothstep(1.0,1.025,y);
	float joint = smoothstep(.012,.042,abs(fract(z/1.28+.5)-.5));
	float base = smoothstep(.06,.12,y);
	float grime = (1.0-smoothstep(.12,.62,y))*(.36+.23*sin(z*2.1));
	float weather = sin(z*2.72+y*1.91)*cos(y*5.2-z*.44);
	float rail = smoothstep(.995,1.01,y)*(1.0-smoothstep(1.085,1.102,y));
	vec3 plaster = mix(vec3(.385,.366,.342),vec3(.420,.397,.369),weather*.5+.5);
	vec3 tile = mix(vec3(.216,.247,.244),vec3(.312,.346,.329),joint);
	vec3 painted = mix(plaster,tile,panel);
	painted = mix(painted,vec3(.306,.319,.291),rail);
	painted = mix(vec3(.148,.149,.139),painted,base);
	float inside_face = side_in*(1.0-step(.003,abs(abs(position_world.x)-7.0)));
	ALBEDO = mix(exterior_paint.rgb,painted*(1.0-.20*grime),inside_face);
	ROUGHNESS = mix(.68,mix(.88,.69,panel),inside_face);
}
