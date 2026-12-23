shader_type sky;

// Celestial details are pinned to world direction: no time, sprite, or HUD.
float hash3(vec3 p) {
    return fract(sin(dot(p, vec3(17.123, 39.754, 61.628))) * 4136.193);
}
// Static world-direction cloud deck. Bounded plane projection has no panorama seam.
// Four bilinear noise samples, no raymarch, sampling textures, animation or extra pass.
float cloud_hash(vec2 p) {
	vec3 q=fract(vec3(p.x,p.y,p.x)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float mist_noise(vec2 p) {
	vec2 a=floor(p), w=fract(p);
	w=w*w*(3.0-2.0*w);
	return mix(mix(cloud_hash(a),cloud_hash(a+vec2(1.,0.)),w.x),
		mix(cloud_hash(a+vec2(0.,1.)),cloud_hash(a+vec2(1.,1.)),w.x),w.y);
}
void sky() {
    vec3 d = normalize(EYEDIR);
    float elevation = max(0.0, d.y);
    vec3 horizon = vec3(0.050, 0.087, 0.166);
    vec3 zenith = vec3(0.018, 0.033, 0.082);
    vec3 c = mix(horizon, zenith, smoothstep(0.01, 0.58, elevation));

    vec2 plane = d.xz / (.23 + .77*elevation);
    vec2 deck = vec2(plane.x+.45*plane.y, plane.y-.24*plane.x);
    vec2 wind = deck * vec2(.92, 1.61) + vec2(7.38,-4.65);
    float mass = .57*mist_noise(wind)+.30*mist_noise(wind*2.14+vec2(3.41,-1.72))
               +.13*mist_noise(wind*4.71+vec2(-1.13,6.43));
    float wisps = smoothstep(.42,.77,mist_noise(deck*vec2(1.47,4.22)+vec2(-9.33,2.36)));
    float cloud = smoothstep(.37,.64,mass)*smoothstep(-.05,.07,d.y);
    float veil = wisps*(1.-cloud)*.27*smoothstep(.01,.23,elevation);
    // Directional city glow stays low behind the skyline; the zenith remains navy.
    float city = max(0.,dot(d,normalize(vec3(-.64,.01,-.77))));
    city *= city*(1.-smoothstep(.03,.34,elevation))*smoothstep(-.07,.01,d.y);
    c += vec3(.042,.025,.015)*city;

    // Use a spherical grid only once per ray; keep sparse points above the skyline.
    vec2 coords = vec2(atan(d.x, -d.z) * 21.0, elevation * 24.0);
    vec2 cell = floor(coords);
    float pick = hash3(vec3(cell, 0.17));
    vec2 anchor = vec2(hash3(vec3(cell, 0.63)), hash3(vec3(cell, 0.91))) * 0.56 + 0.22;
    vec2 local = fract(coords) - anchor;
    float star = (1.0 - smoothstep(0.018, 0.063, length(local))) * step(0.84, pick);
    star *= smoothstep(0.045, 0.15, elevation);
    c += vec3(0.20, 0.26, 0.32) * star * (0.57 + pick * 0.34);

    vec3 moon_dir = normalize(vec3(0.43, 0.218, -1.0));
    float moon_distance = distance(d, moon_dir);
    float moon = 1.0 - smoothstep(0.030, 0.032, moon_distance);
    float halo = exp(-26.0 * moon_distance) * smoothstep(0.022, 0.035, moon_distance);
    c += vec3(0.054, 0.068, 0.095) * halo;
    vec2 m = vec2(dot(d-moon_dir, normalize(cross(vec3(0.0,1.0,0.0),moon_dir))), d.y-moon_dir.y);
    float crater_a = 1.0-smoothstep(0.007, 0.009, length(m-vec2(-0.011,0.008)));
    float crater_b = 1.0-smoothstep(0.004, 0.006, length(m-vec2(0.008,-0.009)));
    vec3 moon_tone = vec3(0.79, 0.84, 0.95) - vec3(0.105,0.10,0.10)*(crater_a+crater_b);
    c = mix(c,moon_tone,moon);
    // Layer the deck last so it occludes stars and the moon instead of pinning
    // bright dots on top. Thinner banks take a cold edge near the moon.
    float edge = 1.-smoothstep(.43,.64,mass);
    float moonlight = 1.-smoothstep(.05,.73,moon_distance);
    vec3 bank = mix(vec3(.024,.040,.067),vec3(.081,.123,.158),edge);
    bank += vec3(.027,.049,.055)*edge*moonlight + vec3(.032,.021,.016)*city;
    c = mix(c,vec3(.072,.105,.142),veil);
    COLOR = mix(c,bank,.94*cloud);
}
