// Shared fragment shader for the merged single-pass opaque wall shader.
// Combines paint, cover atmosphere, light, text shading, and night dimming in
// one pass so there is no full-screen alpha blend.
#include "world.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 1) flat in vec4 v_minBurst;
layout(location = 2) flat in vec4 v_newsBurst;
layout(location = 3) flat in vec2 v_clock;
layout(location = 4) flat in vec4 v_scales;

#if defined(MODE_JOINED)
layout(location = 5) flat in vec2 v_rotB;
layout(location = 6) flat in vec4 v_pEven;
layout(location = 7) flat in vec4 v_pOdd;
#elif defined(MODE_SONG)
layout(location = 5) flat in vec4 v_strConst;
#elif defined(MODE_FULL)
layout(location = 5) flat in float v_glowScale;
#endif
layout(location = 0) out vec4 fragColor;

#if defined(MODE_ALONE) || defined(MODE_FULL)
layout(binding = 1) uniform sampler2D picture;
#endif
#if defined(MODE_JOINED) || defined(MODE_FULL)
layout(binding = 2) uniform sampler2D together;
#endif
#if defined(MODE_SONG) || defined(MODE_FULL)
layout(binding = 3) uniform sampler2D cover;
#endif

const vec3 GOLD = vec3(1.0, 0.76, 0.38);
const vec3 PALE = vec3(1.0, 0.93, 0.78);
const vec3 ROSE = vec3(1.0, 0.36, 0.46);
const vec3 PAPER = vec3(0.071, 0.063, 0.055);

vec2 cmul(vec2 a, vec2 b) { return vec2(a.x * b.x - a.y * b.y, a.y * b.x + a.x * b.y); }

#if !defined(MODE_SONG)
vec2 bendFast(vec2 p, vec2 o, float rad, float fadePow) {
    if (fadePow <= 0.0) return vec2(0.0);
    vec2 diff = p - o;
    float d2 = dot(diff, diff);
    float hi = rad + 360.0;
    float lo = max(0.0, rad - 360.0);
    if (d2 > hi * hi || d2 < lo * lo) return vec2(0.0);
    float dist = sqrt(d2);
    float u = (dist - rad) * (1.0 / 90.0);
    float str = exp(-u * u) * fadePow;
    return normalize(diff + 0.001) * (str * u * -46.0);
}
#endif

#if defined(MODE_ALONE) || defined(MODE_FULL)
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
#endif

#if defined(MODE_JOINED) || defined(MODE_FULL)
vec3 joined(vec2 q, vec2 uv) {
    float wind = smoothstep(620.0, 1300.0, q.x - touch.x);
    vec2 suv = uv;
    if (wind > 0.0) {
        vec2 sway = vec2(noise(q / 210.0 + vec2(-t * 0.55, t * 0.13)), noise(q / 180.0 + vec2(-t * 0.6, 7.0))) - 0.5;
        suv = (q + sway * 26.0 * wind - off) / size;
    }
    vec3 color = texture(together, suv).rgb;
#if defined(MODE_JOINED)
    float gs = v_scales.w;
#else
    float gs = v_glowScale;
#endif
    if (gs > 0.0) {
        float far = length(q - touch);
        color *= 1.0 + vec3(1.25, 0.85, 0.45) * exp(-far * (1.0 / 260.0)) * gs;
    }
    return color;
}

float pow18(float x) {
    float x2 = x * x;
    float x4 = x2 * x2;
    float x8 = x4 * x4;
    return x8 * x8 * x2;
}
#endif

