#version 440
#extension GL_GOOGLE_include_directive : enable
#include "world.glsl"

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;

layout(location = 0) out vec2 qt_TexCoord0;
// Per-frame burst rings: (radA, fadeA*power, radB, fadeB*power)
layout(location = 1) flat out vec4 v_minBurst;
layout(location = 2) flat out vec4 v_newsBurst;
layout(location = 3) flat out vec2 v_clock;
// x: beat*smoothstep(0,0.3,bond), y: smoothstep(0.5,1,bond), z: dustMult, w: crownFade
layout(location = 4) flat out vec4 v_scales;

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;

    float mAge = minuteAge();
    float mPow = minutePower() * 0.8;
    vec2 ma = ringParams(mAge);
    vec2 mb = ringParams(mAge - 0.13);
    v_minBurst = vec4(ma.x, ma.y * mPow, mb.x, mb.y * mPow);
    v_clock = CLOCK;

    vec2 na = ringParams(news.z);
    vec2 nb = ringParams(news.z - 0.13);
    v_newsBurst = vec4(na.x, na.y * 1.1, nb.x, nb.y * 1.1);

    float s = 0.5 + 0.5 * sin(t * 6.28318 - 1.6);
    float s2 = s * s;
    float s4 = s2 * s2;
    float beat = 0.75 + 0.5 * noise(vec2(t * 5.0, 1.0)) + 0.5 * (s4 * s4 * s4);
    v_scales = vec4(
        beat * smoothstep(0.0, 0.3, bond),
        smoothstep(0.5, 1.0, bond),
        0.55 + 0.5 * energy + song * low.x,
        smoothstep(0.6, 0.0, bond)
    );
}
