#version 440
#extension GL_GOOGLE_include_directive : enable
#include "scene.glsl"
// Arctic char under the surface, modelled in 3D (model/baku/fish.js): the whole
// fish is one net, read from a picture, and bends as it swims. Where each of them
// is follows from the clock, so they cross from one wall to the other. At rest
// two shoals go round the lake; to music they dance in two rings, and the last
// two fish are those that leap.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 skinAt;
layout(location = 1) out vec4 normal;       // and how far above the water
layout(location = 2) out vec4 spot;         // where it is seen, on the lake, and how deep
layout(location = 3) flat out vec4 hue;     // the sky's light; w: 1 in the air
layout(location = 4) out float finned;
layout(binding = 1) uniform sampler2D cover;
layout(binding = 2) uniform sampler2D grain;
layout(binding = 3) uniform sampler2D shape;
const int WIDE = 17, ROWS = 71, FISH = 22; // every second point round it is plenty at this size
const float TURN = 6.2831853;

float h(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
vec3 accent() { // as in scene.vert, the first of the two
    vec3 a = vec3(0.10, 0.95, 0.55);
    if (tint > 0.0) {
        vec3 best = vec3(0.5); float top = -1.0;
        for (int i = 0; i < 12; i++) {
            vec3 c = textureLod(cover, vec2(0.14 + 0.24 * float(i % 4), 0.18 + 0.32 * float(i / 4)), 0.0).rgb;
            float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b)), s = (hi - lo) * (0.4 + hi);
            if (s > top) { top = s; best = c; }
        }
        float l = dot(best, vec3(0.30, 0.59, 0.11)), grey = smoothstep(0.02, 0.10, max(best.r, max(best.g, best.b)) - min(best.r, min(best.g, best.b)));
        vec3 c = max(vec3(0.0), l + (best - l) * 1.9); float m = max(c.r, max(c.g, c.b));
        c = m > 0.02 ? mix(vec3(0.02), c / m, 0.96) : vec3(0.5);
        a = mix(a, mix(vec3(0.75, 0.85, 1.0), c, grey), tint);
    }
    a = mix(a, vec3(1.0, 0.12, 0.10), alarm * 0.8);
    return a * a;
}
// Where fish k is at time s: where it is seen on the lake, in world units, and how
// deep. Every turn fits a whole number of times into an hour.
vec3 place(int k, float s) {
    float f = float(k), shoal = float(k % 2), n = float(k / 2), hour = s * TURN / 3600.0;
    float drift = sin(hour * (170.0 + 11.0 * n) + f * 2.1), drift2 = sin(hour * (233.0 - 7.0 * n) + f * 4.7);
    float a = -hour * 50.0 + shoal * 3.14159 + n * 0.105 + 0.05 * drift; // round the lake, over both walls
    vec3 calm = vec3(1640.0 + 1470.0 * cos(a) + 60.0 * drift2, 1165.0 + 95.0 * sin(a) + 45.0 * sin(a * 3.0 + shoal) + (h(f) - 0.5) * 90.0 + 22.0 * drift, 0.45 + 0.25 * drift2);
    if (dance <= 0.0) return calm;
    // The dance: a ring before each wall, the one turning against the other, opening with the bass
    bool tall = k < 8; float way = tall ? -1.0 : 1.0, b = way * hour * (tall ? 300.0 : 260.0) + (tall ? f * TURN / 8.0 : (f - 8.0) * TURN / 12.0);
    float open = 0.90 + 0.26 * low.x + 0.18 * drum.x + 0.10 * sin(hour * 900.0), petal = open * (1.0 + 0.16 * sin(b * 3.0 + hour * 600.0));
    vec3 ring = (tall ? vec3(545.0, 1150.0, 0.0) : vec3(2080.0, 1168.0, 0.0)) + vec3((tall ? 330.0 : 640.0) * cos(b), (tall ? 88.0 : 104.0) * sin(b), 0.0) * petal;
    ring.z = 0.40 - 0.18 * low.y + 0.16 * sin(b * 2.0 + hour * 1500.0);
    return mix(calm, ring, dance);
}
void main() {
    int k = (gl_VertexIndex / WIDE) / ROWS, row = (gl_VertexIndex / WIDE) % ROWS, col = gl_VertexIndex % WIDE * 2;
    // Those on the other wall, or out of the water only now and then, cost nothing here
    vec3 at3 = vec3(0.0); float since = k == FISH - 1 ? leaps.x : leaps.z;
    bool gone = k >= FISH - 2 ? since < 0.0 || since > 2.1 : false;
    if (k < FISH - 2) { at3 = place(k, t); gone = at3.x < off.x - 170.0 || at3.x > off.x + size.x + 170.0; }
    if (gone) { gl_Position = vec4(-3.0, -3.0, 0.0, 1.0); skinAt = vec2(0.0); normal = spot = hue = vec4(0.0); finned = 0.0; return; }
    vec3 hi = texelFetch(shape, ivec2(col, row), 0).rgb, lo = texelFetch(shape, ivec2(col, row + ROWS), 0).rgb;
    vec3 q = (hi * 255.0 * 256.0 + lo * 255.0) / 65535.0 - 0.5; q.yz *= 0.5;
    vec3 n = texelFetch(shape, ivec2(col, row + 2 * ROWS), 0).rgb * 2.0 - 1.0, v = texelFetch(shape, ivec2(col, row + 3 * ROWS), 0).rgb;
    skinAt = vec2(float(col) / 32.0, (v.r * 255.0 * 256.0 + v.g * 255.0) / 65535.0); finned = v.b;
    bool leaper = k >= FISH - 2;
    float f = float(k), long_ = 0.82 + 0.42 * h(f + 30.0), age = k == FISH - 1 ? leaps.x : leaps.z, where = k == FISH - 1 ? leaps.y : leaps.w;
    // Swimming: a wave runs back along it, widest at the tail
    float back = 0.5 - q.x, beat = leaper ? age * 26.0 : t * TURN * round((1.15 + 0.5 * h(f + 3.0)) * 10.0) / 10.0 * 1.0 + f, swing = (0.010 + 0.085 * back * back) * (leaper ? 1.5 : 1.0 + dance * (0.35 * loud + 0.55 * abs(drum.y)));
    float phase = beat - back * 5.6; q.y += swing * sin(phase);
    float slope = swing * 5.6 * cos(phase); n = normalize(vec3(n.x - slope * n.y, n.y + slope * n.x, n.z));
    if (finned > 0.5 && abs(q.y) > 0.045) q.z += 0.012 * sin(t * 5.0 + f);

    float head, pitch = 0.0, roll, air = 0.0;
    if (!leaper) {
        vec3 next = place(k, t + 0.15); vec2 go = next.xy - at3.xy; go.y /= -0.5; // seen aslant
        head = atan(go.y, go.x); at3.z = -at3.z; long_ *= mix(105.0, 235.0, clamp((at3.y - 1020.0) / 380.0, 0.0, 1.0)); // length, in world units
        pitch = clamp((-next.z - at3.z) * 1.5, -0.5, 0.5);
        roll = 0.16 * sin(t * 0.9 + f * 1.7) + dance * (0.75 * drum.z * (h(f + 8.0) > 0.5 ? 1.0 : -1.0) + 0.45 * sin(t * TURN * 0.5 + f)); // they turn their flanks to the light
    } else {
        float u = fract(where * 0.01731), y = 44.0 + 16.0 * u, way = where > 1107.0 && where < 1400.0 ? 1.0 : h(floor(where)) > 0.5 ? 1.0 : -1.0, up = 8.5;
        if (where > 800.0 && where < 1107.0) way = -1.0; // none leaps into the gap
        float a = age - 0.12; long_ = 3.3;
        at3 = vec3((where - CX) / F * y + way * 3.0 * a, y, -0.35 + up * a - 4.9 * a * a);
        head = way > 0.0 ? 0.0 : 3.14159; pitch = atan(up - 9.8 * a, 4.5) * 0.92; roll = way * (0.4 + 0.7 * a); air = 1.0;
        q.z += 0.16 * sin(a * 7.0) * back * back;
        if (age < 0.0 || age > 2.1) long_ = 0.0;
    }
    // Roll, pitch, then turn
    float cr = cos(roll), sr = sin(roll), cp = cos(pitch), sp = sin(pitch), ch = cos(head), sh = sin(head);
    q = vec3(q.x, cr * q.y - sr * q.z, sr * q.y + cr * q.z); n = vec3(n.x, cr * n.y - sr * n.z, sr * n.y + cr * n.z);
    q = vec3(cp * q.x - sp * q.z, q.y, sp * q.x + cp * q.z); n = vec3(cp * n.x - sp * n.z, n.y, sp * n.x + cp * n.z);
    q = vec3(ch * q.x - sh * q.y, sh * q.x + ch * q.y, q.z) * long_; n = vec3(ch * n.x - sh * n.y, sh * n.x + ch * n.y, n.z);
    vec2 p;
    if (air > 0.5) { // in the air as it is
        vec3 w = at3 + q; p = vec2(CX + F * w.x / w.y, HY - F * (w.z - EYE) / w.y); normal = vec4(n, w.z); spot = vec4(w.xy, 0.0, p.y);
    } else { // under water, where the light that leaves it meets the surface; seen a little more from above than it would be
        float bent = 1.05, depth = -at3.z, Y = EYE * F / (at3.y - HY), X = (at3.x - CX) / F * Y;
        vec2 tip = textureLod(grain, vec2(X, Y) * 0.045 + q.xy * 0.00022 + vec2(t * 0.013, t * 0.009), 0.0).rg + textureLod(grain, vec2(X, Y) * 0.120 - q.xy * 0.0006 - vec2(t * 0.026, -t * 0.033), 0.0).gr - 1.0;
        p = at3.xy + vec2(q.x, -(q.y + bent * q.z) * 0.5) + tip * vec2(9.0, 13.0) * (0.4 + depth);
        normal = vec4(n, -depth); spot = vec4(vec2(X, Y) + q.xy * 0.02, depth, p.y);
    }
    hue = vec4(accent(), air);
    if (long_ == 0.0) p = vec2(-9.0);
    gl_Position = qt_Matrix * vec4(p - off, 0.0, 1.0);
}
