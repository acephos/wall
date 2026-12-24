#version 300 es
// One strip for each ribbon, bent the way the cloth lies now (silk.blood):
// down the portrait wall, a quarter circle around the gap, out over the other.
precision highp float;
precision highp int;
uniform highp sampler2D cloth;  // for each node: aside, toward us, turned, and the light it carries
uniform sampler2D cover;
uniform vec2 off, size, span;   // this screen's place in the world and its size, and the part of the ribbons it shows
uniform float t, open, song, head, tint, alarm;
uniform float loud[8];
uniform int rows;
out vec3 place;                 // units across from its middle, along it, and how much longer than usual it is there
flat out int lane;
out vec4 shape;                 // half its width, the cosine and sine of its turn, how hollow it is
out vec4 slope;                 // along it: the turn, the lift, aside; and how near
out vec4 way;                   // the way it runs, and the way out from the corner
out vec3 fall;                  // where its shadow falls across, how soft; the light it carries
flat out vec3 front, back;

const float PI = 3.14159265, NEAR = 40.0, PITCH = 70.0, ARM = 320.0;
const vec2 HUB = vec2(1107.0, 310.0);

vec3 light(vec3 c) { return c * c; } // from what a screen is told to what it gives off, about
vec3 silk(int i) {
    vec3 c = i < 4 ? (i < 2 ? (i == 0 ? vec3(0.95, 0.90, 0.80) : vec3(0.97, 0.73, 0.27)) : (i == 2 ? vec3(0.95, 0.47, 0.17) : vec3(0.88, 0.23, 0.15)))
                   : (i < 6 ? (i == 4 ? vec3(0.70, 0.11, 0.29) : vec3(0.43, 0.14, 0.47)) : (i == 6 ? vec3(0.16, 0.24, 0.63) : vec3(0.05, 0.52, 0.57)));
    if (tint > 0.0) { // the cover's own colors, as bright as ours
        const vec3 EYE = vec3(0.3, 0.59, 0.11);
        vec3 a = textureLod(cover, vec2(0.08 + 0.12 * float(i), i % 2 == 0 ? 0.3 : 0.68), 0.0).rgb;
        float l = dot(a, EYE), rich = max(a.r, max(a.g, a.b)) - min(a.r, min(a.g, a.b));
        a = max(vec3(0.0), l + (a - l) * 1.9);
        a *= (0.06 + dot(c, EYE)) / max(0.05, dot(a, EYE));
        a = mix(a, vec3(1.0, 0.95, 0.86) * dot(a, EYE), 0.45 * smoothstep(0.45, 0.85, dot(a, EYE)));
        c = mix(c, min(a, vec3(1.0)), tint * 0.68 * smoothstep(0.03, 0.14, rich));
        float top = max(c.r, max(c.g, c.b)), pale = min(c.r, min(c.g, c.b)), want = (i == 0 ? 0.25 : 0.62) * top;
        c = mix(c, top - (top - c) * want / max(0.02, top - pale), tint * step(top - pale, want));
    }
    return light(mix(c, i % 2 == 0 ? vec3(1.0, 0.36, 0.22) : vec3(0.62, 0.07, 0.09), alarm * 0.85));
}
float ease(float f) { return f * f * f * (f * (f * 6.0 - 15.0) + 10.0); }

