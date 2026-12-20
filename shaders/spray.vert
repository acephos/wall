#version 440
#extension GL_GOOGLE_include_directive : enable
#include "scene.glsl"
#include "splash.glsl"
// Drops thrown up where the fall strikes: each flies as a stone would, over and
// over, and every drum throws a handful more.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 across;
layout(location = 1) flat out vec4 ink;

float h(float n) { return fract(sin(mod(n, 613.0) * 12.9898 + 4.1) * 43758.5453); }
void main() {
    int v = gl_VertexIndex, id = v / 8, row = (v / 2) % 4; // four rows of two to a drop, the first and last closed
    vec2 side = vec2(v % 2, row / 2) * 2.0 - 1.0;
    float open = row == 0 || row == 3 ? 0.0 : 1.0;
    float k = float(id), life = 0.75 + 0.75 * h(k), age, show, turn;
    bool thrown = id >= 420;
    if (!thrown) {
        float run = t / life + h(k + 7.0); turn = floor(run); age = fract(run) * life;
        show = 0.55 + song * 0.5 * low.x;
    } else {
        int b = (id - 420) / 90; age = b < 4 ? rings0[b] : -1.0; life = 1.15; turn = 3.0;
        show = song * 1.1;
    }
    float s = k * 3.7 + mod(turn, 97.0) * 11.3;
    vec4 from = SPLASH[int(h(s) * float(SPLASHES - 1) + 0.5)]; // where, how far off, how hard
    float unit = F / from.z, push = (2.0 + 4.2 * h(s + 1.0)) * (0.55 + 0.45 * from.w) * (thrown ? 1.25 : 1.0);
    float a = (h(s + 2.0) - 0.5) * 2.3;
    vec2 u = vec2(sin(a) * push * 0.75, -cos(a) * push);
    vec2 p = from.xy + unit * (u * age + vec2(-0.10, 4.9) * age * age);
    vec2 go = u + vec2(-0.2, 9.8) * age; float fast = length(go); go /= max(fast, 0.01);
    float w = 0.75 + 0.75 * h(s + 3.0), len = w + unit * fast * 0.011;
    bool off_ = age < 0.0 || age > life || level > 0.5;
    show *= smoothstep(0.0, 0.06, age) * smoothstep(life, life * 0.45, age) * (0.35 + 0.65 * h(s + 4.0));
    vec2 at = p + (go * side.y * len + vec2(-go.y, go.x) * side.x * w) * open;
    if (off_) at = from.xy;
    across = side;
    vec3 c = vec3(0.52, 0.62, 0.78) * 0.75;
    ink = vec4(c, show);
    gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
