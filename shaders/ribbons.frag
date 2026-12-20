#version 440
#extension GL_GOOGLE_include_directive : enable
#include "ribbons.glsl"
layout(location = 0) in vec4 at;
layout(location = 1) in vec3 front;
layout(location = 2) in vec3 back;
layout(location = 3) in vec4 glow;
layout(location = 4) in vec3 normal;
layout(location = 5) in vec3 thread;
layout(location = 6) in vec2 fall;
layout(location = 0) out vec4 fragColor;

uint pcg(uint v) {
    v = v * 747796405u + 2891336453u;
    uint w = ((v >> ((v >> 28u) + 4u)) ^ v) * 277803737u;
    return (w >> 22u) ^ w;
}

void main() {
    float d = abs(at.x) - at.y, u = at.z, n = at.x / max(at.y, 1.0);
    float edge = fwidth(at.x) * 0.75;
    float body = smoothstep(edge, -edge, d);
    // Its shadow on those before it: near and sharp while it lies low, wide and soft when lifted
    float below = abs(at.x - fall.x) - at.y, soft = fall.y;
    float shadow = 0.66 * smoothstep(soft * 1.7, -soft * 0.9, below);
    if (body <= 0.0) { // more than half of what is drawn is only that
        shadow = max(shadow, 0.40 * exp(-d / 4.0) * smoothstep(16.0, 9.0, d));
        if (shadow <= 0.002) discard;
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }
    vec3 c = mix(back, front, smoothstep(-0.05, 0.05, at.w));
    // Satin: soft all over, with a sheen that lies across its threads and slides along as it moves
    vec3 up = normalize(normal), run = normalize(thread);
    const vec3 LAMP = vec3(-0.42, -0.58, 0.698), HALF = vec3(-0.228, -0.315, 0.921), FILL = vec3(0.62, 0.45, 0.643);
    float lit = max(0.0, dot(up, LAMP)), filled = max(0.0, dot(up, FILL));
    float lies = dot(run, HALF), sheen = sqrt(max(0.0, 1.0 - lies * lies)) * smoothstep(0.0, 0.5, dot(up, HALF));
    sheen *= sheen; sheen *= sheen; sheen *= sheen; // eighth power
    float fine = sheen * sheen; fine *= fine; fine *= fine * fine; // and a narrow one
    float facing = max(0.0, up.z), rim = (1.0 - facing) * (1.0 - facing);
    float weave = fract(52.98 * fract(floor(at.x * 1.4) * 0.0671 + glow.w * 0.37)) - 0.5;
    float gloss = max(0.0, dot(up, HALF)); gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss;
    vec3 cloth = c * (0.13 + 0.74 * lit + 0.15 * filled) * (1.0 + 0.07 * weave);
    cloth += (c * 0.75 + 0.10) * 0.34 * sheen * gloss + (c * 0.5 + 0.5) * 0.30 * fine * gloss * (1.0 + 0.6 * weave);
    cloth += c * c * rim * 0.30;
    c = cloth * mix(1.0, 0.50, (1.0 - glow.z) * song);
    c += (c * 1.4 + 0.12) * min(glow.x, 1.4);
    // The song's place: one bright edge over all eight
    float here = abs(u - head);
    c += song * vec3(1.0, 0.95, 0.86) * (smoothstep(5.0, 2.0, here) + 0.5 * exp(-here / 34.0) * glow.z);
    // A sharp sound throws glints over them, most on the treble's own ribbons.
    // None where the innermost turn: there they would be squeezed.
    if (song * snap > 0.02 && (glow.w > 1.5 || u < HUB.y || u > HUB.y + TURN)) {
        float x = u / 34.0, cell = floor(x);
        uint dice = pcg(uint(cell + 64.0) + 911u * uint(glow.w + 0.5) + 65537u * uint(spark + 0.5));
        float on = step(glow.w < 1.5 ? 0.62 : 0.90, float(dice & 1023u) / 1023.0);
        vec2 g = vec2((fract(x) - 0.5) * 34.0, at.x - (float((dice >> 10u) & 255u) / 255.0 - 0.5) * at.y * 1.2);
        c += on * snap * vec3(1.0, 0.97, 0.90) * 1.6 * (exp(-abs(g.x) * 0.22 - abs(g.y) * 0.9) + exp(-abs(g.x) * 0.9 - abs(g.y) * 0.25) + 0.5 * exp(-dot(g, g) * 0.03));
    }
    shadow = max(shadow, 0.40);
    fragColor = vec4(c * body * light, max(body, shadow)) * qt_Opacity;
}