void main() {
    lane = gl_InstanceID;
    int i = gl_VertexID / 2;
    float l = float(lane), hand = gl_VertexID % 2 == 0 ? -1.0 : 1.0;
    // Few rows are enough, if one is exactly where the corner begins and one where it ends
    float gap = (span.y - span.x) / float(rows - 1), u = span.x + gap * float(i), end = HUB.y + ARM * PI * 0.5;
    if (abs(u - HUB.y) <= 0.5 * gap) u = HUB.y;
    if (abs(u - end) <= 0.5 * gap) u = end;

    // The cloth between its nodes, and how it leans there: smooth to the second degree, so light glides over it
    float x = clamp((u + 60.0) / 20.0, 1.0, 157.0), f = fract(x);
    int n = int(x);
    float g = 1.0 - f, f2 = f * f, g2 = g * g;
    vec4 w = vec4(g2 * g, 4.0 - 3.0 * f2 * (1.0 + g), 4.0 - 3.0 * g2 * (1.0 + f), f2 * f) / 6.0;
    vec4 d = vec4(-g2, f * (3.0 * f - 4.0), g * (4.0 - 3.0 * g), f2) / 40.0;
    vec4 a = texelFetch(cloth, ivec2(lane, n - 1), 0), b = texelFetch(cloth, ivec2(lane, n), 0);
    vec4 c = texelFetch(cloth, ivec2(lane, n + 1), 0), e = texelFetch(cloth, ivec2(lane, n + 2), 0);
    vec4 now = a * w.x + b * w.y + c * w.z + e * w.w, lean = a * d.x + b * d.y + c * d.z + e * d.w;

    // Where it belongs: side by side, or drawn apart for the words
    float apart = smoothstep(0.0, 1.0, (u - 815.0) / 430.0), wide = open * apart, pitch = mix(PITCH, 42.0, wide);
    float r = mix(NEAR + PITCH * (l + 0.5), lane < 4 ? 30.0 + 42.0 * l : 590.0 + 42.0 * (l - 4.0), wide) + now.x;

    // A turn that wanders down it, the next one after the last: whole turns to the hour
    float q = t * 240.0 / 3600.0 - u / 3400.0 - l * 0.052 - 0.03 * sin(l * 2.4 + 1.0), part = min(1.0, fract(q) * 3.4);
    float turned = PI * (floor(q) + ease(part)) + now.z;
    float turning = (part < 1.0 ? -PI * 30.0 * part * part * (1.0 - part) * (1.0 - part) * 3.4 / 3400.0 : 0.0) + lean.z;

    float nearer = 1.0 + 0.62 * now.y / (260.0 + abs(now.y)); // as a lens shows it: never past one and a half times
    float thick = pitch * mix(0.435, lane > 4 ? 0.41 : lane < 2 ? 0.34 : 0.385, song) * nearer * (1.0 + 0.05 * loud[lane] * song);
    thick = min(thick, r * 0.72);
    if (lane == 7) thick = min(thick, mix(54.0, 30.0, wide)); // the cover, or the time, is beside it

    float angle = clamp((u - HUB.y) / ARM, 0.0, PI * 0.5);
    vec2 along = vec2(sin(angle), cos(angle)), out_ = vec2(-along.y, along.x);
    vec2 p = HUB + out_ * r + along * (u < HUB.y ? u - HUB.y : u - HUB.y - angle * ARM);

    // The light is up and to the left, so the shadow falls down and to the right, further from what is lifted
    float height = 11.0 + max(0.0, now.y + 26.0) * 0.20;
    float sideways = dot(vec2(0.52, 0.85), out_) * height, soft = 5.0 + height * 0.70;
    float hollow = 0.23 + 0.07 * sin(l * 1.7 + u * 0.0021);
    // No wider than the cloth and, on the side it falls to, its shadow
    float reach = thick * (abs(cos(turned)) + hollow * abs(sin(turned))) + max(9.0, hand * sideways + soft * 1.8);
    p += out_ * hand * reach;

    lane = gl_InstanceID;
    place = vec3(hand * reach, u, angle > 0.0 && angle < PI * 0.5 ? r / ARM : 1.0);
    shape = vec4(thick, cos(turned), sin(turned), hollow);
    slope = vec4(turning, lean.y, lean.x, nearer);
    way = vec4(along, out_);
    fall = vec3(sideways, soft, now.w);
    front = silk(lane);
    back = silk(7 - lane);
    vec2 at = (p - off) / size * 2.0 - 1.0;
    gl_Position = vec4(at.x, -at.y, 0.0, 1.0);
}
