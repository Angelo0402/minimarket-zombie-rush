shader_type sky;

// Celestial details are pinned to world direction: no time, sprite, or HUD.
float hash3(vec3 p) {
    return fract(sin(dot(p, vec3(17.123, 39.754, 61.628))) * 4136.193);
}
void sky() {
    vec3 d = normalize(EYEDIR);
    float elevation = max(0.0, d.y);
    vec3 horizon = vec3(0.050, 0.087, 0.166);
    vec3 zenith = vec3(0.018, 0.033, 0.082);
    vec3 c = mix(horizon, zenith, smoothstep(0.01, 0.58, elevation));

    // Use a spherical grid only once per ray; keep sparse points above the skyline.
    vec2 coords = vec2(atan(d.x, -d.z) * 21.0, elevation * 24.0);
    vec2 cell = floor(coords);
    float pick = hash3(vec3(cell, 0.17));
    vec2 anchor = vec2(hash3(vec3(cell, 0.63)), hash3(vec3(cell, 0.91))) * 0.56 + 0.22;
    vec2 local = fract(coords) - anchor;
    float star = (1.0 - smoothstep(0.026, 0.081, length(local))) * step(0.73, pick);
    star *= smoothstep(0.045, 0.15, elevation);
    c += vec3(0.45, 0.57, 0.72) * star * (0.57 + pick * 0.34);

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
    COLOR = c;
}
