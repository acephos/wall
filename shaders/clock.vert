#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(location = 1) flat out vec4 bugsA;
layout(location = 2) flat out vec4 bugsB;
layout(location = 3) flat out vec4 there;

void main() {
    uv = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
    bugsA = vec4(bug(t, 0), bug(t, 1));
    bugsB = vec4(bug(t, 2), bug(t, 3));
    there = vec4(here(0), here(1), here(2), here(3));
}
