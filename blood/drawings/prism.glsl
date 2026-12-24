// The crystal stands exactly in the gap between the two walls.
const vec2 PRISM = vec2(1070.0, 740.0);
const float BEAM = 820.0; // where the shaft of light comes down

vec3 spectrumColor(float u) {
    // Physical visible dispersion: deep red -> amber -> gold -> emerald -> cyan -> indigo -> violet
    vec3 c = 0.55 + 0.45 * cos(TAU * (u * 0.82 + vec3(0.00, 0.14, 0.34)));
    return pow(max(c, 0.0), vec3(1.15));
}
vec3 rayColor(int i, vec3 artTint) {
    vec3 c = spectrumColor((float(i) + 0.5) / 8.0);
    return mix(mix(c, c * artTint * 1.25, 0.35 * tint), vec3(1.0, 0.22, 0.16), alarm * 0.78);
}
// Light travels along each ray, and a drum sends a flash down all of them.
float shimmer(int i, float dist) { return 0.78 + 0.22 * sin(dist * 0.018 - t * (3.2 + float(i) * 0.45) + float(i)); }
float strength(int i, float pulse) { return 0.42 + 1.15 * band(i) + 0.55 * voice + 0.75 * pulse; }
// The rays part around the words.
float parted(float x) { return sung * 0.09 * smoothstep(120.0, 900.0, x); }