#if defined(MODE_JOINED)
vec3 threadsFast(vec2 p) {
    vec2 d = p - touch;
    if (abs(d.y) > 480.0) return vec3(0.0);
    float far = abs(d.x) / (d.x < 0.0 ? 1050.0 : 1750.0);
    if (far > 1.0) return vec3(0.0);
    vec3 light = vec3(0.0);
    float open = 300.0 * pow(far, 0.85) * (1.0 - 0.25 * far);
    float middle = -95.0 * far;
    // All 7 threads lie within +-0.94*open of middle; skip loop far outside.
    if (abs(d.y - middle) < 0.94 * open + 250.0) {
        float seen = smoothstep(1.0, 0.45, far) * smoothstep(0.0, 0.12, bond * 1.12 - far);
        float a0 = far * 4.0 - t * 0.30;
        float da = far * 1.1 - t * 0.05 + 0.9;
        float b0 = far * 13.0 - t * 0.75;
        vec2 ca = vec2(cos(a0), sin(a0));
        vec2 rA = vec2(cos(da), sin(da));
        vec2 cb = vec2(cos(b0), sin(b0));
        float px = d.x * (1.0 / 150.0);
        vec2 cp = vec2(cos(px), sin(px));
        vec2 pe = cmul(cp, v_pEven.xy);
        vec2 po = cmul(cp, v_pOdd.xy);
        float eBase = 0.26 + 0.25 * energy;
        float openSlope = open * (1.0 / 1400.0);
        float kA = 4.0;
        for (int i = 0; i < 7; i++) {
            float y = middle + open * (0.74 * ca.y + 0.20 * cb.y);
            float slope = openSlope * (0.74 * ca.x * kA + 2.6 * cb.x);
            float offDist = abs(d.y - y) * inversesqrt(1.0 + slope * slope);
            float sinP;
            if ((i & 1) == 0) {
                sinP = pe.y;
                pe = cmul(pe, v_pEven.zw);
            } else {
                sinP = po.y;
                po = cmul(po, v_pOdd.zw);
            }
            float pulse = pow18(0.5 + 0.5 * sinP);
            light += mix(GOLD, PALE, pulse) * (smoothstep(2.3, 0.4, offDist) * (eBase + 1.5 * pulse)
                + (0.03 + 0.34 * pulse) / (1.0 + offDist * offDist * 0.035));
            ca = cmul(ca, rA);
            cb = cmul(cb, v_rotB);
            kA += 1.1;
        }
        light *= seen;
    }
    float r2 = dot(d, d);
    if (r2 < 1550.0 * 1550.0) {
        float r = sqrt(r2);
        float ang = atan(d.y, d.x);
        if (v_scales.x > 0.0 && r < 950.0) {
            float rn = noise(vec2(ang * 4.0 + 10.0, t * 0.9));
            float rays = rn * rn * rn;
            light += (PALE * exp(-r * (1.0 / 34.0)) * 1.5 + GOLD * exp(-r * (1.0 / 120.0)) * (0.35 + 1.3 * rays)) * v_scales.x;
        }
        if (v_scales.y > 0.0) {
            vec2 polar = vec2(ang * 9.0, r / 30.0 - t * 2.6);
            float h = hash(floor(polar));
            if (h >= 0.84 - 0.1 * energy) {
                vec2 f = (fract(polar) - 0.5) * vec2(r / 9.0, 30.0);
                light += PALE * exp(-dot(f, f) * 0.12) * exp(-r / 210.0) * 1.6 * v_scales.y;
            }
        }
    }
    return light;
}
#endif

#if defined(MODE_FULL)
vec3 threads(vec2 p) {
    vec2 d = p - touch;
    float far = abs(d.x) / (d.x < 0.0 ? 1050.0 : 1750.0);
    if (far > 1.0 || abs(d.y) > 480.0) return vec3(0.0);
    float open = 300.0 * pow(far, 0.85) * (1.0 - 0.25 * far);
    float middle = -95.0 * far;
    float seen = smoothstep(1.0, 0.45, far) * smoothstep(0.0, 0.12, bond * 1.12 - far);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 7; i++) {
        float n = float(i);
        float a = far * (4.0 + 1.1 * n) - t * (0.30 + 0.05 * n) + n * 0.9;
        float b = far * 13.0 - t * (0.75 + 0.06 * n) + n * 2.4;
        float y = middle + open * (0.74 * sin(a) + 0.20 * sin(b));
        float slope = open * (0.74 * cos(a) * (4.0 + 1.1 * n) + 0.20 * cos(b) * 13.0) * (1.0 / 1400.0);
        float off = abs(d.y - y) * inversesqrt(1.0 + slope * slope);
        float way = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;
        float pulse = pow18(0.5 + 0.5 * sin(d.x * (1.0 / 150.0) - way * t * (1.6 + 0.1 * n + energy) + n * 2.0));
        light += mix(GOLD, PALE, pulse) * (smoothstep(2.3, 0.4, off) * (0.26 + 0.25 * energy + 1.5 * pulse)
            + (0.03 + 0.34 * pulse) / (1.0 + off * off * 0.035));
    }
    light *= seen;
    float r2 = dot(d, d);
    if (r2 < 1550.0 * 1550.0) {
        float r = sqrt(r2);
        float ang = atan(d.y, d.x);
        if (v_scales.x > 0.0 && r < 950.0) {
            float rn = noise(vec2(ang * 4.0 + 10.0, t * 0.9));
            float rays = rn * rn * rn;
            light += (PALE * exp(-r * (1.0 / 34.0)) * 1.5 + GOLD * exp(-r * (1.0 / 120.0)) * (0.35 + 1.3 * rays)) * v_scales.x;
        }
        if (v_scales.y > 0.0) {
            vec2 polar = vec2(ang * 9.0, r / 30.0 - t * 2.6);
            float h = hash(floor(polar));
            if (h >= 0.84 - 0.1 * energy) {
                vec2 f = (fract(polar) - 0.5) * vec2(r / 9.0, 30.0);
                light += PALE * exp(-dot(f, f) * 0.12) * exp(-r / 210.0) * 1.6 * v_scales.y;
            }
        }
    }
    return light;
}
#endif

