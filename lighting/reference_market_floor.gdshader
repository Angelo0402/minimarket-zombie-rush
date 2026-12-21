shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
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
 // Visual2-luz photo: dark blue-gray wet tile, not beige checker.
 vec3 slate_a=vec3(.105,.130,.170);
 vec3 slate_b=vec3(.080,.102,.140);
 vec3 base=mix(slate_a,slate_b,checker)*mix(.88,1.12,tile)*mix(.94,1.04,fleck)*mix(.94,1.06,wear);
 ALBEDO=mix(vec3(.045,.055,.075),base,tile_face);
 ROUGHNESS=mix(.70,.30,tile_face)+.06*tile;
 METALLIC=0.12;
 SPECULAR=0.65;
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
 // Photo streaks on the wet tile, all baked emission (no extra lights):
 // cyan rain-light pouring in from the doorway toward the aisle,
 float door_cyan=streak(w.x,0.0,1.55)*smoothstep(2.2,6.2,w.y)*(0.55+0.45*streak(w.x,-0.55,0.55));
 // orange shelf-side sheen, and the red OPEN reflection under its pier.
 float shelf_orange=streak(w.x,3.35,1.85)*smoothstep(-6.5,-1.0,w.y)*(1.0-smoothstep(5.5,8.6,w.y));
 float open_red=streak(w.x,2.32,0.62)*smoothstep(4.6,7.6,w.y);
 EMISSION=(vec3(.012,.016,.024)+vec3(.045,.075,.095)*fixture+vec3(.040,.085,.115)*along*threshold*panel+vec3(.030,.50,.66)*kick+vec3(.13,.065,.022)*warm+vec3(.026,.40,.56)*door_cyan+vec3(.34,.140,.030)*shelf_orange+vec3(.48,.038,.028)*open_red)*mix(.40,1.0,tile_face);
}
