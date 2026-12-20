#version 440
#extension GL_GOOGLE_include_directive : enable
#include "scene.glsl"
layout(location = 0) in vec2 skinAt;
layout(location = 1) in vec4 normal;
layout(location = 2) in vec4 spot;
layout(location = 3) flat in vec4 hue;
layout(location = 4) in float finned;
layout(location = 0) out vec4 fragColor;
layout(binding = 2) uniform sampler2D grain;
layout(binding = 4) uniform sampler2D skin;
void main() {
    vec3 n = normalize(normal.xyz); bool air = hue.w > 0.5;
    vec3 eye = air ? vec3(0.0, -1.0, 0.1) : vec3(0.0, -0.72, 0.69);
    float facing = dot(n, eye);
    if (finned < 0.5 && facing < 0.0) discard; // the far side of it
    if (air && normal.w < 0.0) discard;
    facing = abs(facing); if (finned > 0.5 && dot(n, eye) < 0.0) n = -n;
    vec3 c = texture(skin, skinAt).rgb; c *= c;
    float moon = max(0.0, dot(n, vec3(0.40, -0.30, 0.86))), rim = pow(1.0 - facing, 2.5);
    float down = max(spot.w - HY, 1.0), up = down / sqrt(down * down + F * F), k = 1.0 - up, mirror = k * k; mirror = mirror * mirror * k;
    vec3 light; float a;
    if (air) {
        light = vec3(0.55, 0.66, 0.86) * (0.30 + 1.6 * moon) + hue.rgb * 0.16;
        c = c * light * 1.25 + (vec3(0.5, 0.6, 0.75) + hue.rgb * 0.5) * (rim * 0.4 + 0.7 * pow(moon, 22.0)); a = 1.0;
    } else {
        // Light comes down through the waves in threads
        vec2 w = spot.xy; float v1 = texture(grain, w * 0.11 + vec2(t * 0.011, -t * 0.007)).r, v2 = texture(grain, w * 0.22 + vec2(-t * 0.016, t * 0.012)).g;
        float thread = max(0.0, 1.0 - abs(v1 + v2 - 1.0) * 4.5); thread *= thread;
        float bass = song * (0.8 * low.x + 0.5 * kick);
        light = vec3(0.62, 0.62, 0.66) * (0.34 + 1.1 * moon + 1.2 * thread) + hue.rgb * (0.10 + 0.7 * bass);
        c = c * light * (1.45 - 0.5 * spot.z) + hue.rgb * rim * (0.05 + 0.55 * bass);
        c *= 1.0 - 0.45 * smoothstep(1100.0, 1330.0, spot.w); // quieter behind what is written
        a = (1.0 - mirror) * mix(0.95, 0.55, smoothstep(0.3, 1.3, spot.z)) * (1.0 - 0.35 * finned) * (finned > 0.5 ? 1.0 : smoothstep(0.0, 0.30, facing));
    }
    c = pow(1.0 - exp(-c * 2.3), vec3(1.0 / 2.2));
    fragColor = vec4(c * a, a) * qt_Opacity;
}
