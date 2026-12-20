#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Exact plunge point where the parabolic waterfall from omace strikes the lake on acephos.
const vec2 PLUNGE = vec2(1175.0, 908.0);
const float HORIZON = 685.0;

// Parabolic gravity-accelerated centerline of the waterfall from omace (810, 0) -> PLUNGE (1175, 908).
float chuteX(float y) {
    float u = clamp(y / PLUNGE.y, 0.0, 1.15);
    return 815.0 + 360.0 * pow(u, 2.45) + 12.0 * sin(u * 4.5 - t * 1.1);
}

// Sculpted liquid-mercury sheet heightfield for normal-mapped metallic fluid shading.
float fallHeight(vec2 p, float cx, float halfW) {
    float u = (p.x - cx) / max(halfW, 1.0); // -1..1 across stream
    float yNorm = clamp(p.y / PLUNGE.y, 0.0, 1.0);
    // Gravity accelerates fluid downward: stretches laminations smoothly as y increases.
    float flow = 2.0 + 1.35 * loud + 0.55 * low.x;
    float advY = p.y * (0.0135 - 0.0055 * yNorm) - t * flow;
    // Braided domain-warped liquid metal curtains
    vec2 q = vec2(u * 3.4, advY);
    float warp = fbm3(q * vec2(1.0, 0.45) + vec2(0.0, -t * 0.85));
    float silk = fbm3(vec2(u * 5.2 + (warp - 0.5) * 1.9, advY * 1.35));
    // Smooth cylindrical dome profile across width so edges catch liquid Fresnel rim light
    float dome = sqrt(max(0.0, 1.0 - u * u));
    // Kick & bass volume surges cascading down the sheet
    float surge = 0.0;
    for (int i = 0; i < 3; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 1.1) {
            float sy = age * 1450.0;
            surge += exp(-pow((p.y - sy) / 115.0, 2.0)) * smoothstep(1.1, 0.05, age);
        }
    }
    // 5 fluid stream channels modulated smoothly by FFT bands
    float strands = 0.0;
    for (int i = 0; i < 5; i++) {
        float su = (float(i) - 2.0) * 0.36 + 0.09 * sin(p.y * 0.011 - t * 2.8 + float(i) * 1.7);
        strands += exp(-pow((u - su) / 0.16, 2.0)) * (0.18 + 0.55 * band(i));
    }
    return dome * (0.55 + 0.55 * silk + 0.25 * strands + 0.32 * surge);
}

