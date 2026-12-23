shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float hash2(vec2 p) {
    // Two multiplies and fract, not a texture lookup or time-dependent grain.
    vec3 m = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
    m += dot(m, m.yzx + 19.19);
    return fract((m.x + m.y) * m.z);
}
float puddle_band(vec2 p, vec2 span) {
    vec2 q = abs(p) / span;
    return 1.0 - smoothstep(0.42, 1.15, max(q.x, q.y));
}
float glow_at(vec3 p, vec3 dir, vec3 vsrc, vec2 span) {
    // Clamp the projection denominator without flipping the ray at grazing yaw.
    float dz = (dir.z < 0.0 ? -1.0 : 1.0) * max(abs(dir.z), 0.025);
    float t = (vsrc.z-p.z) / dz;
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
    vec2 fine=floor(p*vec2(13.0,18.0));
    float grain=hash2(fine);
    float streak=hash2(floor(p*vec2(3.3,12.0)));
    eye.x+=0.008*(grain-0.5);
    eye.y+=0.024*(streak-0.5);
    float cyan=glow_at(world_pos,eye,vec3(0.0,-3.61,9.45),vec2(2.55,0.26));
    cyan+=glow_at(world_pos,eye,vec3(-1.46,-1.64,9.43),vec2(0.28,1.51));
    cyan+=glow_at(world_pos,eye,vec3(1.46,-1.64,9.43),vec2(0.28,1.51));
    float amber=glow_at(world_pos,eye,vec3(-9.75,-3.27,9.55),vec2(2.5,0.60));
    // All street practical light positions (existing StreetWetLook/front/parking
    // and South Loop fixtures). Mirrored y is relative to the film at .019m.
    float warm_posts=post_reflect(world_pos,eye,vec3(-5.43,-3.58,12.50));
    warm_posts+=post_reflect(world_pos,eye,vec3(5.43,-3.58,12.50));
    warm_posts+=post_reflect(world_pos,eye,vec3(-12.2,-3.862,20.7));
    warm_posts+=post_reflect(world_pos,eye,vec3(12.2,-3.862,20.7));
    warm_posts+=post_reflect(world_pos,eye,vec3(-11.8,-3.862,29.1));
    warm_posts+=post_reflect(world_pos,eye,vec3(11.8,-3.862,29.1));
    float warm_canopy=post_reflect(world_pos,eye,vec3(-10.5,-2.262,10.38));
    float cool_threshold=post_reflect(world_pos,eye,vec3(-0.3,-2.442,9.86));
    float blue_pool=post_reflect(world_pos,eye,vec3(8.5,-4.662,17.0));
    cyan+=cool_threshold*0.70;
    amber+=warm_canopy*0.80;
    amber+=glow_at(world_pos,eye,vec3(12.45,-2.55,11.43),vec2(1.48,0.31));
    // Coarser world-space puddle islands split the projected fixture shapes.
    // A weak base film preserves glints outside pockets; grain only breaks
    // their edges instead of competing with the path or enemy silhouettes.
    float bed = sin(p.x*1.38+p.y*0.71)*cos(p.y*1.70-p.x*0.56);
    float islands = smoothstep(-0.30,0.48,bed+(streak-0.5)*0.27);
    float wet = mix(0.15,0.79,islands) * (0.80+0.20*grain);
    float broken_posts = mix(0.34,0.96,islands);
    amber += warm_posts * broken_posts * 1.24;
    float blue=blue_pool*broken_posts*0.88;
    float weight=cyan+amber+blue;
    float far_fade=1.0-smoothstep(15.0,26.0,length(world_pos-org));
    vec3 palette=vec3(0.12,0.55,0.72)*cyan + vec3(0.93,0.49,0.23)*amber + vec3(.30,.44,.88)*blue;
    ALBEDO=palette/max(0.002,weight);
    ALPHA=clamp(weight*wet*far_fade*0.61,0.0,0.55);
}
