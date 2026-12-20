#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
layout(location = 0) in vec2 at;
layout(location = 1) in vec4 tone;
layout(location = 0) out vec4 fragColor;

void main() {
    float a;
    if (tone.a > 0.5) {
        float beat = 0.35 + 0.65 * abs(wsin(t * 41.0)); // wings
        float d = length(at);
        float halo = exp(-d * 0.085) * smoothstep(64.0, 40.0, d) * 0.75;
        vec2 wing = vec2(abs(at.x) - 11.0 * beat, at.y + 7.0) / vec2(11.0 * beat + 1.0, 9.0);
        float body = length(at * vec2(1.5, 1.0)) - 6.0;
        a = halo + smoothstep(1.0, 0.7, length(wing)) * 0.5 + smoothstep(1.0, -1.0, body) * 1.2;
    } else {
        a = 1.0 - at.x * at.x;
    }
    fragColor = vec4(tone.rgb * a, 0.0) * qt_Opacity;
}
