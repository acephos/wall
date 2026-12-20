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
layout(location = 5) flat out vec4 neon;  // a leaper's own light, while music plays
layout(binding = 1) uniform sampler2D cover;
layout(binding = 2) uniform sampler2D grain;
layout(binding = 3) uniform sampler2D shape;
const int WIDE = 17, ROWS = 71, FISH = 24; // the last four are for leaping
const int LEAPERS = 4; // every second point round it is plenty at this size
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
// Fish live in meters on the lake: X across, Y away from us, and how deep. A char is about
// 0.7 m long; at 20 to 35 m away that is 40 to 100 pixels, as the camera would see it.
const float ROUND = 1.0 / 3600.0;
// The leader of a shoal swims a long loop over both walls, now gliding, now beating hard.
// s is how far along it is: swimming faster only moves it on sooner, so it never jumps back.
float along(float shoal, float s_) { return s_ * 0.78 + 1.9 * sin(s_ * 0.11 + shoal * 2.0) + 0.9 * sin(s_ * 0.29 + shoal); } // bursts and glides
vec2 loop_(float shoal, float d) { // a point on the loop, d meters along it
    float a = d / 23.0 + shoal * 3.1;
    return vec2(18.5 * sin(a) + 2.0 * sin(a * 3.0 + shoal), 27.5 + 5.5 * sin(2.0 * a + 0.7 + shoal) + 1.0 * sin(a * 5.0));
}
vec3 place(int k, float s) {
    float f = float(k), shoal = float(k % 2), n = float(k / 2);
    // Calm: each follows the leader's track a little behind and to one side, as a school does
    float back = 0.6 + 2.8 * h(f + 11.0) + 0.25 * n, side = (h(f + 12.0) - 0.5) * 2.6;
    float d = along(shoal, s) - back;
    vec2 p0 = loop_(shoal, d), p1 = loop_(shoal, d + 0.5), dir = normalize(p1 - p0);
    vec2 calm = p0 + vec2(-dir.y, dir.x) * side + vec2(sin(s * (0.31 + 0.1 * h(f)) + f), cos(s * (0.27 + 0.1 * h(f + 1.0)) + f)) * 0.35;
    float deep = 0.45 + 0.35 * h(f + 13.0) + 0.12 * sin(s * 0.21 + f);
    if (dance <= 0.0) return vec3(calm, deep);
    // To music: a mill, as shoals make: all round one center the same way, the inner ones faster.
    // The bass draws them in; every drum scatters them outward, and they close again.
    bool tall = shoal < 0.5;
    vec2 mid = tall ? vec2(-8.8, 17.0) : vec2(6.5, 26.0);
    float r = (tall ? 1.1 : 1.4) + (tall ? 1.9 : 2.6) * h(f + 14.0), w = 0.95 / r * (1.0 + 0.25 * h(f + 15.0));
    float age = rings0.x < 0.0 ? 9.0 : rings0.x, scatter = exp(-age * 3.2) * (1.0 - exp(-age * 30.0)) * song;
    float ang = w * s + TURN * h(f + 16.0);
    r *= 1.0 - 0.22 * low.x; r += (0.6 + 1.2 * h(f + 17.0)) * scatter;
    vec3 mill = vec3(mid + vec2(cos(ang), sin(ang) * 0.85) * r, 0.30 + 0.25 * h(f + 18.0) + 0.10 * sin(ang * 2.0) - 0.12 * low.y);
    return mix(vec3(calm, deep), mill, dance);
}
void main() {
    int k = (gl_VertexIndex / WIDE) / ROWS, shell_ = k >= FISH ? 1 : 0; if (shell_ == 1) k -= LEAPERS; // after the fish, a skin of light about each leaper
    int row = (gl_VertexIndex / WIDE) % ROWS, col = gl_VertexIndex % WIDE * 2;
    // Those on the other wall, or out of the water only now and then, cost nothing here
    vec3 at3 = vec3(0.0); vec2 L = k >= FISH - LEAPERS ? leapOf(FISH - 1 - k) : vec2(-1.0); float since = L.x;
    bool gone = k >= FISH - LEAPERS ? since < 0.0 || since > 1.6 || (shell_ == 1 && song <= 0.0) : false;
    if (k < FISH - LEAPERS) { at3 = place(k, t); float sx = CX + F * at3.x / at3.y; gone = sx < off.x - 140.0 || sx > off.x + size.x + 140.0; }
    if (gone) { gl_Position = vec4(-3.0, -3.0, 0.0, 1.0); skinAt = vec2(0.0); normal = spot = hue = neon = vec4(0.0); finned = 0.0; return; }
    vec3 hi = texelFetch(shape, ivec2(col, row), 0).rgb, lo = texelFetch(shape, ivec2(col, row + ROWS), 0).rgb;
    vec3 q = (hi * 255.0 * 256.0 + lo * 255.0) / 65535.0 - 0.5; q.yz *= 0.5;
    vec3 n = texelFetch(shape, ivec2(col, row + 2 * ROWS), 0).rgb * 2.0 - 1.0, v = texelFetch(shape, ivec2(col, row + 3 * ROWS), 0).rgb;
    skinAt = vec2(float(col) / 32.0, (v.r * 255.0 * 256.0 + v.g * 255.0) / 65535.0); finned = v.b;
    bool leaper = k >= FISH - LEAPERS;
    float f = float(k), long_ = 0.55 + 0.30 * h(f + 30.0), age = L.x, where = L.y;
    float head, pitch = 0.0, roll, air = 0.0, speed = 1.0, sway = 1.0;
    vec3 next = vec3(0.0);
    if (!leaper) {
        next = place(k, t + 0.2); vec2 go = next.xy - at3.xy; speed = length(go) / 0.2; head = atan(go.y, go.x);
        vec3 prev = place(k, t - 0.2); vec2 was = at3.xy - prev.xy; float turn = was.x * go.y - was.y * go.x; turn /= max(dot(go, go), 1e-4);
        pitch = clamp((at3.z - next.z) * 2.5, -0.4, 0.4); // rising, nose up
        roll = clamp(turn * 0.8, -0.6, 0.6) + 0.06 * sin(t * 0.9 + f * 1.7); // they lean into a turn, and their flanks flash
        sway = clamp(speed / 0.9, 0.35, 2.2);
    } else {
        // A real leap: about 4.2 m/s up and 1.6 m/s on, gravity brings it back in under a second
        float a = age - 0.10, y = leapY(where), way = leapWay(where);
        at3 = vec3((leapX(where) - CX) / F * y + way * 1.6 * a, y, -(-0.30 + 4.2 * a - 4.9 * a * a)); // z here is depth, as for the rest
        head = way > 0.0 ? 0.0 : 3.14159; pitch = atan(4.2 - 9.8 * a, 1.6) * 0.95; roll = way * (0.15 + 0.5 * a);
        air = -at3.z > 0.0 ? 1.0 : 0.0; long_ = mix(0.70, 1.10, song); // to music, a larger creature of light
        sway = 1.6 * exp(-max(a, 0.0) * 2.0) + 0.3;
        if (age < 0.0 || age > 1.6) long_ = 0.0;
    }
    // Swimming: a wave runs back along it, widest at the tail; it beats as fast as it swims
    float back = 0.5 - q.x, beat = leaper ? age * 22.0 : spin(TURN * (1.6 + 1.1 * sway)) + f * 1.7;
    float swing = (0.008 + 0.075 * back * back) * sway;
    float phase = beat - back * 5.6; q.y += swing * sin(phase);
    float slope = swing * 5.6 * cos(phase); n = normalize(vec3(n.x - slope * n.y, n.y + slope * n.x, n.z));
    if (finned > 0.5 && abs(q.y) > 0.045) q.z += 0.012 * sin(spin(5.0) + f);
    // Roll, pitch, then turn
    float cr = cos(roll), sr = sin(roll), cp = cos(pitch), sp = sin(pitch), ch = cos(head), sh = sin(head);
    q = vec3(q.x, cr * q.y - sr * q.z, sr * q.y + cr * q.z); n = vec3(n.x, cr * n.y - sr * n.z, sr * n.y + cr * n.z);
    q = vec3(cp * q.x - sp * q.z, q.y, sp * q.x + cp * q.z); n = vec3(cp * n.x - sp * n.z, n.y, sp * n.x + cp * n.z);
    q = vec3(ch * q.x - sh * q.y, sh * q.x + ch * q.y, q.z) * long_; // meters
    n = vec3(ch * n.x - sh * n.y, sh * n.x + ch * n.y, n.z);
    if (shell_ == 1) q += n * max(0.05, 2.2 * at3.y / F); // its skin of light, a few centimeters out (never under two pixels)
    // Where it is seen: from 6 m above the water. Under it, light bends at the surface, so it looks
    // shallower than it is, and the waves shift it about.
    vec3 w3 = vec3(at3.x + q.x, at3.y + q.y, (air > 0.5 ? -at3.z : -at3.z * 0.72) + q.z);
    vec2 p = vec2(CX + F * w3.x / w3.y, HY + F * (EYE - w3.z) / w3.y);
    if (air > 0.5) { normal = vec4(n, w3.z); spot = vec4(w3.xy, 0.0, p.y); }
    else {
        float depth = at3.z;
        vec2 tip = textureLod(grain, w3.xy * 0.045 + vec2(t * 0.013, t * 0.009), 0.0).rg + textureLod(grain, w3.xy * 0.120 - vec2(t * 0.026, -t * 0.033), 0.0).gr - 1.0;
        p += tip * vec2(6.0, 8.0) * (0.4 + depth) * (F / w3.y) * 0.05;
        normal = vec4(n, -depth); spot = vec4(w3.xy, depth, p.y);
    }
    hue = vec4(accent(), air);
    neon = vec4(leapNeon(where), leaper ? song : 0.0) * vec4(1.0, 1.0, 1.0, shell_ == 1 ? -1.0 : 1.0);
    if (long_ == 0.0 || (shell_ == 1 && air < 0.5)) p = vec2(-9.0);
    gl_Position = qt_Matrix * vec4(p - off, 0.0, 1.0);
}
