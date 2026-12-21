shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool market_worn_finish = false;
varying vec3 loc;
void vertex(){ loc=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float tile_variation(vec2 p){ return fract(sin(dot(p,vec2(29.53,79.15)))*3829.42); }
float streak(float x,float center,float width) {
 return 1.0-smoothstep(width*.18,width,abs(x-center));
}
void fragment(){
 vec2 w=loc.xz;
 vec2 uv=w/0.72;
 vec2 cell=floor(uv);
 vec2 f=fract(uv);
 float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
 float tile_face=smoothstep(.008,.028,edge);
 float checker=mod(cell.x+cell.y,2.0);
 float tile=tile_variation(cell);
 float fleck=tile_variation(floor(w*35.0));
 float wear=tile_variation(floor(w*4.5));
 vec3 beige=vec3(.52,.462,.365);
 vec3 gray=vec3(.417,.408,.375);
 vec3 base=mix(beige,gray,checker)*mix(.89,1.10,tile)*mix(.95,1.03,fleck)*mix(.95,1.05,wear);
 ALBEDO=mix(vec3(.22,.209,.179),base,tile_face);
 ROUGHNESS=mix(.86,.65,tile_face)+.08*tile;
 if (market_worn_finish) {
  // Lower contrast, with patchy maintenance wear and narrow dirt in joints.
  float patch = smoothstep(-.48,.48,sin(w.x*.91+w.y*.43)*cos(w.y*.83-w.x*.23));
  float traffic = (1.0-smoothstep(1.1,5.9,abs(w.x-.25)))*patch;
  vec3 wash = mix(vec3(.48,.453,.412),vec3(.51,.472,.413),smoothstep(.08,.87,tile));
  float nick = .97+.05*fleck;
  vec3 finish = wash*nick*mix(.94,1.04,traffic)*mix(.975,1.025,wear);
  float lip = smoothstep(.017,.038,edge);
  ALBEDO = mix(vec3(.338,.323,.295),finish,mix(tile_face,lip,.30));
  ROUGHNESS = mix(.85,mix(.73,.59,traffic),tile_face);
  // Successive damp sole marks fade inward from the shop door.
  float step_id = floor((8.8-w.y)/.69);
  float side = mod(step_id,2.0)*2.0-1.0;
  vec2 sole = vec2((w.x-.13-side*.16)*8.0,(fract((8.8-w.y)/.69)-.50)*3.2);
  sole.x += side*.22*sole.y;
  float imprint = (1.0-smoothstep(.40,1.0,dot(sole,sole)))*
                  smoothstep(3.1,8.3,w.y)*(1.0-smoothstep(8.3,8.85,w.y));
  float damp = imprint*tile_face*mix(.55,.90,wear);
  ALBEDO *= 1.0-.13*damp;
  ROUGHNESS -= .11*damp;
 }
 METALLIC=0.018;
 // Blurred diffuse imprints beneath fluorescent tubes and at the cooler bank.
 // This is a baked-like world-space material, not a screen-space reflection.
 float fixture=0.0;
 for(int i=0;i<3;i++){
  float zc=5.25-float(i)*5.275;
  float patch=1.0-smoothstep(.78,2.1,abs(w.y-zc));
  fixture+=patch*(streak(w.x,-3.05,.85)+streak(w.x,3.05,.88));
 }
 float x=max(0.0,w.x+5.04);
 float along=smoothstep(-5.65,-5.15,w.y)*(1.0-smoothstep(6.0,6.40,w.y));
 float threshold=(1.0-smoothstep(0.0,2.73,x));
 float bay=abs(fract((w.y-5.20)/1.95+0.5)-0.5);
 float panel=.61+.39*(1.0-smoothstep(.25,.50,bay));
 // The kickplate band is diffused by two rubber runners, picked up
 // again by the exposed polished tile. Door gaps break the cyan trace.
 float lens=streak(bay,0.0,.48);
 float runner=max(1.0-smoothstep(2.10,2.23,abs(w.y-3.55)),
                  1.0-smoothstep(2.10,2.23,abs(w.y+2.13)));
 float floor_x=mix(-4.57,-3.73,runner);
 float kick_streak=streak(w.x,floor_x,mix(.39,.63,runner));
 float kick_spill=streak(w.x,floor_x+.18,mix(.64,1.02,runner));
 float kick=along*(.31+.69*lens)*(.53*kick_streak+.38*kick_spill);
 float warm=streak(w.x,3.1,2.0)*(1.0-smoothstep(.6,4.4,abs(w.y+5.9)));
 EMISSION=(vec3(.038,.033,.025)+vec3(.096,.091,.077)*fixture+vec3(.073,.103,.126)*along*threshold*panel+vec3(.033,.48,.63)*kick+vec3(.11,.07,.031)*warm)*mix(.46,1.0,tile_face);
}
