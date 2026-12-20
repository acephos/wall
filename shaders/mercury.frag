#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 col = vec3(0.014, 0.022, 0.032) + sampleCoverGlow(p);
    vec3 artTint = sampleCoverTint(p);

    vec3 bioBase = mix(vec3(0.14, 0.86, 0.94), vec3(0.32, 0.92, 0.88) * artTint, 0.55 * tint);
    vec3 chrome = vec3(0.82, 0.90, 0.96);
    vec3 lanternCol = mix(vec3(1.0, 0.78, 0.36), artTint, 0.35 * tint);
    vec3 alertCol = vec3(1.0, 0.18, 0.24);
    bioBase = mix(bioBase, alertCol, alarm * 0.82);

    // --- 1. TALL MONITOR: Sheer Liquid-Mercury Cascade pouring down into the bezel seam ---
    float fallCenter = 860.0 + 30.0 * sin(p.y * 0.004 - t * 0.6);
    float fallHalfW = 195.0 + 28.0 * low.y + 30.0 * kick;
    // Below y=740 the cascade curves seamlessly rightward into the bezel seam (x=1107, y=940)
    float curve = smoothstep(720.0, 1020.0, p.y);
    fallCenter += curve * 260.0;
    float inFallX = smoothstep(fallHalfW, fallHalfW * 0.45, abs(p.x - fallCenter));
    float inFallY = smoothstep(1060.0, 880.0, p.y);
    float fallMask = inFallX * inFallY;

    if (fallMask > 0.001) {
        float flowSpeed = 1.65 + 1.45 * song + 0.9 * low.x;
        vec2 fp = vec2((p.x - fallCenter) * 0.026, p.y * 0.009 - t * flowSpeed);
        float w1 = fbm3(fp + vec2(0.0, -t * 0.6));
        float w2 = fbm3(fp * vec2(2.4, 1.1) + vec2(w1 * 1.4, -t * 1.3));
        // Metallic liquid mercury sheen + bright crest filaments
        float ridge = smoothstep(0.46, 0.76, w2);
        float spec = pow(max(0.0, w2), 4.0) * (1.2 + 1.4 * kick + 0.7 * high.x);
        // 5 vertical filament streams driven by FFT bands
        float streaks = 0.0;
        for (int i = 0; i < 5; i++) {
            float sx = fallCenter + (float(i) - 2.0) * 72.0 + 18.0 * sin(p.y * 0.008 - t * 2.2 + float(i));
            float ds = abs(p.x - sx);
            streaks += exp(-ds * 0.065) * (0.28 + 0.9 * band(i));
        }
        vec3 merc = mix(vec3(0.05, 0.11, 0.16), chrome * 0.52, ridge) + bioBase * (streaks * 0.48 + spec * 0.55);
        col = mix(col, merc, fallMask * 0.92);
    }

    // Falling luminous droplets along the waterfall
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float dx = 720.0 + fi * 68.0 + 25.0 * sin(fi * 3.1 + t * 0.5);
        float dy = mod(t * (260.0 + fi * 55.0 + 120.0 * low.y) + fi * 230.0, 960.0);
        float dd = length(p - vec2(dx, dy));
        col += mix(lanternCol, bioBase, fract(fi * 0.37)) * exp(-dd * 0.055) * (0.45 + 0.85 * band(i + 1));
    }

    // --- 2. BEZEL SEAM IMPACT: Mist + Splash Arc crossing into acephos ---
    vec2 splash = vec2(1140.0, 920.0);
    float dSplash = length((p - splash) * vec2(0.75, 1.35));
    float mist = exp(-dSplash * 0.0065) * (0.34 + 0.55 * low.x + 0.85 * kick) * (0.7 + 0.3 * fbm3(p * 0.015 - vec2(t * 0.8, 0.0)));
    col += mix(bioBase, chrome, 0.4) * mist;

    // --- 3. WIDE MONITOR: Bioluminescent Mirror Lake ---
    float horizon = 660.0;
    float inLake = smoothstep(horizon - 18.0, horizon + 24.0, p.y) * smoothstep(980.0, 1140.0, p.x);

    // Subtle atmospheric horizon glow above the lake
    float skyGlow = exp(-abs(p.y - horizon) * 0.0055) * smoothstep(1040.0, 1260.0, p.x);
    col += mix(bioBase, vec3(0.16, 0.32, 0.52), 0.5) * skyGlow * (0.28 + 0.35 * loud + 0.45 * voice);

    if (inLake > 0.001) {
        float depth = max(12.0, p.y - horizon);
        // Perspective projection onto the lake plane
        vec2 lakeUV = vec2((p.x - 1140.0) / (depth * 0.9 + 240.0), 180.0 / depth);
        float rip = fbm3(lakeUV * vec2(4.2, 2.2) + vec2(-t * 0.35, t * 0.48));
        float shimmer = pow(max(0.0, rip), 3.0) * smoothstep(520.0, 12.0, depth);

        // Concentric perspective shockwave rings radiating from seam impact + kicks
        float rings = 0.0;
        vec2 impactQ = (p - vec2(1150.0, 910.0)) * vec2(0.42, 1.55);
        float ir = length(impactQ);
        // Continuous waterfall wake ripples
        rings += pow(0.5 + 0.5 * sin(ir * 0.055 - t * 4.2), 6.0) * exp(-ir * 0.0014) * (0.32 + 0.55 * low.y);

        // Explosive kick rings across the water
        for (int i = 0; i < 4; i++) {
            float age = waves[i];
            if (age >= 0.0 && age < 2.6) {
                float sx = mix(1180.0, max(1240.0, strikes[i]), 0.35);
                vec2 rq = (p - vec2(sx, 890.0)) * vec2(0.46, 1.65);
                float rad = age * 720.0;
                float ring = exp(-abs(length(rq) - rad) * 0.065) * smoothstep(2.6, 0.1, age);
                rings += ring * (0.85 + 0.55 * kick);
            }
        }

        // Voice-reactive mirrored luminous band along the center water
        float vocalRibbon = exp(-abs(p.y - 835.0) * 0.018) * (0.18 + 0.9 * voice + 0.4 * high.y) * (0.65 + 0.35 * sin(p.x * 0.02 + t * 4.0));

        vec3 water = mix(vec3(0.015, 0.036, 0.055), vec3(0.04, 0.14, 0.21), smoothstep(420.0, 0.0, depth));
        water += bioBase * (shimmer * (0.55 + 0.65 * snap) + rings * 0.85 + vocalRibbon * 0.55);
        water += chrome * pow(max(0.0, rings), 2.0) * 0.45;
        col = mix(col, water, inLake);
    }

    // Drifting bioluminescent lantern orbs & water reflections (representing active AI threads)
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float lit = step(fi * 0.24, energy + 0.26);
        float lx = 1480.0 + fi * 440.0 + 110.0 * sin(t * (0.22 + fi * 0.06) + fi * 1.9);
        float ly = 640.0 - 45.0 * sin(t * 0.6 + fi * 2.3) - 35.0 * band(i + 2);
        float dLantern = length(p - vec2(lx, ly));
        vec3 lc = mix(lanternCol, bioBase, 0.25 * fi);
        col += lc * exp(-dLantern * 0.032) * (0.45 + 0.75 * band(i + 2)) * lit;
        col += vec3(1.0, 0.96, 0.88) * smoothstep(14.0, 4.0, dLantern) * lit;
        // Mirrored reflection stretched vertically on the water surface
        vec2 refP = vec2(lx + 10.0 * sin(p.y * 0.07 - t * 3.0), horizon + (horizon - ly) * 1.25 + 65.0);
        float dRef = length((p - refP) * vec2(1.4, 0.32));
        col += lc * exp(-dRef * 0.025) * inLake * 0.38 * lit;
    }

    col = mix(vec3(0.012, 0.018, 0.025), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