#if defined(MODE_ALONE) || defined(MODE_FULL)
float pow26(float x) {
    float x2 = x * x;
    float x4 = x2 * x2;
    float x8 = x4 * x4;
    return x8 * x8 * x8 * x2;
}

vec3 crown(vec2 p) {
    vec2 d = p - halo.xy;
    float r2 = dot(d, d);
    float rMax = halo.z * 1.9, rMin = halo.z * 0.5;
    if (r2 > rMax * rMax || r2 < rMin * rMin) return vec3(0.0);
    float r = sqrt(r2);
    float angle = atan(d.y, d.x);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 5; i++) {
        float n = float(i), way = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;
        float wave = 0.055 * sin(angle * (2.0 + n) + way * t * (0.35 + 0.06 * n) + n) + 0.018 * sin(angle * 9.0 - t * 0.9 + n * 2.0);
        float off = abs(r - halo.z * (1.0 + 0.045 * (n - 2.0) + wave));
        float pulse = pow26(0.5 + 0.5 * sin(angle + way * t * (0.5 + 0.08 * n) + n * 1.9));
        light += mix(GOLD, PALE, pulse) * (smoothstep(2.1, 0.4, off) * (0.20 + 0.2 * energy + 1.5 * pulse)
            + (0.025 + 0.30 * pulse) / (1.0 + off * off * 0.03));
    }
    return light;
}
#endif

#if defined(MODE_SONG)
vec3 stringsFast(vec2 p) {
    float y = p.y - lineY;
    if (abs(y) > 130.0 || p.x < from.x || p.x > ends) return vec3(0.0);
    float invSpan = v_strConst.y;
    float k0 = v_strConst.z;
    float dk = v_strConst.w;
    float s = (p.x - from.x) * invSpan;
    float held = smoothstep(0.0, 0.04, s) * smoothstep(1.0, 0.96, s);
    float played = smoothstep(head + 3.0, head - 3.0, p.x);

    float sPi = s * 3.14159;
    float s131 = s * 1.31;
    float a0 = sPi * k0 - t * 1.2;
    float da = sPi * dk - t * 0.5;
    float b0 = s131 * k0 + t * 2.1;
    float db = s131 * dk + t * 0.3 + 1.0;
    vec2 ca = vec2(cos(a0), sin(a0));
    vec2 rA = vec2(cos(da), sin(da));
    vec2 cb = vec2(cos(b0), sin(b0));
    vec2 rB = vec2(cos(db), sin(db));

    float baseAmp = held * from.y;
    float slopeScale = 0.65 * 3.14159 * invSpan;
    float k = k0;
    vec3 light = vec3(0.0);
    for (int i = 0; i < 6; i++) {
        float n = float(i);
        float loud = i < 4 ? low[i] : high[i - 4];
        float amp = baseAmp * loud * (1.0 - n * 0.1);
        float move = (ca.y * 0.65 + cb.y * 0.35) * amp;
        float slope = ca.x * k * slopeScale * amp;
        float d = abs(y - move) * inversesqrt(1.0 + slope * slope);
        light += mix(GOLD, PALE, n * (1.0 / 6.0)) * (smoothstep(2.2, 0.3, d) * 0.55 + 0.10 * loud / (1.0 + d * d * 0.02)) * (0.30 + loud);
        ca = cmul(ca, rA);
        cb = cmul(cb, rB);
        k += dk;
    }
    float past = p.x - head;
    if (low.x > 0.001 && abs(past) < 520.0) {
        vec2 g = vec2((p.x + t * 60.0) / 24.0, y / 24.0 + (y > 0.0 ? -t : t) * 1.6);
        float h = hash(floor(g));
        if (h >= 0.72) {
            vec2 f = fract(g) - 0.5;
            light += PALE * exp(-dot(f, f) * 40.0) * exp(-past * past / 26000.0) * smoothstep(110.0, 10.0, abs(y)) * low.x * 1.5;
        }
    }
    return light * mix(0.35, 1.0, played);
}
#endif

