shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying vec3 surface_pos;
void vertex() {
	surface_pos=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p=surface_pos.xz;
	vec3 eye=CAMERA_POSITION_WORLD;
	float elevation=max(0.0,eye.y-surface_pos.y);
	float mirror_t=elevation/(elevation+2.648);
	float patch=smoothstep(-0.35,0.68,sin(p.x*1.17+p.y*.46)+.6*sin(p.y*1.43-p.x*.57));
	float ripple=sin(p.y*17.0+sin(p.x*4.8))*.08;
	vec3 glint=vec3(0.0);
	float strength=0.0;
	for(int side=0;side<2;side++) {
		float sign_x=side==0?-1.0:1.0;
		vec3 tint=side==0?vec3(.34,.64,.89):vec3(.96,.54,.20);
		for(int i=0;i<3;i++) {
			float z=i==0?38.95:(i==1?49.39:58.61);
			vec2 peak=mix(eye.xz,vec2(14.78*sign_x,z),mirror_t);
			vec2 d=p-peak;
			vec2 axis=normalize(peak-eye.xz+vec2(.0001));
			float along=dot(d,axis)/2.2;
			float across=dot(d,vec2(-axis.y,axis.x))/.46+ripple;
			float v=1.0/(1.0+along*along+across*across);
			v*=v;
			glint+=tint*v;
			strength+=v;
		}
	}
	float edge=smoothstep(0.0,.045,min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y)));
	ALBEDO=mix(vec3(.018,.035,.055),glint/max(.001,strength),clamp(strength*2.0,0.0,1.0));
	ALPHA=edge*(.09*patch+min(.59,strength)*(.5+.5*patch));
}
