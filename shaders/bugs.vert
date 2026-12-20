#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
// Four bugs, each a scribble of where it has just been with a glow at its head,
// on one mesh of 1 by 4 * 52 strips.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 at;
layout(location = 1) out vec4 tone; // color, and 1 for the body or 0 for the trail

const int ROWS = 52;

void main() {
    int row = int(qt_MultiTexCoord0.y * float(4 * ROWS - 1) + 0.5);
    int k = row / ROWS, i = row - k * ROWS;
    float side = qt_MultiTexCoord0.x > 0.5 ? 1.0 : -1.0;
    float on = here(k);
    vec2 head = bug(t, k), p = head;
    at = vec2(0.0);
    tone = vec4(0.0);
    if (i == 0) p = bug(t - 1.15, k); // points between the parts, so nothing shows there
    else if (i <= ROWS - 7) { // the trail, oldest first
        float back = 1.0 - float(i - 1) / float(ROWS - 8), young = 1.0 - back;
        float s = t - back * 1.15;
        vec2 a = bug(s, k), d = bug(s + 0.012, k) - a;
        d = dot(d, d) > 1e-6 ? normalize(d) : vec2(1.0, 0.0);
        p = a + vec2(-d.y, d.x) * side * (1.5 + 5.0 * young);
        at.x = side;
        tone = vec4(bugColor(k) * young * young * 0.8, 0.0);
    } else if (i > ROWS - 6) { // the body: a square, with a corner before and after
        at = 64.0 * (i == ROWS - 5 ? vec2(-1.0) : i == ROWS - 4 ? vec2(side, -1.0) : i == ROWS - 3 ? vec2(side, 1.0) : vec2(1.0));
        p += at;
        tone = vec4(bugColor(k), 1.0);
    }
    if (on <= 0.0) p = vec2(-9000.0);
    tone.rgb *= on * (1.0 - stops.z * 0.6);
    gl_Position = qt_Matrix * vec4(p - off, 0.0, 1.0);
}
