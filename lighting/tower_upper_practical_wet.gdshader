shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 origin;
uniform vec3 source_a;
uniform vec3 source_b;
uniform vec3 tint_a : source_color = vec3(.45,.8,.84);
uniform vec3 tint_b : source_color = vec3(.90,.63,.39);
uniform vec2 half_widths = vec2(.975,.725);
uniform bool is_roof = false;
uniform vec3 base_tone : source_color = vec3(.23,.26,.3);
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;}
// Intersect the reflected view ray with the emitting wall plane. Fixtures extend along Z.
float practical(vec3 ray,vec3 fixture,float half_width,vec2 ripple){
	float dx=fixture.x-p.x;
	float t=dx/((ray.x<0.?-1.:1.)*max(abs(ray.x),.015));
	vec2 yz=p.yz+t*ray.yz+ripple;
	float dy=abs(yz.x-fixture.y), dz=abs(yz.y-fixture.z);
	return step(.01,t)*(1.-smoothstep(.065,.42,dy))*(1.-smoothstep(half_width,half_width+.40,dz));
}
void fragment(){
	vec2 uv=p.xz;
	vec2 f=abs(fract(uv*1.38+vec2(.29,.13))-.5);
	float grout=smoothstep(.47,.495,max(f.x,f.y));
	float water=smoothstep(-.62,.72,sin(uv.x*1.05+uv.y*.76)+.49*cos(uv.y*1.63-uv.x*.67));
	float film=(.20+.76*water)*(1.-.8*grout);
	vec2 ripple=.038*vec2(sin(uv.y*7.1+uv.x),cos(uv.x*5.2+uv.y*4.));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-origin-p), ray=vec3(-eye.x,eye.y,-eye.z);
	// Reflect the actual decorative strips along either wall, including those
	// that need no individual dynamic light. The nearest real strip is enough.
	float side=ray.x<0.?-1.:1.;
	float rail_x=(is_roof?4.4:4.34)*side;
	float rail_y=is_roof?.72:2.43;
	float t=(rail_x-p.x)/(side*max(abs(ray.x),.015));
	float hit_z=p.z+t*ray.z+ripple.y;
	float row=clamp(floor((hit_z+8.9)/2.8+.5),0.,6.);
	if(row==3.)row=hit_z<-.5?2.:4.; // elevator-gap strip intentionally absent
	float rail_z=-8.9+2.8*row;
	vec3 rail_fixture=side>0. && row==4.?source_b:vec3(rail_x,rail_y,rail_z);
	vec3 light=tint_a*practical(ray,source_a,half_widths.x,ripple)+tint_b*practical(ray,rail_fixture,half_widths.y,ripple);
	ALBEDO=base_tone*(1.-.46*grout)*(1.-.19*film);
	ROUGHNESS=mix(.84,.26,film);
	SPECULAR=.47;
	EMISSION=light*film*(.26+.48*(1.-clamp(eye.y,0.,1.)));
}
