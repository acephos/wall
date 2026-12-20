#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Physically honest dual-monitor liquid mercury fountain & continuous mirror lake:
//   - Architectural obsidian-chrome weir / spillway lip at top of omace (y = 74, x = 830)
//   - Strictly vertical gravity-accelerated fall (A(y) * v(y) = const -> gentle surface-tension necking)
//   - Plunges straight down into the continuous mirror lake on omace at PLUNGE = (830, 920)
//   - Mirror lake spans BOTH monitors seamlessly (x in [0, 3294], y in [755, 1176])
//   - Concentric 3D normal-mapped ripples & kick wave trains radiate visibly across omace AND cross the bezel across acephos!

const float WEIR_Y = 74.0;
const float STREAM_X = 830.0;
const float HORIZON = 755.0;
const vec2 PLUNGE = vec2(830.0, 920.0);

// Natural gravity width profile: widens slightly at the overflow meniscus, narrows subtly as v = sqrt(2gy) increases.
float streamHalfW(float y) {
    float drop = clamp((y - WEIR_Y) / (PLUNGE.y - WEIR_Y), 0.0, 1.0);
    // Continuity equation: w ~ 1 / (1 + k * sqrt(drop)), plus slight flare right at impact collar
    float neck = 138.0 / (1.0 + 0.24 * sqrt(drop + 0.04));
    float flare = 18.0 * smoothstep(0.84, 1.0, drop);
    return (neck + flare) * (1.0 + 0.10 * low.x + 0.08 * kick);
}

// Normal-mapped vertical liquid-mercury curtain heightfield with true gravity acceleration.
float fallHeight(vec2 p, float halfW) {
    float u = (p.x - STREAM_X) / max(halfW, 1.0); // -1..1 across stream
    float drop = clamp((p.y - WEIR_Y) / (PLUNGE.y - WEIR_Y), 0.0, 1.0);
    // Smooth cylindrical cross-section so edges catch authentic metallic Fresnel rim light
    float dome = sqrt(max(0.0, 1.0 - u * u));

    // Gravity stretches vertical fluid texture as fall velocity increases:
    // Laminar glassy sheet near the weir lip -> silky braided turbulent streaks lower down.
    float speed = 2.4 + 1.45 * loud + 0.55 * low.x;
    float gravCoord = sqrt(max(0.0, p.y - WEIR_Y) + 18.0) * 0.52 - t * speed;

    // Gentle low-frequency liquid curtain undulations (laminar near top, richer below)
    float turb = smoothstep(0.04, 0.72, drop);
    float w1 = fbm3(vec2(u * 2.6, gravCoord * 0.85));
    float w2 = fbm3(vec2(u * 4.8 + (w1 - 0.5) * 1.45 * turb, gravCoord * 1.65 - t * 0.9));
    // Vertical falling mercury silk threads driven subtly by FFT bands
    float ribs = 0.0;
    for (int i = 0; i < 5; i++) {
        float su = (float(i) - 2.0) * 0.38 + 0.05 * turb * sin(gravCoord * 2.2 + float(i) * 1.9);
        ribs += exp(-pow((u - su) / 0.14, 2.0)) * (0.14 + 0.42 * band(i));
    }

    // Bass / kick pressure swells racing straight down the waterfall into the plunge pool
    float surge = 0.0;
    for (int i = 0; i < 3; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 0.85) {
            float sy = WEIR_Y + age * 1250.0;
            surge += exp(-pow((p.y - sy) / 95.0, 2.0)) * smoothstep(0.85, 0.04, age);
        }
    }

    float surface = mix(0.72 + 0.12 * w1, 0.42 + 0.62 * w2 + 0.22 * ribs, turb);
    return dome * (surface + 0.28 * surge);
}

