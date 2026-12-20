// Curtains of light: five sheets hang one behind another, each with a sharp hem
// that winds over both walls and rays that stand in it, all leaning to one point
// far overhead as they do in the real sky. Only smooth curves, so nothing breaks.
// Along a ray all but the height stays the same, so the mesh of the scene stands
// in narrow strips along them and this is worked out once for each.
float hash(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float soft(float x) { // noise along a line, smooth to its second slope
    float i = floor(x), g = x - i; g = g * g * g * (g * (g * 6.0 - 15.0) + 10.0);
    return mix(hash(i + 71.0), hash(i + 72.0), g);
}
const float SIZE[5] = float[5](1.45, 1.05, 0.76, 0.54, 0.38); // the nearest hangs overhead, the farthest low and small
const float HANG[5] = float[5](150.0, 262.0, 348.0, 414.0, 462.0);

void curtains(float u, out vec4 hems, out vec4 glows, out vec4 falls, out vec4 last) {
    float slow = t * 0.05, lift = 0.0, light = 0.55 + 0.12 * energy;
    if (song > 0.0) { // the bands stand along the sky, notes flare where they are played, drums run outward through the rays
        float b = bandAt(u / 3294.0 * 0.94 + 0.03), play = 0.75 * b * b + 0.20 * b;
        for (int q = 0; q < 3; q++) { vec4 n = noteAt(q); for (int j = 0; j < 4; j += 2) if (n[j] >= 0.0) {
            float w = (u - n[j + 1]) / (110.0 + 300.0 * n[j]), one = (1.0 - exp(-n[j] * 16.0)) * exp(-n[j] * 2.0 - w * w);
            play += 1.5 * one; lift += one;
        } }
        for (int q = 0; q < 4; q++) if (rings0[q] >= 0.0) {
            float w = (abs(u - CX) - rings0[q] * 1500.0) / 210.0, one = exp(-w * w - rings0[q] * 1.5);
            play += 0.9 * one; lift += 0.7 * one;
        }
        light += song * play * 1.15; lift *= song;
    }
    float swing = 1.0 + 0.6 * song * loud, air = 0.0;
    for (int k = 0; k < 5; k++) {
        float fk = float(k), size = SIZE[k], v = (u - CX) / size + fk * 1911.0 + 5000.0;
        // The hem: long bends with smaller folds riding on them
        float w1 = v * 0.0016 + slow * (0.75 - 0.1 * fk), w2 = v * 0.0046 - slow * 1.2 + 1.5 * sin(w1 * 1.4), w3 = v * 0.0118 + slow * 1.9 + 1.7 * sin(w2 * 0.8);
        float s2 = sin(w2), s3 = sin(w3);
        float hem = HANG[k] + size * (78.0 * sin(w1 + fk * 1.9) + swing * (40.0 * s2 + 13.0 * s3) - 50.0 * lift);
        float here = smoothstep(0.12, 0.95, soft(v * 0.00105 - slow * 0.42 + fk * 7.3)) * (0.40 + 0.75 * smoothstep(0.0, 1.0, soft(v * 0.0037 + slow * 0.9 + fk * 3.1)));
        float fold = 0.45 + 0.90 * smoothstep(0.0, 1.2, abs(cos(w2) * 0.75 + cos(w3) * 0.30)); // brighter where it is seen edge-on
        // Rays, drifting along the hem and crowding where it folds
        float r = v + 60.0 * s2 + 16.0 * s3;
        float ray = 0.46 * soft(r * 0.0090 + slow * 1.7) + 0.30 * soft(r * 0.024 - slow * 2.8) + 0.24 * soft(r * 0.056 + slow * 4.2);
        ray = smoothstep(0.12, 0.88, ray);
        float glow = light * fold * here * (0.40 + 0.95 * ray * ray) * (1.0 - 0.13 * fk), fall = 1.0 / (size * (60.0 + 270.0 * ray * ray) * (1.0 + 0.6 * lift));
        air += light * here * (1.0 - 0.13 * fk);
        if (k < 4) { hems[k] = hem; glows[k] = glow; falls[k] = fall; } else last.xyz = vec3(hem, glow, fall);
    }
    last.w = air;
}
