// Shared uniform block and helpers for the 5 dual-monitor stage shaders.
// World units: 3.6 units/mm.
//   omace (tall):  x in [0, 1080],    y in [0, 1920]
//   bezel gap:     x in [1080, 1134]  (54 units)
//   acephos (wide): x in [1134, 3294], y in [299, 1739]
//   divider line:  y = lineY (1176)

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 off;
    vec2 size;
    float t;
    float bond;
    float energy;
    float alarm;
    float song;
    float sung;
    float tint;
    float pos;
    float kick;
    float snap;
    float voice;
    float loud;
    float lineY;
    float side;
    vec4 low;
    vec4 high;
    vec4 waves;
    vec4 strikes;
    vec4 drum;
    vec4 claps;
    vec4 news;
};

layout(binding = 1) uniform sampler2D cover;

const float PI = 3.14159265;
const float TAU = 6.28318531;

float band(int i) {
    i = clamp(i, 0, 7);
    return i < 4 ? low[i] : high[i - 4];
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm3(vec2 p) {
    float v = 0.0, a = 0.5;
    mat2 m = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = m * p * 2.03 + 17.1;
        a *= 0.5;
    }
    return v;
}

mat2 rot2(float a) {
    float c = cos(a), s = sin(a);
    return mat2(c, -s, s, c);
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return length(pa - ba * h);
}

vec3 sampleCoverTint(vec2 p) {
    if (tint <= 0.001) return vec3(1.0);
    vec2 uv = clamp(p / vec2(3294.0, 1920.0), 0.02, 0.98);
    vec3 c = texture(cover, uv).rgb;
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    c = max(vec3(0.05), l + (c - l) * 1.45);
    c /= max(max(c.r, max(c.g, c.b)), 0.35);
    return mix(vec3(1.0), c, tint * 0.68);
}

// Extracts the most saturated dominant color from the blurred album cover texture.
vec3 sampleCoverAccent(vec3 fallback) {
    if (tint <= 0.001) return fallback;
    vec2 pts[5] = vec2[5](vec2(0.5, 0.5), vec2(0.25, 0.30), vec2(0.75, 0.30), vec2(0.28, 0.72), vec2(0.72, 0.72));
    vec3 best = fallback;
    float bestScore = -1.0;
    for (int i = 0; i < 5; i++) {
        vec3 s = texture(cover, pts[i]).rgb;
        float hi = max(s.r, max(s.g, s.b));
        float lo = min(s.r, min(s.g, s.b));
        float sat = (hi - lo) / max(hi, 0.001);
        float score = sat * (0.35 + 0.65 * hi);
        if (score > bestScore) {
            bestScore = score;
            best = s;
        }
    }
    float l = dot(best, vec3(0.299, 0.587, 0.114));
    vec3 vivid = max(vec3(0.04), l + (best - l) * 1.65);
    float peak = max(vivid.r, max(vivid.g, vivid.b));
    vivid = peak > 0.08 ? vivid * (0.94 / peak) : fallback;
    return mix(fallback, vivid, tint * 0.92);
}

vec3 sampleCoverGlow(vec2 p) {
    if (tint <= 0.001) return vec3(0.0);
    vec2 uv = clamp(p / vec2(3294.0, 1920.0), 0.02, 0.98);
    vec3 c = texture(cover, uv).rgb;
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    c = max(vec3(0.0), l + (c - l) * 1.35);
    return c * (0.14 * tint) / (0.28 + l);
}

// Keep chats & metrics below lineY crisp, and keep synced lyrics readable on acephos.
float textVeil(vec2 p) {
    float lower = smoothstep(lineY - 60.0, lineY + 120.0, p.y);
    float veil = 1.0 - 0.68 * lower;
    if (side > 0.5 && sung > 0.01) {
        float lx = smoothstep(1180.0, 1340.0, p.x) * smoothstep(3240.0, 3060.0, p.x);
        float ly = smoothstep(430.0, 560.0, p.y) * smoothstep(1060.0, 920.0, p.y);
        veil *= 1.0 - 0.56 * sung * lx * ly;
    }
    if (side < 0.5 && song < 0.5) {
        // Gentle readability cushion behind the top-left clock column
        float cx = smoothstep(610.0, 460.0, p.x);
        float cy = smoothstep(820.0, 620.0, p.y);
        veil *= 1.0 - 0.22 * cx * cy;
    }
    return veil;
}

float dither(vec2 frag) {
    return (fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
}
