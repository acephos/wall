#version 300 es
// The light around the cover: a wide blur of the cover's edge, from smaller ones of it, wider the farther out.
// It is worked out once for each cover, small.
precision highp float;
uniform sampler2D src;
uniform vec4 how, fit; // as in art.frag
in vec2 from;
out vec4 color;
void main() {
    vec2 q = abs(from) - fit.x * 0.5 + how.y;
    float far = (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - how.y) / how.x, wide = 0.07 + 0.0012 * max(far, 0.0);
    vec2 e = clamp(from / fit.x * fit.yz + 0.5, 0.08, 0.92);
    vec3 light = textureLod(src, e, 4.6).rgb;
    for (int i = 0; i < 8; i++) { float an = float(i) * 0.785398; light += textureLod(src, clamp(e + vec2(cos(an), sin(an)) * wide, 0.03, 0.97), 4.6).rgb; }
    color = vec4(light / 9.0, 1.0);
}