#if defined(MODE_FULL)
vec3 strings(vec2 p) {
    float y = p.y - lineY;
    if (abs(y) > 130.0 || p.x < from.x || p.x > ends) return vec3(0.0);
    float span = ends - from.x;
    float s = (p.x - from.x) / span;
    float held = smoothstep(0.0, 0.04, s) * smoothstep(1.0, 0.96, s);
    float played = smoothstep(head + 3.0, head - 3.0, p.x);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 6; i++) {
        float n = float(i);
        float loud = i < 4 ? low[i] : high[i - 4];
        float k = (9.0 + n * 7.0) * span * (1.0 / 3117.0) + 2.0;
        float a = s * k * 3.14159 - t * (1.2 + n * 0.5), b = s * k * 1.31 + t * (2.1 + n * 0.3) + n;
        float amp = held * loud * from.y * (1.0 - n * 0.1);
        float move = (sin(a) * 0.65 + sin(b) * 0.35) * amp;
        float slope = cos(a) * 0.65 * k * 3.14159 / span * amp;
        float d = abs(y - move) * inversesqrt(1.0 + slope * slope);
        light += mix(GOLD, PALE, n * (1.0 / 6.0)) * (smoothstep(2.2, 0.3, d) * 0.55 + 0.10 * loud / (1.0 + d * d * 0.02)) * (0.30 + loud);
    }
    float past = p.x - head;
    if (low.x > 0.001 && abs(past) < 520.0) {
        vec2 g = vec2((p.x + t * 60.0) / 24.0, y / 24.0 + (y > 0.0 ? -t : t) * 1.6);
        float h = hash(floor(g));
        if (h >= 0.72) {
            vec2 f = fract(g) - 0.5;
            light += PALE * exp(-dot(f, f) * 40.0) * exp(-past * past / 26000.0) * smoothstep(110.0, 10.0, abs(y)) * low.x * 1.5;
        }
    }
    return light * mix(0.35, 1.0, played);
}
#endif

vec3 dust(vec2 p) {
    float swayX = 30.0 * sin(t * 0.2 + p.y * 0.004);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float n = float(i), wide = 150.0 - 55.0 * n;
        vec2 g = (p + vec2(t * (15.0 + 9.0 * n) + swayX, t * (11.0 + 8.0 * n))) / wide + n * 17.0;
        vec2 cell = floor(g);
        float h = hash(cell);
        if (h < 0.62) continue;
        vec2 fg = fract(g);
        float fx = (fg.x - 0.5 - 0.6 * (hash(cell + 1.3) - 0.5)) * wide;
        if (abs(fx) > 8.0) continue;
        float fy = (fg.y - 0.5 - 0.6 * (hash(cell + 9.2) - 0.5)) * wide;
        float d2 = fx * fx + fy * fy;
        if (d2 > 55.0) continue;
        float tw = 0.5 + 0.5 * sin(t * (0.5 + h) + h * 90.0);
        light += GOLD * exp(-d2 * (0.16 + 0.2 * n)) * (0.25 + 0.75 * tw * tw * tw);
    }
    return light * v_scales.z;
}

