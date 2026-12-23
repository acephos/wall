// What arcade.frag drew, on the screen. With TURN also the way there and back: pixels spread over the old wall from the portal.
#include "arcade.glsl"
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
#ifdef TURN
    float t;
    float open;
    float k;        // how far the pixels have spread
#endif
};
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D scene; // the 180 x 320 points
#ifdef TURN
layout(binding = 2) uniform sampler2D plain; // the wall as it was
#endif

vec3 point(vec2 p) { return textureLod(scene, (floor(p) + 0.5) / GRID, 0.0).rgb; }

void main() {
    vec2 p = qt_TexCoord0 * GRID, local = fract(p);
    vec3 col = point(p);
    // Each point is a little tile of glass, and what shines spills over its neighbours
    float seam = max(step(local.x, 0.17), step(local.y, 0.17));
    vec3 near = textureLod(scene, qt_TexCoord0, 1.6).rgb, wide = textureLod(scene, qt_TexCoord0, 3.4).rgb;
    vec3 spill = max(near - 0.42, 0.0) * 0.34 + max(wide - 0.18, 0.0) * 0.46;
    float upper = 1.0 - 0.75 * smoothstep(GROUND + 2.0, GROUND + 14.0, p.y);
    col = col * (1.0 - 0.13 * seam * upper) + spill * upper;
#ifdef TURN
    vec2 r = floor(p / 3.0) * 3.0 + 1.5 - GATE;
    float d = length(r * vec2(1.0, 0.86)) / 240.0;
    float e = k * 1.35 - d - 0.05 * noise1(atan(r.y, r.x) * 6.0 + t);
    if (e < 0.0) {
        // Not there yet: the old wall, coming apart towards the tear
        float level = max(open * smoothstep(0.42, 0.05, d) * 0.8, k > 0.0 ? smoothstep(-0.42, 0.0, e) : 0.0);
        float many = level < 0.06 ? 0.0 : level < 0.34 ? 1.0 : level < 0.68 ? 2.0 : 4.0;
        vec2 q = p;
        if (many > 0.0) {
            float slip = step(0.80, hash2(vec2(floor(p.y / (2.0 * many)), floor(t * 9.0)))) * level;
            q = (floor(p / many) + 0.5) * many + vec2(floor(slip * (hash1(floor(p.y / (2.0 * many)) + floor(t * 9.0)) - 0.5) * 26.0), 0.0);
            q += normalize(q - GATE) * floor(level * level * 16.0 * hash2(floor(p / many) + floor(t * 12.0)));
        }
        vec3 old = textureLod(plain, clamp(q / GRID, 0.0, 1.0), 0.0).rgb;
        if (many > 0.0) {
            float n = 6.0;
            old = mix(old, floor(old * n + bayer(floor(p))) / n, min(1.0, level * 2.0)) * (1.0 + 0.5 * level);
            old += vec3(.30, .16, .55) * level * level * 0.6;
        }
        vec4 light = textureLod(scene, (floor(p) + 0.5) / GRID, 0.0);
        col = mix(old, light.rgb, clamp(light.a, 0.0, 1.0)) + spill * smoothstep(0.42, 0.1, d) * min(open, 1.0) * 0.8;
        if (k > 0.0 && e > -0.035) col = mix(col, vec3(.35, .92, 1.0), step(bayer(floor(p)), 1.0 + e / 0.035));
    } else {
        float many = e < 0.07 ? 5.0 : e < 0.16 ? 3.0 : e < 0.26 ? 2.0 : 1.0;
        if (many > 1.0) col = point((floor(p / many) + 0.5) * many) * 1.25 + 0.05;
        if (e < 0.05) col = mix(col, e < 0.018 ? vec3(1.0) : vec3(1.0, .42, .90), step(bayer(floor(p)), 1.0 - e / 0.05));
    }
#endif
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
