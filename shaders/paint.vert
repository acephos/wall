#version 440
#extension GL_GOOGLE_include_directive : enable
#include "world.glsl"

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;

layout(location = 0) out vec2 qt_TexCoord0;
// Per-frame wave rings: (radius, fade * power, origin.x, origin.y)
layout(location = 1) flat out vec4 v_minRing;
layout(location = 2) flat out vec4 v_newsRing;
layout(location = 3) flat out float v_glowScale;

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;

    vec2 mr = ringParams(minuteAge());
    v_minRing = vec4(mr.x, mr.y * minutePower(), CLOCK);
    vec2 nr = ringParams(news.z);
    v_newsRing = vec4(nr.x, nr.y * 1.2, news.xy);
    float flicker = 0.86 + 0.28 * noise(vec2(t * 3.1, 2.0));
    v_glowScale = flicker * smoothstep(0.75, 1.0, bond);
}
