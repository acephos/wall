#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
// The time, pale as bone. It breathes with the skin it lies on, and the bugs
// light it as they pass.
layout(location = 0) in vec2 uv;
layout(location = 1) flat in vec4 bugsA;
layout(location = 2) flat in vec4 bugsB;
layout(location = 3) flat in vec4 there;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D digits;

void main() {
    vec2 p = off + uv * size;
    vec2 sway = vec2(wsin(p.y * 0.013 + t * 0.7) + 0.5 * wsin(p.y * 0.041 - t * 1.1), 0.6 * wsin(p.x * 0.011 - t * 0.6)) * (2.6 + song * (6.0 * loud + 16.0 * kick));
    float ink = texture(digits, uv + sway / size).a;
    // its shadow on the skin, so it stands clear of the eyes behind it
    float under = texture(digits, uv + (sway - vec2(5.0, 9.0)) / size).a;
    vec2 spots[4] = vec2[4](bugsA.xy, bugsA.zw, bugsB.xy, bugsB.zw);
    vec3 lamp = vec3(0.0);
    for (int k = 0; k < 4; k++) {
        vec2 a = spots[k] - p;
        lamp += mix(vec3(1.0), bugColor(k), 0.45) * there[k] / (1.0 + dot(a, a) / 42000.0);
    }
    vec3 bone = vec3(0.93, 0.89, 0.80) * min(vec3(0.74 + 0.3 * song * kick) + lamp * 0.55, vec3(1.12));
    bone *= 1.0 - 0.22 * uv.y; // darker towards the floor
    float a = ink + (1.0 - ink) * under * 0.6;
    fragColor = vec4(min(bone, vec3(1.0)) * ink, a) * qt_Opacity;
}
