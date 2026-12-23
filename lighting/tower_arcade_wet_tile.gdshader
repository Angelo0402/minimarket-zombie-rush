shader_type spatial;
render_mode specular_schlick_ggx;

// Analytic reflections of the actual ceiling strips and wall rails, not ray tracing.
// Visual quality requires a real rendered gameplay pass; headless checks are structural.
uniform vec3 room_origin;
varying vec3 local_p;
void vertex() {
	local_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-room_origin;
}
float band(float dist,float halfwidth,float blur) {
	return 1.0-smoothstep(halfwidth,halfwidth+blur,abs(dist));
}
void fragment() {
	vec2 p=local_p.xz;
	vec2 tile=abs(fract((p+vec2(.17,.36))/.74)-.5);
	float joint=smoothstep(.46,.495,max(tile.x,tile.y));
	float water=smoothstep(-.65,.54,.64*sin(p.y*1.1+p.x*.53)+.35*cos(p.x*2.1-p.y*.72));
	float wet=(.25+.67*water)*(1.0-.80*joint);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-room_origin-local_p);
	vec3 reflected=vec3(-eye.x,eye.y,-eye.z);
	vec2 ripple=.035*vec2(sin(p.y*10.0+p.x*4.0),sin(p.x*6.0-p.y*3.0));
	vec2 ceil_hit=p+reflected.xz*(3.02/max(reflected.y,.09))+ripple;
	float strip_id=clamp(floor((ceil_hit.y+10.0)/4.0),0.0,4.0);
	// F2 ceiling rows: local x=0 and 6.5, same five fixture centers per row.
	float strip_dx=min(abs(ceil_hit.x),abs(ceil_hit.x-6.5));
	float strip=band(strip_dx,.97,.28)*band(ceil_hit.y-(-8.0+4.0*strip_id),.065,.22);
	// West wall retained its location; only the east wall was moved.
	float side=reflected.x<0.0?-1.0:1.0;
	float rail_x=side<0.0?-4.33:10.83;
	float t=side*(rail_x-p.x)/max(abs(reflected.x),.012);
	float wall_z=p.y+t*reflected.z+ripple.y;
	float rail_id=clamp(floor((wall_z+10.175)/2.55),0.0,7.0);
	float rail=step(0.0,t)*band(t*reflected.y-2.60,.035,.25)*band(wall_z-(-8.9+2.55*rail_id),.94,.20);
	vec3 cyan=vec3(.04,.65,.82);
	vec3 pink=vec3(.84,.12,.37);
	vec3 lamps=mix(cyan,pink,mod(strip_id,2.0))*strip+mix(cyan,pink,mod(rail_id,2.0))*rail;
	float grazing=.35+.65*(1.0-clamp(eye.y,0.0,1.0));
	ALBEDO=mix(vec3(.13,.15,.20),vec3(.046,.051,.068),joint)*(1.0-.23*wet);
	ROUGHNESS=mix(.83,.26,wet);
	METALLIC=.05;
	EMISSION=vec3(.014,.018,.031)*(1.0-.56*joint)+lamps*wet*(.28+.75*grazing);
}
