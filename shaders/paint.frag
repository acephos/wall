#version 440
#extension GL_GOOGLE_include_directive : enable
#include "world.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 1) flat in vec4 v_minRing;
layout(location = 2) flat in vec4 v_newsRing;
layout(location = 3) flat in float v_glowScale;
layout(location = 0) out vec4 fragColor;

layout(binding = 1) uniform sampler2D picture;
layout(binding = 2) uniform sampler2D together;

vec2 bendFast(vec2 p, vec4 rp) {
    if (rp.y <= 0.0) return vec2(0.0);
    vec2 diff = p - rp.zw;
    float d2 = dot(diff, diff);
    float hi = rp.x + 360.0;
    float lo = max(0.0, rp.x - 360.0);
    if (d2 > hi * hi || d2 < lo * lo) return vec2(0.0);
    float dist = sqrt(d2);
    float d = dist - rp.x;
    float u = d * (1.0 / 90.0);
    float str = exp(-u * u) * rp.y;
    return normalize(diff + 0.001) * (str * u * -46.0);
}

// Alone: the crowned figure, its wet paint running. Each streak has its own
// pace, and two copies half a cycle apart hide the moment one starts over.
vec3 alone(vec2 q, vec2 uv) {
    vec2 local = q - off;
    float across = (local.x - drips.x) / drips.y;
    float down = (local.y - drips.z) / drips.w;
    if (abs(across) >= 1.15 || down <= 0.0 || down >= 1.0) return texture(picture, uv).rgb;
    float wet = smoothstep(1.15, 0.7, abs(across)) * smoothstep(0.0, 0.10, down) * smoothstep(1.0, 0.75, down);
    if (wet < 0.001) return texture(picture, uv).rgb;
    float streak = noise(vec2(local.x / drips.y * 16.0, 0.0));
    float run = (0.35 + 1.1 * streak) * 0.075 * drips.w / size.y * wet;
    float sway = (noise(vec2(local.y / drips.w * 7.0 - t * 0.5, across * 3.0)) - 0.5) * 0.10 * drips.y / size.x * wet;
    float one = fract(t / 6.0 + streak * 0.37), two = fract(one + 0.5);
    vec3 a = texture(picture, uv + vec2(sway, -run * (one - 0.5))).rgb;
    vec3 b = texture(picture, uv + vec2(sway, -run * (two - 0.5))).rgb;
    vec3 color = mix(a, b, abs(one * 2.0 - 1.0));
    float g = 0.5 + 0.5 * sin(down * 16.0 - t * 1.5 + streak * 40.0);
    float g2 = g * g;
    float g4 = g2 * g2;
    float glint = g4 * g4 * g4 * g2;
    return color * (1.0 + glint * wet * 0.9);
}

// Together: the two hands, lit by what passes between them. The cloak moves in
// a wind that leaves the hands still.
vec3 joined(vec2 q, vec2 uv) {
    float wind = smoothstep(620.0, 1300.0, q.x - touch.x);
    vec2 suv = uv;
    if (wind > 0.0) {
        vec2 sway = vec2(noise(q / 210.0 + vec2(-t * 0.55, t * 0.13)), noise(q / 180.0 + vec2(-t * 0.6, 7.0))) - 0.5;
        suv = (q + sway * 26.0 * wind - off) / size;
    }
    vec3 color = texture(together, suv).rgb;
    if (v_glowScale > 0.0) {
        float far = length(q - touch);
        color *= 1.0 + vec3(1.25, 0.85, 0.45) * exp(-far * (1.0 / 260.0)) * v_glowScale;
    }
    return color;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec2 q = p;
    vec2 uv = qt_TexCoord0;
    if (v_minRing.y > 0.0 || v_newsRing.y > 0.0) {
        q = p + bendFast(p, v_minRing) + bendFast(p, v_newsRing);
        uv = (q - off) / size;
    }

    vec3 color;
    if (bond <= 0.0) color = alone(q, uv);
    else if (bond >= 1.0) color = joined(q, uv);
    else {
        // One picture burns into the other, from the gap outwards.
        float grain = noise(p / 130.0) * 0.6 + noise(p / 34.0) * 0.28 + noise(p / 9.0) * 0.12;
        float front = bond * 1.5 - length(p - touch) / 2300.0 - grain * 0.42;
        color = front > 0.0 ? joined(q, uv) : alone(q, uv);
        color *= smoothstep(0.0, 0.035, abs(front));
        color += vec3(1.0, 0.55, 0.16) * exp(-abs(front) * 75.0) * 1.5 + vec3(1.0, 0.85, 0.6) * exp(-abs(front) * 260.0);
    }
    fragColor = vec4(color, 1.0) * qt_Opacity;
}
