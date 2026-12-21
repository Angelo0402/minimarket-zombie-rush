shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}
float puddle_band(vec2 p, vec2 span) {
    vec2 q = abs(p) / span;
    return 1.0 - smoothstep(0.42, 1.15, max(q.x, q.y));
}
float glow_at(vec3 p, vec3 dir, vec3 vsrc, vec2 span) {
    float t = (vsrc.z-p.z) / (abs(dir.z) < 0.02 ? -0.02 : dir.z);
    vec3 q = p + dir*t;
    return step(0.0, t)*puddle_band(q.xy-vsrc.xy, span);
}
float post_reflect(vec3 p, vec3 eye, vec3 mirror_lamp) {
    // Short anisotropic highlight around each mirrored bulb, not one long stripe:
    // closest approach of the eye ray is stable when circling the lamp.
    vec3 delta = mirror_lamp-p;
    float travel = dot(delta, eye) / max(dot(eye,eye),0.1);
    vec3 miss = delta-travel*eye;
    float shape = 1.0-smoothstep(0.13,0.62,length(miss*vec3(1.0,0.68,1.12)));
    float locality = 1.0-smoothstep(1.5,5.4,length((p-mirror_lamp).xz));
    return shape*locality*step(0.0,travel);
}
void fragment() {
    vec2 p=world_pos.xz;
    vec3 org=INV_VIEW_MATRIX[3].xyz;
    vec3 eye=normalize(world_pos-org);
    vec2 fine=floor(p*vec2(21.0,34.0));
    float grain=hash2(fine);
    float streak=hash2(floor(p*vec2(3.7,30.0)));
    eye.x+=0.023*(grain-0.5);
    eye.y+=0.10*(streak-0.5);
    float cyan=glow_at(world_pos,eye,vec3(0.0,-3.61,9.45),vec2(2.55,0.26));
    cyan+=glow_at(world_pos,eye,vec3(-1.46,-1.64,9.43),vec2(0.28,1.51));
    cyan+=glow_at(world_pos,eye,vec3(1.46,-1.64,9.43),vec2(0.28,1.51));
    float amber=glow_at(world_pos,eye,vec3(-9.75,-3.27,9.55),vec2(2.5,0.60));
    // Mirrored OPEN neon in the left window (cyan letters, orange underline)
    // and the facade neon strip: same cheap analytic reflection, no probe/SSR.
    cyan+=glow_at(world_pos,eye,vec3(-3.9,-1.92,9.38),vec2(0.85,0.30))*1.15;
    amber+=glow_at(world_pos,eye,vec3(-3.9,-1.66,9.38),vec2(0.85,0.10))*1.15;
    amber+=glow_at(world_pos,eye,vec3(0.0,-2.66,9.20),vec2(6.2,0.10))*0.55;
    cyan+=glow_at(world_pos,eye,vec3(0.0,-2.76,9.20),vec2(6.2,0.08))*0.40;
    float warm_posts=post_reflect(world_pos,eye,vec3(-5.43,-3.58,12.50));
    warm_posts+=post_reflect(world_pos,eye,vec3(5.43,-3.58,12.50));
    amber+=glow_at(world_pos,eye,vec3(12.45,-2.55,11.43),vec2(1.48,0.31));
    float patches = 0.32 + 0.68 * smoothstep(-0.59,0.33,sin(p.x*2.63+p.y*0.78)*cos(p.y*2.39-p.x*0.87)+0.21*sin(p.y*5.28));
    float wet = patches * (0.42 + grain*0.22+0.36*streak);
    float broken_posts = mix(0.32,1.0,smoothstep(0.22,0.66,grain*0.46+streak*0.54));
    amber += warm_posts * broken_posts * 1.5;
    float weight=cyan+amber;
    float far_fade=1.-smoothstep(17.0,28.0,length(world_pos-org));
    vec3 palette=vec3(0.02,0.66,0.91)*cyan + vec3(1.0,0.40,0.10)*amber;
    ALBEDO=palette/max(0.002,weight);
    ALPHA=clamp(weight*wet*far_fade*0.86,0.0,0.82);
}
