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
    } else if (kind.x < 2.5) { // a light that runs to the right
        float x = here.x / size.x;
        a *= x < 0.92 ? x / 0.92 : (1.0 - x) / 0.08;
    } else { // deeper toward its foot: at kind.y it has kind.z of it, at the end kind.w
        float y = here.y / size.y;
        a *= y < kind.y ? kind.z * y / kind.y : mix(kind.z, kind.w, (y - kind.y) / (1.0 - kind.y));
    }
    seen = vec4(color.rgb * a, a);
}