vec3 burstFast(vec2 p, vec2 o, vec4 bp, vec3 tint) {
    if (bp.y <= 0.0 && bp.w <= 0.0) return vec3(0.0);
    vec2 diff = p - o;
    float d2 = dot(diff, diff);
    float hi = max(bp.x + 70.0, bp.z + 200.0);
    float lo = max(0.0, min(bp.x - 70.0, bp.z - 200.0));
    if (d2 > hi * hi || d2 < lo * lo) return vec3(0.0);
    float dist = sqrt(d2);
    float ax = 0.0;
    if (bp.y > 0.0) {
        float da = (dist - bp.x) * (1.0 / 16.0);
        ax = exp(-da * da) * bp.y;
    }
    float bx = 0.0;
    if (bp.w > 0.0) {
        float db = (dist - bp.z) * (1.0 / 46.0);
        bx = exp(-db * db) * bp.w;
    }
    vec3 light = tint * (ax * 0.75 + bx * 0.22);
    if (bx > 0.02) light += PALE * step(0.955, hash(floor(p / 7.0))) * bx * 1.3;
    return light;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;

    // 1. Background (paint and/or blurred song cover)
    vec3 bg;
#if defined(MODE_SONG)
    bg = texture(cover, p * vec2(1.0 / 3296.0, 1.0 / 1920.0)).rgb;
#else
    vec2 q = p;
    vec2 uv = qt_TexCoord0;
    if (v_minBurst.y > 0.0 || v_newsBurst.y > 0.0) {
        q = p + bendFast(p, v_clock, v_minBurst.x, v_minBurst.y * 1.25)
              + bendFast(p, news.xy, v_newsBurst.x, v_newsBurst.y * (1.2 / 1.1));
        uv = (q - off) / size;
    }
#if defined(MODE_JOINED)
    bg = halo.w > 0.5 ? joined(q, uv) : PAPER;
#elif defined(MODE_ALONE)
    bg = halo.w > 0.5 ? alone(q, uv) : PAPER;
#else
    float coverAlpha = stops.w;
    if (coverAlpha >= 1.0) {
        bg = texture(cover, p * vec2(1.0 / 3296.0, 1.0 / 1920.0)).rgb;
    } else {
        vec3 paintColor = PAPER;
        if (halo.w > 0.5) {
            if (bond <= 0.0) paintColor = alone(q, uv);
            else if (bond >= 1.0) paintColor = joined(q, uv);
            else {
                float grain = noise(p / 130.0) * 0.6 + noise(p / 34.0) * 0.28 + noise(p / 9.0) * 0.12;
                float front = bond * 1.5 - length(p - touch) / 2300.0 - grain * 0.42;
                paintColor = front > 0.0 ? joined(q, uv) : alone(q, uv);
                paintColor *= smoothstep(0.0, 0.035, abs(front));
                paintColor += vec3(1.0, 0.55, 0.16) * exp(-abs(front) * 75.0) * 1.5 + vec3(1.0, 0.85, 0.6) * exp(-abs(front) * 260.0);
            }
        }
        bg = clamp(paintColor, 0.0, 1.0);
        if (coverAlpha > 0.0) {
            vec3 cov = texture(cover, p * vec2(1.0 / 3296.0, 1.0 / 1920.0)).rgb;
            bg = mix(bg, cov, coverAlpha);
        }
    }
#endif
    bg = clamp(bg, 0.0, 1.0);
#endif

    // 2. Light effects
    vec3 light = dust(p);
#if defined(MODE_JOINED)
    light += threadsFast(p);
#elif defined(MODE_ALONE)
    light += crown(p);
#elif defined(MODE_SONG)
    light += stringsFast(p);
#else
    if (song < 1.0) {
        vec3 shape = vec3(0.0);
        if (bond > 0.0) shape += threads(p);
        if (v_scales.w > 0.0) shape += crown(p) * v_scales.w;
        light += shape * (1.0 - song);
    }
    if (song > 0.0) light += strings(p) * song;
#endif
    if (v_minBurst.y > 0.0 || v_minBurst.w > 0.0) light += burstFast(p, v_clock, v_minBurst, GOLD);
    if (v_newsBurst.y > 0.0 || v_newsBurst.w > 0.0) light += burstFast(p, news.xy, v_newsBurst, news.w > 1.5 ? ROSE : GOLD);

    // 3. Text shading and night dimming, applied analytically in the same opaque pass
    float y = qt_TexCoord0.y;
    float dark = y < stops.x ? mix(shade.x, shade.y, y / stops.x)
        : y < stops.y ? mix(shade.y, shade.z, (y - stops.x) / (stops.y - stops.x))
        : mix(shade.z, shade.w, (y - stops.y) / (1.0 - stops.y));
    float dim = 1.0 - stops.z;
    vec3 outRgb = (mix(bg, PAPER, dark) + light) * dim;
    fragColor = vec4(outRgb, 1.0) * qt_Opacity;
}
