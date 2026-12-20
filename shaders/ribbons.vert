#version 440
#extension GL_GOOGLE_include_directive : enable
#include "ribbons.glsl"
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(binding = 1) uniform sampler2D cover;
layout(location = 0) out vec4 at;    // across, half the width, u, how far it is turned over
layout(location = 1) out vec3 front;
layout(location = 2) out vec3 back;
layout(location = 3) out vec4 glow;  // light of its own, sheen of the corner, played, lane

// Loudness of one band, so many twentieths of a second ago: three to a number
float heard(int step, int band) {
    int i = clamp(step, 0, 47) * 8 + band, n = i / 3, q = n - 16 * (n / 16);
    int k = n / 16;
    mat4 m = k < 4 ? (k < 2 ? (k == 0 ? h0 : h1) : (k == 2 ? h2 : h3)) : (k < 6 ? (k == 4 ? h4 : h5) : (k == 6 ? h6 : h7));
    uint v = uint(m[q - 4 * (q / 4)][q / 4] + 0.5);
    return float((v >> uint(8 * (i - 3 * n))) & 255u) / 250.0;
}
float level(float u, int band) {
    float x = max(0.0, u) / SPEED * 20.0 + phase;
    int i = int(floor(x));
    float f = x - float(i), g = 1.0 - f;
    vec4 w = vec4(g * g * g, 3.0 * f * f * f - 6.0 * f * f + 4.0, 3.0 * g * g * g - 6.0 * g * g + 4.0, f * f * f) / 6.0;
    return dot(w, vec4(heard(i - 1, band), heard(i, band), heard(i + 1, band), heard(i + 2, band)));
}
vec3 silk(int i) {
    vec3 c = i < 4 ? (i < 2 ? (i == 0 ? vec3(0.96, 0.90, 0.78) : vec3(0.97, 0.74, 0.29)) : (i == 2 ? vec3(0.94, 0.49, 0.19) : vec3(0.86, 0.25, 0.17)))
                   : (i < 6 ? (i == 4 ? vec3(0.66, 0.13, 0.29) : vec3(0.40, 0.14, 0.43)) : (i == 6 ? vec3(0.17, 0.24, 0.58) : vec3(0.08, 0.50, 0.55)));
    if (tint > 0.0) { // the cover's own colors, as bright as ours
        vec3 a = textureLod(cover, vec2(0.08 + 0.12 * float(i), i % 2 == 0 ? 0.3 : 0.68), 0.0).rgb;
        float l = dot(a, vec3(0.3, 0.59, 0.11)), rich = max(a.r, max(a.g, a.b)) - min(a.r, min(a.g, a.b));
        a = max(vec3(0.0), l + (a - l) * 1.9);
        a *= (0.06 + dot(c, vec3(0.3, 0.59, 0.11))) / max(0.05, dot(a, vec3(0.3, 0.59, 0.11)));
        a = mix(a, vec3(1.0, 0.95, 0.86) * dot(a, vec3(0.3, 0.59, 0.11)), 0.45 * smoothstep(0.45, 0.85, dot(a, vec3(0.3, 0.59, 0.11))));
        c = mix(c, min(a, vec3(1.0)), tint * 0.68 * smoothstep(0.03, 0.14, rich));
    }
    return mix(c, (i % 2 == 0 ? vec3(1.0, 0.36, 0.22) : vec3(0.62, 0.07, 0.09)), alarm * 0.85);
}

