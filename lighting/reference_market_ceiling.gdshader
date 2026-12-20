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
 vec3 plaster=mix(vec3(.46,.43,.37),vec3(.60,.568,.49),variance)*mix(.97,1.03,fine);
 ALBEDO=mix(vec3(.305,.288,.254),plaster,panel);
 ROUGHNESS=.91;
}
