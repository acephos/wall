#version 440
#extension GL_GOOGLE_include_directive : enable
#include "scene.glsl"
#include "aurora.glsl"
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 at;                // in world units
layout(location = 1) flat out vec3 hue;          // the sky's light, and the one above it
layout(location = 2) flat out vec3 hue2;
layout(location = 3) flat out vec3 lights;       // how bright the sky is over the left and the right, and the moon
layout(location = 4) out vec4 hems;              // the curtains on this ray: how low each hangs,
layout(location = 5) out vec4 glows;             // how bright it is and how soon it fades
layout(location = 6) out vec4 falls;
layout(location = 7) out vec4 last;              // the fifth, and what they all spread into the air
layout(location = 8) out vec2 swell;             // how the great waves tip the lake here
layout(binding = 1) uniform sampler2D cover;

vec3 vivid(vec3 c) {
    float l = dot(c, vec3(0.30, 0.59, 0.11));
    c = max(vec3(0.0), l + (c - l) * 1.9);
    float m = max(c.r, max(c.g, c.b));
    return m > 0.02 ? mix(vec3(0.02), c / m, 0.96) : vec3(0.5);
}
// Swells: from under the fall always, and one from every drum, right across both walls
vec2 swells(vec2 p) {
    float down = max(p.y - HY, 0.5), dist = EYE * F / down, foot = dist * dist / (F * EYE);
    vec2 q = vec2((p.x - CX) / F * dist, dist) - PLUNGE; float r = length(q) + 0.1, n = 0.0;
    n += 0.016 * exp(-r / 60.0) * sin(r * 0.62 - t * 3.4) * smoothstep(4.0, 1.0, foot) + 0.013 * exp(-r / 130.0) * sin(r * 0.26 - t * 2.0) * smoothstep(9.0, 3.0, foot);
    if (song > 0.0) for (int i = 0; i < 8; i++) {
        float age = i < 4 ? rings0[i] : rings1[i - 4];
        if (age < 0.0) continue;
        float wave = 9.0 + 5.0 * age, x = r - 52.0 * age, k = x / (9.0 * (0.6 + age));
        n += song * 0.052 * exp(-k * k - age * 0.5) * cos(x * 6.2831853 / wave) * smoothstep(4.4, 3.2, age) * smoothstep(0.0, 0.12, age) * smoothstep(wave * 0.5, wave * 0.12, foot);
    }
    return q / r * n;
}
void main() {
    // Columns stand along the rays of the aurora, which below the horizon are mirrored
    float row = qt_MultiTexCoord0.y, y = mix(area.y, area.w, area.y < HY ? row : row * row * (1.5 - 0.5 * row));
    vec2 span = area.xz;
    float l0 = span.x - CX, r0 = span.y - CX; // wide enough for the nearest and the farthest row
    float u = CX + mix(min(l0 * 1.12, l0 * 0.92), max(r0 * 1.12, r0 * 0.92), qt_MultiTexCoord0.x);
    at = vec2(CX + (u - CX) * ((y > HY ? 2.0 * HY - y : y) + 5200.0) / 5600.0, y);
    swell = y < HY ? vec2(0.0) : swells(at);
    curtains(u, hems, glows, falls, last);
    vec3 a = vec3(0.10, 0.95, 0.55), b = vec3(0.50, 0.24, 1.0);
    if (tint > 0.0) { // the two colors of the cover that say most, unlike each other
        vec3 best = vec3(0.5), next = vec3(0.5); float top = -1.0;
        vec3 c[12];
        for (int i = 0; i < 12; i++) {
            c[i] = textureLod(cover, vec2(0.14 + 0.24 * float(i % 4), 0.18 + 0.32 * float(i / 4)), 0.0).rgb;
            float hi = max(c[i].r, max(c[i].g, c[i].b)), lo = min(c[i].r, min(c[i].g, c[i].b)), s = (hi - lo) * (0.4 + hi);
            if (s > top) { top = s; best = c[i]; }
        }
        vec3 one = vivid(best); top = -1.0; next = best;
        for (int i = 0; i < 12; i++) {
            float hi = max(c[i].r, max(c[i].g, c[i].b)), lo = min(c[i].r, min(c[i].g, c[i].b));
            float s = distance(vivid(c[i]), one) * (hi - lo + 0.03);
            if (s > top) { top = s; next = c[i]; }
        }
        vec3 two = vivid(next);
        if (distance(one, two) < 0.45) two = clamp(mix(one, one.brg, 0.45), 0.0, 1.0); // a cover of one color: its neighbor
        float grey = smoothstep(0.02, 0.10, max(best.r, max(best.g, best.b)) - min(best.r, min(best.g, best.b)));
        a = mix(a, mix(vec3(0.75, 0.85, 1.0), one, grey), tint); b = mix(b, mix(vec3(0.45, 0.55, 0.85), two, grey), tint);
    }
    a = mix(a, vec3(1.0, 0.12, 0.10), alarm * 0.8);
    hue = a * a; hue2 = b * b; // as light
    float l = 0.0, r = 0.0;
    for (int k = 0; k < 3; k++) { vec4 n = noteAt(k); for (int j = 0; j < 4; j += 2) if (n[j] >= 0.0) {
        float g = (1.0 - exp(-n[j] * 14.0)) * exp(-n[j] * 2.2), w = smoothstep(700.0, 2300.0, n[j + 1]); l += g * (1.0 - w); r += g * w; } }
    float beat = kick * 0.35;
    lights = vec3(0.50 + song * (0.55 * (low.x + low.y + low.z) / 3.0 + 0.35 * l + beat + 0.25 * voice),
                  0.50 + song * (0.55 * (high.x + high.y + high.z) / 3.0 + 0.35 * r + beat + 0.25 * voice), 1.0);
    gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