void main() {
    int row = int(qt_MultiTexCoord0.y * float(LANES * ROWS - 1) + 0.5);
    int lane = row / ROWS, i = row - lane * ROWS;
    float side = qt_MultiTexCoord0.x > 0.5 ? 1.0 : -1.0, l = float(lane);
    // The first and last row of a lane are points: nothing shows between two lanes.
    float u = mix(span.x, span.y, clamp(float(i - 1) / float(ROWS - 3), 0.0, 1.0));

    float loud = song > 0.0 ? level(u, lane) * song : 0.0;
    float open = part * smoothstep(0.0, 1.0, (u - 815.0) / 430.0);
    float pitch = mix(PITCH, 42.0, open);
    float r = NEAR + PITCH * (l + 0.5);
    r = mix(r, lane < 4 ? 30.0 + 42.0 * l : 590.0 + 42.0 * (l - 4.0), open);
    r = mix(r, 41.0 + 6.5 * l, slim);
    pitch = mix(pitch, 6.5, slim);

    // Silk turning over as it runs: one lane after the other, so the turn sweeps
    // around the corner and leaves the colors in reverse. Whole turns to the hour.
    float x = t * 240.0 / 3600.0 - u / 3400.0 - l * 0.052 - 0.03 * wsin(l * 2.4 + 1.0);
    float fold = PI * (floor(x) + smoothstep(0.0, 1.0, min(1.0, fract(x) * 6.0)));
    float over = cos(fold);

    float wide = pitch * mix(0.41 + 0.05 * wsin(u * 0.0046 - t * 0.55 + l * 1.3), 0.08 + 0.72 * loud + 0.12 * kick, song);
    float played = song > 0.0 ? smoothstep(6.0, -6.0, u - head) : 1.0;
    wide *= mix(1.0, 0.8, (1.0 - played) * song);
    // Every drum hit runs down the ribbons as a whip: they swell, and are thrown aside.
    float whip = 0.0, crest = 0.0;
    for (int k = 0; k < 4; k++) {
        float d = waves[k] * 2600.0 - u, young = exp(-waves[k] * 1.1);
        if (waves[k] < 0.0 || d < -90.0) continue;
        float front = smoothstep(-90.0, 0.0, d) * exp(-max(d, 0.0) / 210.0) * young;
        whip += front * sin(d * 0.020 + 0.6);
        crest += front;
    }
    wide += pitch * song * (1.0 - slim) * 0.34 * min(crest, 1.3);
    wide = min(wide, r * 0.62); // not over the hub
    float half_ = max(1.3, wide * abs(over));
    // It sways at rest, and shakes with the high sounds and the voice.
    r += (1.0 - slim) * mix(5.0 * wsin(u * 0.0031 - t * 0.41 + l * 0.6),
        whip * pitch * 0.62 * (lane < 4 ? -1.0 : 1.0) * mix(lane == 7 ? 0.25 : lane < 2 ? 0.5 : 0.8, 1.0, open) + loud * pitch * 0.20 * wsin(u * 0.021 - t * 23.0 + l * 2.1) + open * voice * 9.0 * wsin(u * 0.016 - t * 17.0) * (lane < 4 ? 1.0 : -1.0), song);

    // Where that is: down, around the hub, and on
    float most = bend * PI * 0.5, a = clamp((u - HUB.y) / ARM, 0.0, most);
    vec2 along = vec2(sin(a), cos(a)), outward = vec2(-along.y, along.x);
    float rest = u < HUB.y ? u - HUB.y : u - HUB.y - a * ARM;
    vec2 p = HUB + outward * r + along * rest;
    float reach = half_ + 18.0;
    p += outward * side * reach;
    if (i == 0 || i == ROWS - 1) p = HUB + outward * r + along * rest;

    // Lights that travel: each minute, news, and one comet for every chat at work
    float lamp = song * 0.55 * crest, way = mod(t, 60.0) * 1500.0 - u;
    lamp += way > 0.0 ? exp(-way / 260.0) : exp(way / 24.0);
    if (news.z >= 0.0) {
        way = news.z * 1500.0 - (news.x > 1100.0 ? 3020.0 - u : u);
        lamp += 1.3 * (way > 0.0 ? exp(-way / 320.0) : exp(way / 24.0));
    }
    for (int k = 0; k < 4; k++) {
        float run = t / 7.2 + float(k) * 0.29;
        int on = (int(floor(run)) * 3 + k * 5) % LANES;
        way = fract(run) * 4200.0 - u;
        if (on == lane) lamp += (1.0 - song) * smoothstep(float(k), float(k) + 0.8, energy * 4.0) * (way > 0.0 ? exp(-way / 330.0) : exp(way / 16.0));
    }
    float corner = exp(-pow((a - 0.86 - 0.05 * wsin(t * 0.3)) / 0.20, 2.0)) * bend;

    front = silk(lane);
    back = silk(LANES - 1 - lane);
    at = vec4(side * reach, half_, u, over);
    glow = vec4(lamp, corner, played, l);
    gl_Position = qt_Matrix * vec4(p - off, 0.0, 1.0);
}
