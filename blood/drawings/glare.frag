// The light of the music, for every fourth point: the waves of the hits, and
// northern lights that rise from the line, as high as it sounds there.
out vec4 fragColor;

void main() {
    vec2 p = off - RIM + uv * (size + 2.0 * RIM);
    vec3 show = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        if (waves[i] < 0.0) continue;
        vec2 a = p - vec2(strikes[i], lineY);
        float far = length(a) + 1.0, d = far - waves[i] * (2600.0 - 500.0 * waves[i]), fade = smoothstep(1.4, 0.2, waves[i]);
        show += acid(strikes[i] * 0.0017 + far * 0.0003) * fade * (exp(-d * d / 6400.0) * 0.20 + exp(-0.07 * (sqrt(d * d + 9.0) - 1.5)) * 0.42);
    }
    float level = spectrum(p.x + 46.0 * wsin(p.y * 0.008 + t * 2.0)), up = lineY - p.y;
    float curtain = 0.62 + 0.38 * wsin(p.x * 0.031 + 2.2 * wsin(p.y * 0.006 - t * 1.3) + t * 1.7);
    float tall = up > 0.0 ? exp(-up / (40.0 + 620.0 * level * level)) : exp(up / (30.0 + 90.0 * level));
    show += acid(p.x * 0.00032 + t * 0.03 - up * 0.0004) * tall * curtain * level * (0.50 + 0.5 * kick);
    fragColor = vec4(show * song, 1.0);
}
