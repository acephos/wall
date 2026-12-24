#version 300 es
precision highp float;
uniform sampler2D sheet;
in vec2 at, here;
flat in vec4 color, kind;
flat in vec2 size;
out vec4 seen;
void main() {
    float a = color.a;
    if (kind.x < 0.5) a *= texture(sheet, at).r; // words
    else if (kind.x < 1.5) { // a box, round at its corners
        if (kind.y > 0.0) {
            vec2 q = abs(here - size * 0.5) - size * 0.5 + kind.y;
            a *= clamp(0.5 - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0) + kind.y, 0.0, 1.0);
        }
    } else { // a light that runs to the right
        float x = here.x / size.x;
        a *= x < 0.92 ? x / 0.92 : (1.0 - x) / 0.08;
    }
    seen = vec4(color.rgb * a, a);
}
