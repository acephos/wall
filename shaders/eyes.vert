#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(location = 1) flat out vec4 bugsA;
layout(location = 2) flat out vec4 bugsB;
layout(location = 3) flat out vec4 there;
layout(location = 4) flat out vec4 mood;  // rolling, staring, scattered, twisted
layout(location = 5) flat out vec4 great; // open, how far it has shut the others, its blink, wobble

void main() {
    uv = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
    bugsA = vec4(bug(t, 0), bug(t, 1));
    bugsB = vec4(bug(t, 2), bug(t, 3));
    there = vec4(here(0), here(1), here(2), here(3));

    // Every quarter minute they all have the same fit.
    float slot = floor(t / 15.0), in_ = t - slot * 15.0;
    float fit = smoothstep(8.2, 9.0, in_) * smoothstep(13.6, 12.8, in_);
    int kind = int(dice(ivec2(int(slot), 3), 77) % 4u);
    mood = vec4(kind == 0 ? fit : 0.0, kind == 1 ? fit : 0.0, kind == 2 ? fit : 0.0, kind == 3 ? fit : 0.0);

    // With every minute the small ones shut and the great one opens.
    float m = mod(t, 60.0);
    float open = smoothstep(0.9, 1.7, m) * smoothstep(7.4, 6.8, m);
    float blink = 1.0 - smoothstep(0.16, 0.0, abs(m - 4.1)) - smoothstep(0.12, 0.0, abs(m - 4.5));
    great = vec4(open * blink, m, smoothstep(2.6, 2.9, m) * smoothstep(5.9, 5.6, m), smoothstep(0.75, 0.95, m) * smoothstep(7.7, 7.4, m));
    if (t > 3599.4) great.y = 0.9; // the hour begins anew behind shut lids
}
