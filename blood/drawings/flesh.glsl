in vec2 uv;
in vec2 near_;
flat in vec4 bugsA;
flat in vec4 bugsB;
flat in vec4 there;
flat in vec4 mood;
flat in vec4 great;

vec3 acid(float x) { return 0.55 + 0.45 * cos(6.2832 * (x + vec3(0.0, 0.36, 0.67))); }
float heard(int i) { i = clamp(i, 0, 7); return i < 4 ? low[i] : high[i - 4]; }
// The sound spread over both walls: deep in the middle, between the monitors,
// sharp at the far ends.
float spectrum(float x) {
    float b = abs(x - 1107.0) / (x < 1107.0 ? 1107.0 : 2190.0) * 6.0 + 1.0;
    float i = floor(b), f = b - i;
    return mix(heard(int(i)), heard(int(i) + 1), f * f * (3.0 - 2.0 * f));
}

// The flesh is never still: waves over waves, so no row of eyes stays a row
vec2 wobble(vec2 p) {
    float sway = 15.0 + song * (26.0 * loud + 24.0 * kick) + 34.0 * mood.w;
    vec2 w = vec2(62.0, 50.0) * wsin(p.yx * vec2(0.0041, 0.0047) + vec2(t * 0.11, 1.7 - t * 0.09));
    w += vec2(30.0, 34.0) * wsin((p + w).yx * vec2(0.0123, 0.0111) + vec2(2.1 - t * 0.17, t * 0.14));
    return w + sway * vec2(wsin(p.y * 0.0062 + t * 0.7) + 0.5 * wsin(p.y * 0.0231 - t * 1.1),
                           wsin(p.x * 0.0057 - t * 0.6) + 0.5 * wsin(p.x * 0.0213 + t * 0.9));
}
// Each hit sends a wave from the line over both walls, which pushes the skin aside
vec2 pushed(vec2 p) {
    vec2 push = vec2(0.0);
    if (song > 0.0) for (int i = 0; i < 4; i++) {
        if (waves[i] < 0.0) continue;
        vec2 a = p - vec2(strikes[i], lineY);
        float far = length(a) + 1.0, d = far - waves[i] * (2600.0 - 500.0 * waves[i]);
        push += a / far * exp(-d * d / 6400.0) * smoothstep(1.4, 0.2, waves[i]) * 74.0 * song;
    }
    return push;
}
// and a hit throws the whole skin at you, a little askew
vec2 thrown() { return vec2(1.0 - 0.13 * song * kick, song * kick * (turn - 0.5) * 0.16); }
float twist(vec2 a) { return mood.w * 1.5 * exp(-dot(a, a) / 640000.0) * sin((t - 8.2) * 1.4); }
vec2 rolled(vec2 a, float by) { float c = cos(by), s = sin(by); return vec2(c * a.x - s * a.y, s * a.x + c * a.y); }
// The place in the skin that is seen at p
vec2 seenAt(vec2 p) {
    vec2 w = p + wobble(p), b = thrown(), a = w - home;
    a = b.x * vec2(a.x - b.y * a.y, a.y + b.y * a.x) - pushed(p);
    return home + rolled(a, twist(a));
}
// and where on the screen a place in the skin is, near enough
vec2 whereIs(vec2 w) {
    vec2 a = w - home, b = thrown();
    a = rolled(a, -twist(a));
    vec2 p = w;
    for (int i = 0; i < 6; i++) {
        vec2 u = (a + pushed(p)) / b.x;
        u = vec2(u.x + b.y * u.y, u.y - b.y * u.x) / (1.0 + b.y * b.y);
        p = mix(p, home + u - wobble(p), 0.7);
    }
    return p;
}

// The bugs light the place.
vec3 lampAt(vec2 p) {
    vec2 spots[4] = vec2[4](bugsA.xy, bugsA.zw, bugsB.xy, bugsB.zw);
    vec3 lamp = vec3(0.0);
    for (int k = 0; k < 4; k++) {
        vec2 a = spots[k] - p;
        lamp += bugColor(k) * there[k] / (1.0 + dot(a, a) / 110000.0);
    }
    lamp *= 1.0 + song * (0.4 * loud + 1.0 * kick);
    return lamp / (1.0 + 0.45 * song * max(lamp.r, max(lamp.g, lamp.b)));
}
