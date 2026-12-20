#version 440
#extension GL_GOOGLE_include_directive : enable
#include "scene.glsl"
// The water a leaping fish throws up where it leaves the lake and where it falls back.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 across;
layout(location = 1) flat out vec4 ink;
float h(float n) { return fract(sin(mod(n, 613.0) * 12.9898 + 4.1) * 43758.5453); }
void main() {
    int v = gl_VertexIndex, id = v / 8, row = (v / 2) % 4, set = id / 70; // out and in, for each of the two
    vec2 side = vec2(v % 2, row / 2) * 2.0 - 1.0; float open = row == 0 || row == 3 ? 0.0 : 1.0;
    float age = set < 2 ? leaps.x : leaps.z, where = set < 2 ? leaps.y : leaps.w; bool in_ = set % 2 == 1;
    float u = fract(where * 0.01731), y = 44.0 + 16.0 * u, way = where > 1107.0 && where < 1400.0 ? 1.0 : fract(sin(floor(where) * 12.9898 + 4.1) * 43758.5453) > 0.5 ? 1.0 : -1.0;
    if (where > 800.0 && where < 1107.0) way = -1.0;
    float when = in_ ? 1.80 : 0.16, a = age < 0.0 ? -1.0 : age - when, s = float(id) * 3.7 + floor(where);
    vec2 from = vec2((where - CX) / F * y + way * 3.0 * (when - 0.12), y); float unit = F / y;
    float push = (in_ ? 4.6 : 3.2) * (0.35 + 0.75 * h(s)), lean = (h(s + 2.0) - 0.5) * 2.0;
    vec2 go = vec2(lean * 1.5 + way * 0.7, -push), at = vec2(CX + F * from.x / y, HY + F * EYE / y) + unit * (go * a + vec2(0.0, 4.9) * a * a) + vec2(0.0, (h(s + 5.0) - 0.5) * 7.0) + vec2((h(s + 6.0) - 0.5) * 34.0, 0.0);
    vec2 d = go + vec2(0.0, 9.8) * a; float fast = length(d); d /= max(fast, 0.01);
    float w = 1.0 + 1.2 * h(s + 3.0), len = w + unit * fast * 0.013, life = 2.0 * push / 9.8 + 0.06;
    float show = a < 0.0 || a > life ? 0.0 : smoothstep(0.0, 0.04, a) * smoothstep(life, life * 0.7, a) * (0.4 + 0.6 * h(s + 4.0));
    at += (d * side.y * len + vec2(-d.y, d.x) * side.x * w) * (show > 0.0 ? open : 0.0);
    across = side; ink = vec4(vec3(0.60, 0.72, 0.88), show); gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
