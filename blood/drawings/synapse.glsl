const vec2 GANGLION = vec2(1095.0, 775.0); // the hub in the gap between the walls
const vec3 WHITE = vec3(1.0, 0.96, 1.0);
vec3 violetOf(vec3 artTint) { return mix(mix(vec3(0.62, 0.36, 1.0), vec3(0.72, 0.45, 1.0) * artTint, 0.48 * tint), vec3(1.0, 0.16, 0.24), alarm * 0.82); }
vec3 cyanOf(vec3 artTint) { return mix(mix(vec3(0.24, 0.88, 0.98), vec3(0.35, 0.92, 1.0) * artTint, 0.42 * tint), vec3(1.0, 0.42, 0.32), alarm * 0.8); }
vec3 branchOf(int i, vec3 artTint) {
    vec3 c = mix(mix(violetOf(artTint), cyanOf(artTint), float(i) / 5.0), mix(vec3(1.0, 0.30, 0.68), artTint, 0.45 * tint), 0.35 * sin(float(i) * 1.4 + t * 0.2) + 0.25);
    return mix(c, vec3(1.0, 0.16, 0.24), alarm * 0.8);
}
float spineAt(float y) { return 810.0 + 22.0 * sin(y * 0.0045 + t * 0.55) + 14.0 * drum.x * sin(y * 0.009); }
// A drum sends an impulse up the spine
float impulse(float y) {
    float a = 0.0;
    for (int w = 0; w < 3; w++) if (waves[w] >= 0.0 && waves[w] < 1.8) a += exp(-abs(y - 1220.0 + waves[w] * 920.0) * 0.0085) * smoothstep(1.8, 0.05, waves[w]);
    return a;
}
// One of six organic axon branches spanning acephos from the bezel ganglion
float axonY(float xNorm, int idx) {
    float fi = float(idx);
    float spread = (fi - 2.5) * 165.0;
    float wave1 = sin(xNorm * (4.2 + fi * 0.65) - t * (0.45 + fi * 0.08) + fi * 1.3) * (38.0 + 28.0 * band(idx + 1));
    float wave2 = cos(xNorm * 8.5 + t * 0.9 + fi * 2.1) * (10.0 + 18.0 * drum[idx % 4]);
    float lyricGap = sung * 52.0 * sign(fi - 2.5) * smoothstep(0.08, 0.45, xNorm);
    return GANGLION.y + spread * smoothstep(0.0, 0.55, xNorm) + (wave1 + wave2) * smoothstep(0.0, 0.25, xNorm) + lyricGap;
}
// and along each of them
float fired(float xNorm, int i) {
    float a = 0.0;
    for (int w = 0; w < 3; w++) if (waves[w] >= 0.0 && waves[w] < 2.2) a += exp(-abs(xNorm - waves[w] * (0.78 + 0.14 * mod(float(i), 3.0))) * 14.0) * smoothstep(2.2, 0.08, waves[w]);
    return a;
}
// Three nodes sit on each: where, and how much of the last two drums has reached them
float nodeAt(int i, int n) { return 0.22 * float(n) + 0.07 * sin(float(i) * 2.3 + float(n) * 1.7); }
float nodeFire(float x, int i) {
    float a = 0.0;
    for (int w = 0; w < 2; w++) if (waves[w] >= 0.0 && waves[w] < 2.2) a += exp(-abs(x - waves[w] * (0.78 + 0.14 * mod(float(i), 3.0))) * 16.0);
    return a;
}
