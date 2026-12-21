shader_type spatial;
render_mode diffuse_burley, specular_disabled;
varying vec2 loc;
void vertex(){ loc=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
 vec2 p=(loc+vec2(.17,.18))/vec2(1.35,1.80);
 vec2 cell=fract(p);
 float edge=min(min(cell.x,1.0-cell.x),min(cell.y,1.0-cell.y));
 float panel=smoothstep(.009,.024,edge);
 float variance=fract(sin(dot(floor(p),vec2(51.535,147.17)))*2127.17);
 float fine=fract(sin(dot(floor(loc*18.0),vec2(91.3,35.7)))*3312.14);
 vec3 plaster=mix(vec3(.34,.315,.27),vec3(.46,.425,.36),variance)*mix(.97,1.03,fine);
 ALBEDO=mix(vec3(.305,.288,.254),plaster,panel);
 ROUGHNESS=.91;
 // Baked fixture sheen so the ceiling is not a black slab (photo): warm
 // pool over the shelf side (+x), cyan over the coolers (-x), fading with
 // distance from the fluorescent rows. Emission only, zero light cost.
 float warm_pool=smoothstep(-.5,3.4,loc.x);
 float cyan_pool=smoothstep(.5,-3.6,loc.x);
 float row=0.0;
 for(int i=0;i<3;i++){ float zc=5.25-float(i)*5.275; row=max(row,1.0-smoothstep(.6,3.2,abs(loc.y-zc))); }
 EMISSION=(vec3(.30,.135,.045)*warm_pool+vec3(.03,.16,.22)*cyan_pool)*(.25+.75*row)*panel*.55;
}