// Continuous 3D mirror lake heightfield spanning BOTH omace (x=0..1080) and acephos (x=1134..3294).
// Every ripple radiates physically outward from the exact vertical impact point PLUNGE = (830, 920)!
float lakeHeight(vec2 p) {
    vec2 dp = p - PLUNGE;
    // Perspective-foreshortened distance on the horizontal water plane
    vec2 q = vec2(dp.x * 0.54, dp.y * 2.15);
    float r = length(q);

    // 1. Continuous gravity-fed waterfall impact waves propagating smoothly outward on BOTH screens
    float cSpeed = 5.6 + 2.2 * loud;
    float atten = 1.0 / (1.0 + r * 0.0022);
    float primary = sin(r * 0.078 - t * cSpeed) * atten * (0.48 + 0.52 * low.y + 0.35 * loud);
    float overtone = sin(r * 0.155 - t * (cSpeed * 1.42) + 0.9) * atten * exp(-r * 0.0012) * (0.20 + 0.32 * low.z);

    // 2. Synchronized kick tsunami rings launched from PLUNGE on omace and sweeping across acephos!
    float beatWaves = 0.0;
    for (int i = 0; i < 4; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 3.4) {
            float rad = age * 590.0;
            float width = 52.0 + age * 26.0;
            float env = exp(-pow((r - rad) / width, 2.0)) * smoothstep(3.4, 0.08, age);
            beatWaves += cos((r - rad) * 0.115) * env * (1.35 + 0.65 * kick);
        }
    }

    // 3. Fine capillary surface texture & vocal shimmer across the full dual-monitor lake
    float depth = max(14.0, p.y - HORIZON);
    vec2 persp = vec2((p.x - PLUNGE.x) / (depth * 0.85 + 240.0), 180.0 / depth);
    float micro = (fbm3(persp * vec2(4.2, 2.4) + vec2(t * 0.25, t * 0.35)) - 0.5) * (0.26 + 0.42 * snap + 0.38 * high.y);
    float vocal = sin(r * 0.095 - t * 8.0) * exp(-abs(p.y - 905.0) * 0.011) * (0.38 * voice);

    return primary + overtone + beatWaves + micro + vocal;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;

    // Album-cover-driven iridescent liquid mercury palette (liquid silver-chrome when idle)
    vec3 idleMercury = vec3(0.62, 0.74, 0.84);
    vec3 accentCol = sampleCoverAccent(idleMercury);
    vec3 alertCol = vec3(1.0, 0.18, 0.24);
    accentCol = mix(accentCol, alertCol, alarm * 0.85);
    vec3 chromeHi = mix(vec3(0.94, 0.97, 1.0), accentCol * 0.55 + vec3(0.60), 0.48 * tint);
    vec3 deepCol = mix(vec3(0.014, 0.018, 0.024), accentCol * 0.075 + vec3(0.010), 0.78 * tint);

    vec3 col = deepCol + sampleCoverGlow(p) * 1.10;

    // Atmospheric horizon glow stretching continuously across BOTH monitors at y = HORIZON
    float horizGlow = exp(-abs(p.y - HORIZON) * 0.0058);
    col += mix(accentCol, chromeHi, 0.25) * horizGlow * (0.22 + 0.34 * loud + 0.40 * voice);

    // =========================================================================
    // 1. CONTINUOUS 3D NORMAL-MAPPED MIRROR LAKE ACROSS BOTH OMACE & ACEPHOS
    // =========================================================================
    float inLake = smoothstep(HORIZON - 8.0, HORIZON + 14.0, p.y) * smoothstep(lineY + 25.0, lineY - 12.0, p.y);
    if (inLake > 0.001) {
        float eps = 5.5;
        float hC = lakeHeight(p);
        float hX = lakeHeight(p + vec2(eps, 0.0));
        float hY = lakeHeight(p + vec2(0.0, eps));
        vec3 N = normalize(vec3(-(hX - hC) * 1.65, -(hY - hC) * 2.25, 1.0));
        vec3 V = vec3(0.0, -0.34, 0.94);
        float fresnel = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.0);

        vec3 L1 = normalize(vec3(-0.28, -0.75, 0.60));
        vec3 L2 = normalize(vec3(0.55, -0.42, 0.72));
        float spec1 = pow(max(0.0, dot(reflect(-L1, N), V)), 24.0);
        float spec2 = pow(max(0.0, dot(reflect(-L2, N), V)), 9.0);
        float crest = smoothstep(0.24, 1.15, hC);

        // Album cover specular reflection warped by live wave normals
        vec3 envRef = accentCol * (0.22 + 0.56 * fresnel);
        if (tint > 0.001) {
            vec2 ruv = clamp((p + N.xy * 280.0) / vec2(3294.0, 1920.0), 0.02, 0.98);
            vec3 covRef = texture(cover, ruv).rgb;
            float cl = dot(covRef, vec3(0.299, 0.587, 0.114));
            covRef = max(vec3(0.02), cl + (covRef - cl) * 1.60);
            envRef = mix(envRef, covRef * 0.95 + accentCol * 0.28, tint * 0.72);
        }

        float depthFade = smoothstep(420.0, 14.0, p.y - HORIZON);
        vec3 water = mix(deepCol * 0.72, envRef, 0.36 + 0.56 * fresnel);
        water += accentCol * (crest * 0.44 + spec2 * (0.68 + 0.55 * loud)) * (0.68 + 0.32 * depthFade);
        water += chromeHi * spec1 * (1.15 + 0.85 * kick + 0.45 * snap);
        // Gleaming silver-mercury highlights on the sharpest concentric wave crests
        water += chromeHi * smoothstep(0.88, 1.55, hC) * 0.58;

        // Vertical mirrored reflection of the waterfall column on omace's water
        float refDist = abs(p.x - STREAM_X + N.x * 48.0);
        float refCol = exp(-pow(refDist / 115.0, 2.0)) * smoothstep(PLUNGE.y - 10.0, PLUNGE.y + 180.0, p.y);
        water += mix(accentCol, chromeHi, 0.4) * refCol * (0.28 + 0.32 * loud);

        col = mix(col, water, inLake);
    }

    // =========================================================================
    // 2. ARCHITECTURAL OVERFLOW WEIR / SPILLWAY AT TOP OF OMACE (y = WEIR_Y)
    // =========================================================================
    if (p.x > 560.0 && p.x < 1080.0 && p.y < 140.0) {
        // Dark machined obsidian-steel trough holding the reservoir above the weir lip
        vec2 boxD = abs(p - vec2(STREAM_X, 34.0)) - vec2(158.0, 38.0);
        float trough = smoothstep(3.0, -2.0, max(boxD.x, boxD.y));
        col = mix(col, vec3(0.045, 0.048, 0.056), trough * 0.95);
        // Brushed metallic spillway lip right at y = WEIR_Y where the mercury rolls over
        float lip = smoothstep(7.0, 0.5, abs(p.y - WEIR_Y)) * smoothstep(162.0, 148.0, abs(p.x - STREAM_X));
        col += mix(chromeHi, accentCol, 0.35) * lip * (0.78 + 0.35 * loud);
        // Subtle glowing liquid meniscus pooling just above the lip
        float pool = smoothstep(26.0, 0.0, abs(p.y - (WEIR_Y - 12.0))) * smoothstep(145.0, 120.0, abs(p.x - STREAM_X));
        col += mix(accentCol, chromeHi, 0.45) * pool * (0.35 + 0.35 * low.x);
    }

    // =========================================================================
    // 3. STRICTLY VERTICAL GRAVITY-ACCELERATED LIQUID-MERCURY WATERFALL
    // =========================================================================
    float halfW = streamHalfW(p.y);
    float distX = abs(p.x - STREAM_X);
    // Subtle organic liquid edge ripple that grows slightly with fall distance
    float drop = clamp((p.y - WEIR_Y) / (PLUNGE.y - WEIR_Y), 0.0, 1.0);
    float edgeWobble = (fbm3(vec2(p.y * 0.018 - t * 3.8, sign(p.x - STREAM_X) * 2.1)) - 0.5) * (10.0 + 18.0 * drop + 12.0 * low.y);
    float edgeMask = smoothstep(halfW + 10.0 + edgeWobble, halfW - 10.0 + edgeWobble, distX);
    float yMask = smoothstep(WEIR_Y - 6.0, WEIR_Y + 8.0, p.y) * smoothstep(PLUNGE.y + 34.0, PLUNGE.y - 18.0, p.y);
    float fallMask = edgeMask * yMask;

    if (fallMask > 0.001) {
        float e = 4.5;
        float fhC = fallHeight(p, halfW);
        float fhX = fallHeight(p + vec2(e, 0.0), halfW);
        float fhY = fallHeight(p + vec2(0.0, e), streamHalfW(p.y + e));
        vec3 Nf = normalize(vec3(-(fhX - fhC) * 4.6, -(fhY - fhC) * 2.6, 1.0));
        vec3 Vf = vec3(0.0, 0.0, 1.0);
        float fresF = pow(1.0 - clamp(dot(Nf, Vf), 0.0, 1.0), 2.5);
        vec3 Lkey = normalize(vec3(-0.46, -0.50, 0.73));
        vec3 Lrim = normalize(vec3(0.72, 0.18, 0.66));
        float specF = pow(max(0.0, dot(reflect(-Lkey, Nf), Vf)), 20.0);
        float rimF = pow(max(0.0, dot(reflect(-Lrim, Nf), Vf)), 8.0);

        // Thick glossy dark liquid mercury catching vivid album-cover Fresnel + sharp silver highlights
        vec3 merc = mix(deepCol * 0.85, accentCol * 0.68, 0.30 + 0.66 * fresF);
        merc += accentCol * (fhC * 0.44 + rimF * (0.78 + 0.58 * voice));
        merc += chromeHi * (specF * (1.25 + 0.85 * kick) + pow(max(0.0, fhC), 3.2) * 0.48);
        // Crisp bright meniscus fold right as the liquid bends over the weir lip
        float bendHi = exp(-pow((p.y - (WEIR_Y + 12.0)) / 18.0, 2.0));
        merc += chromeHi * bendHi * 0.55;
        col = mix(col, merc, fallMask * 0.97);
    }

    // Detached vertical liquid-mercury droplets falling alongside the outer edges of the stream
    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float sideSign = mod(fi, 2.0) < 0.5 ? -1.0 : 1.0;
        float u = fract(t * (0.62 + 0.25 * fract(fi * 0.43)) + fi * 0.317);
        // True gravity y(u) = WEIR_Y + 0.5 * g * u^2
        float dy = WEIR_Y + 40.0 + (PLUNGE.y - WEIR_Y - 40.0) * u * u;
        float dx = STREAM_X + sideSign * (streamHalfW(dy) + 14.0 + 26.0 * fract(fi * 0.71) * u);
        float dd = length((p - vec2(dx, dy)) * vec2(1.3, 0.65)); // stretched slightly by fall speed
        float fade = smoothstep(0.05, 0.20, u) * smoothstep(1.0, 0.90, u);
        col += mix(chromeHi, accentCol, 0.4) * smoothstep(7.0, 2.0, dd) * fade * (0.65 + 0.55 * snap);
    }

    // =========================================================================
    // 4. SYMMETRICAL PLUNGE IMPACT CROWN & BALLISTIC SPLASHES AT (830, 920)
    // =========================================================================
    vec2 sp = p - PLUNGE;
    float dPlunge = length(sp * vec2(0.58, 1.55));
    float boil = fbm3(sp * 0.024 - vec2(0.0, -t * 2.6));
    float collar = exp(-dPlunge * 0.0115) * (0.55 + 0.45 * boil) * (0.68 + 0.85 * low.x + 1.15 * kick);
    float mist = exp(-length(sp * vec2(0.45, 1.05)) * 0.0055) * (0.22 + 0.30 * loud + 0.42 * kick) * (0.65 + 0.35 * boil);
    col += mix(accentCol, chromeHi, 0.58) * collar * 0.95 + accentCol * mist * 0.52;

    // 16 symmetrical ballistic mercury splash beads launching both left & right (some arcing toward acephos!)
    for (int i = 0; i < 16; i++) {
        float fi = float(i);
        float dir = mod(fi, 2.0) < 0.5 ? 1.0 : -1.0;
        float speed = 0.76 + fract(fi * 0.37) * 0.62 + 0.32 * kick;
        float u = fract(t * speed + fi * 0.271);
        float vx = dir * (95.0 + fract(fi * 0.61) * 285.0) * (0.85 + 0.45 * low.y + 0.55 * kick);
        float vy = (160.0 + fract(fi * 0.83) * 255.0) * (0.82 + 0.55 * kick + 0.35 * band(i % 8));
        float grav = 580.0;
        vec2 dropPos = PLUNGE + vec2(vx * u + dir * 24.0, -vy * u + 0.5 * grav * u * u);
        float dd = length(p - dropPos);
        float dropR = (4.8 + 4.8 * fract(fi * 0.53)) * (1.0 - 0.50 * u) * (1.0 + 0.35 * kick);
        float fade = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.80, u);
        col += mix(chromeHi, accentCol, 0.35) * smoothstep(dropR + 2.8, dropR * 0.3, dd) * fade * 1.15;
        col += accentCol * exp(-dd * 0.062) * fade * (0.35 + 0.65 * snap);
    }

    // Subtle floating orbs over acephos's mirror lake reflecting active AI threads
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float lit = step(fi * 0.24, energy + 0.26);
        float lx = 1520.0 + fi * 430.0 + 85.0 * sin(t * (0.19 + fi * 0.05) + fi * 1.9);
        float ly = 685.0 - 38.0 * sin(t * 0.55 + fi * 2.3) - 24.0 * band(i + 2);
        float dOrb = length(p - vec2(lx, ly));
        vec3 oc = mix(chromeHi, accentCol, 0.55);
        col += oc * exp(-dOrb * 0.036) * (0.42 + 0.70 * band(i + 2)) * lit;
        col += vec3(1.0) * smoothstep(10.0, 3.0, dOrb) * lit;
        vec2 refP = vec2(lx + 14.0 * sin(p.y * 0.065 - t * 3.2), HORIZON + (HORIZON - ly) * 1.35 + 48.0);
        float dRef = length((p - refP) * vec2(1.5, 0.28));
        col += oc * exp(-dRef * 0.028) * inLake * 0.36 * lit;
    }

    col = mix(vec3(0.012, 0.015, 0.020), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