// Analytical 3D lake surface heightfield — every ripple & kick wave radiates directly from PLUNGE.
float lakeHeight(vec2 p) {
    vec2 dp = p - PLUNGE;
    // Perspective-foreshortened radial distance on the water plane
    vec2 q = vec2(dp.x * 0.48, dp.y * 1.95);
    float r = length(q);

    // 1. Continuous waterfall impact wave train propagating outward at wave speed c
    float cSpeed = 5.4 + 2.2 * loud;
    float baseWave = sin(r * 0.068 - t * cSpeed) * exp(-r * 0.00145) * (0.42 + 0.55 * low.y + 0.35 * loud);
    float harmonic = sin(r * 0.135 - t * (cSpeed * 1.45) + 0.8) * exp(-r * 0.0022) * (0.18 + 0.35 * low.z);

    // 2. Synchronized kick tsunami rings launched from the exact plunge point on every beat
    float beatWaves = 0.0;
    for (int i = 0; i < 4; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 2.8) {
            float rad = age * 640.0;
            float env = exp(-pow((r - rad) / (58.0 + age * 28.0), 2.0)) * smoothstep(2.8, 0.08, age);
            beatWaves += cos((r - rad) * 0.115) * env * (1.25 + 0.65 * kick);
        }
    }

    // 3. Subtle secondary ripples & vocal capillary shimmer
    float depth = max(14.0, p.y - HORIZON);
    vec2 persp = vec2((p.x - PLUNGE.x) / (depth * 0.85 + 220.0), 170.0 / depth);
    float micro = (fbm3(persp * vec2(4.5, 2.6) + vec2(-t * 0.42, t * 0.36)) - 0.5) * (0.32 + 0.45 * snap + 0.45 * high.y);
    float vocal = sin(r * 0.095 - t * 8.2) * exp(-abs(p.y - 845.0) * 0.011) * (0.35 * voice);

    return baseWave + harmonic + beatWaves + micro + vocal;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;

    // Album-cover-driven iridescent liquid mercury palette (cool liquid chrome when idle)
    vec3 idleMercury = vec3(0.56, 0.74, 0.86);
    vec3 accentCol = sampleCoverAccent(idleMercury);
    vec3 alertCol = vec3(1.0, 0.18, 0.24);
    accentCol = mix(accentCol, alertCol, alarm * 0.85);
    vec3 chromeHi = mix(vec3(0.92, 0.96, 1.0), accentCol * 0.65 + vec3(0.55), 0.45 * tint);
    vec3 deepCol = mix(vec3(0.015, 0.020, 0.028), accentCol * 0.08 + vec3(0.010), 0.75 * tint);

    vec3 col = deepCol + sampleCoverGlow(p) * 1.15;

    // Subtle atmospheric horizon & reflection sky on acephos
    float aboveLake = smoothstep(HORIZON + 20.0, HORIZON - 240.0, p.y);
    float horizGlow = exp(-abs(p.y - HORIZON) * 0.0052) * smoothstep(980.0, 1280.0, p.x);
    col += mix(accentCol, chromeHi, 0.25) * horizGlow * (0.26 + 0.35 * loud + 0.45 * voice);
    col += accentCol * aboveLake * smoothstep(1040.0, 1400.0, p.x) * (0.04 + 0.06 * song);

    // --- 1. NORMAL-MAPPED MIRROR LAKE ON ACEPHOS ---
    float inLake = smoothstep(HORIZON - 12.0, HORIZON + 18.0, p.y) * smoothstep(1020.0, 1145.0, p.x);
    if (inLake > 0.001) {
        float eps = 6.0;
        float hC = lakeHeight(p);
        float hX = lakeHeight(p + vec2(eps, 0.0));
        float hY = lakeHeight(p + vec2(0.0, eps));
        vec3 N = normalize(vec3(-(hX - hC) * 1.55, -(hY - hC) * 2.15, 1.0));
        vec3 V = vec3(0.0, -0.35, 0.936);
        float fresnel = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.2);

        // Two liquid-metal light reflections: bright overhead horizon key + album-accented rim
        vec3 L1 = normalize(vec3(-0.35, -0.72, 0.60));
        vec3 L2 = normalize(vec3(0.55, -0.45, 0.70));
        float spec1 = pow(max(0.0, dot(reflect(-L1, N), V)), 22.0);
        float spec2 = pow(max(0.0, dot(reflect(-L2, N), V)), 10.0);
        float crest = smoothstep(0.28, 1.15, hC);

        // Local album cover reflection bent by wave normal
        vec3 envRef = accentCol * (0.24 + 0.52 * fresnel);
        if (tint > 0.001) {
            vec2 ruv = clamp((p + N.xy * 260.0) / vec2(3294.0, 1920.0), 0.02, 0.98);
            vec3 covRef = texture(cover, ruv).rgb;
            float cl = dot(covRef, vec3(0.299, 0.587, 0.114));
            covRef = max(vec3(0.02), cl + (covRef - cl) * 1.55);
            envRef = mix(envRef, covRef * 0.95 + accentCol * 0.25, tint * 0.68);
        }

        float depthFade = smoothstep(540.0, 18.0, p.y - HORIZON);
        vec3 water = mix(deepCol * 0.75, envRef, 0.35 + 0.55 * fresnel);
        water += accentCol * (crest * 0.42 + spec2 * (0.65 + 0.55 * loud)) * (0.65 + 0.35 * depthFade);
        water += chromeHi * spec1 * (1.05 + 0.75 * kick + 0.45 * snap);
        // Subtle luminous foam lines riding the sharpest kick crests
        water += chromeHi * smoothstep(0.95, 1.65, hC) * 0.55;

        col = mix(col, water, inLake);
    }

    // --- 2. SCULPTED LIQUID-MERCURY WATERFALL (omace -> parabolic arc across bezel -> PLUNGE) ---
    float cx = chuteX(p.y);
    float yNorm = clamp(p.y / PLUNGE.y, 0.0, 1.0);
    // Stream narrows slightly as gravity accelerates it, then flares softly into the plunge lip
    float halfW = (178.0 - 42.0 * sin(yNorm * PI * 0.85) + 26.0 * smoothstep(0.75, 1.0, yNorm)) * (1.0 + 0.12 * low.x + 0.10 * kick);
    float distEdge = abs(p.x - cx);
    float edgeMask = smoothstep(halfW + 18.0, halfW - 14.0, distEdge);
    float yMask = smoothstep(PLUNGE.y + 42.0, PLUNGE.y - 26.0, p.y);
    float fallMask = edgeMask * yMask;

    if (fallMask > 0.001) {
        float e = 5.0;
        float fhC = fallHeight(p, cx, halfW);
        float fhX = fallHeight(p + vec2(e, 0.0), cx, halfW);
        float fhY = fallHeight(p + vec2(0.0, e), chuteX(p.y + e), halfW);
        vec3 Nf = normalize(vec3(-(fhX - fhC) * 4.2, -(fhY - fhC) * 2.4, 1.0));
        vec3 Vf = vec3(0.0, 0.0, 1.0);
        float fresF = pow(1.0 - clamp(dot(Nf, Vf), 0.0, 1.0), 2.6);
        vec3 Lkey = normalize(vec3(-0.48, -0.52, 0.70));
        vec3 Lrim = normalize(vec3(0.70, 0.25, 0.65));
        float specF = pow(max(0.0, dot(reflect(-Lkey, Nf), Vf)), 18.0);
        float rimF = pow(max(0.0, dot(reflect(-Lrim, Nf), Vf)), 8.0);

        // Dark liquid-obsidian mercury core with intense album-accented specular ridges & chrome highlights
        vec3 merc = mix(deepCol * 0.9, accentCol * 0.62, 0.28 + 0.65 * fresF);
        merc += accentCol * (fhC * 0.42 + rimF * (0.75 + 0.55 * voice));
        merc += chromeHi * (specF * (1.15 + 0.85 * kick) + pow(max(0.0, fhC), 3.0) * 0.45);
        col = mix(col, merc, fallMask * 0.96);
    }

    // --- 3. PLUNGE IMPACT CROWN, MIST & BALLISTIC SPLASH DROPLETS AT (1175, 908) ---
    vec2 sp = p - PLUNGE;
    float dPlunge = length(sp * vec2(0.55, 1.45));
    float boil = fbm3(sp * 0.022 - vec2(t * 2.2, -t * 1.4));
    // Churning mercury collar + mist cloud where the waterfall slams into the lake
    float collar = exp(-dPlunge * 0.011) * (0.55 + 0.45 * boil) * (0.65 + 0.85 * low.x + 1.15 * kick);
    float mist = exp(-length(sp * vec2(0.45, 0.95)) * 0.0048) * (0.20 + 0.28 * loud + 0.40 * kick) * (0.65 + 0.35 * boil);
    col += mix(accentCol, chromeHi, 0.55) * collar * 0.95 + accentCol * mist * 0.55;

    // 14 ballistic liquid-mercury splash beads arcing upward & rightward out of the plunge pool
    for (int i = 0; i < 14; i++) {
        float fi = float(i);
        float speed = 0.72 + fract(fi * 0.37) * 0.65 + 0.35 * kick;
        float u = fract(t * speed + fi * 0.293);
        float vx = (120.0 + fract(fi * 0.61) * 340.0) * (0.85 + 0.45 * low.y + 0.55 * kick);
        float vy = (165.0 + fract(fi * 0.83) * 260.0) * (0.82 + 0.55 * kick + 0.35 * band(i % 8));
        float grav = 560.0;
        vec2 dropPos = PLUNGE + vec2(vx * u - 35.0, -vy * u + 0.5 * grav * u * u);
        float dd = length(p - dropPos);
        float dropR = (5.0 + 5.0 * fract(fi * 0.53)) * (1.0 - 0.55 * u) * (1.0 + 0.35 * kick);
        float fade = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.78, u);
        col += mix(chromeHi, accentCol, 0.35) * smoothstep(dropR + 3.0, dropR * 0.3, dd) * fade * 1.15;
        col += accentCol * exp(-dd * 0.06) * fade * (0.35 + 0.65 * snap);
    }

    // Subtle floating metallic/album-accented orbs drifting over the lake for active AI threads
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float lit = step(fi * 0.24, energy + 0.26);
        float lx = 1540.0 + fi * 430.0 + 85.0 * sin(t * (0.19 + fi * 0.05) + fi * 1.9);
        float ly = 635.0 - 38.0 * sin(t * 0.55 + fi * 2.3) - 24.0 * band(i + 2);
        float dOrb = length(p - vec2(lx, ly));
        vec3 oc = mix(chromeHi, accentCol, 0.55);
        col += oc * exp(-dOrb * 0.036) * (0.42 + 0.70 * band(i + 2)) * lit;
        col += vec3(1.0) * smoothstep(11.0, 3.0, dOrb) * lit;
        // Mirrored reflection on the rippled water below
        vec2 refP = vec2(lx + 14.0 * sin(p.y * 0.065 - t * 3.2), HORIZON + (HORIZON - ly) * 1.35 + 55.0);
        float dRef = length((p - refP) * vec2(1.5, 0.28));
        col += oc * exp(-dRef * 0.028) * inLake * 0.34 * lit;
    }

    col = mix(vec3(0.012, 0.016, 0.022), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
