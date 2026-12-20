#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Real high-resolution Icelandic astrophotography plate:
//   omace (side == 0): alpine_tall.webp (Kirkjufell mountain + double waterfalls + aurora sky)
//   acephos (side == 1): alpine_wide.webp (Alftavatn mirror alpine lake + mountains + aurora sky)
layout(binding = 2) uniform sampler2D scene;

// Smooth linear interpolation across all 8 FFT bands (ZERO vertical band seams!).
float smoothBand(float x01) {
    float f = clamp(x01, 0.0, 1.0) * 7.0;
    int i0 = int(floor(f));
    int i1 = min(i0 + 1, 7);
    return mix(band(i0), band(i1), fract(f));
}

// Harmonious secondary aurora hue derived from primary album cover accent.
vec3 auroraSecondary(vec3 primary) {
    vec3 idleSec = vec3(0.48, 0.28, 0.92);
    vec3 rot = vec3(primary.b * 0.80 + primary.r * 0.25, primary.r * 0.40 + primary.g * 0.55, primary.g * 0.70 + primary.b * 0.45);
    return mix(idleSec, clamp(rot * 1.15, 0.0, 1.0), tint * 0.85);
}

// Re-tints the real photograph's emerald/violet aurora & water glow into the live album cover palette.
vec3 recolorAurora(vec3 rgb, vec3 aur1, vec3 aur2, float weight, float wx) {
    float l = dot(rgb, vec3(0.299, 0.587, 0.114));
    float hi = max(rgb.r, max(rgb.g, rgb.b));
    float lo = min(rgb.r, min(rgb.g, rgb.b));
    float sat = (hi - lo) / max(hi, 0.001);
    // Preserve natural dark rocks/shadows while richly tinting glowing aurora & reflected sky light
    float chromaMask = smoothstep(0.05, 0.34, sat) * smoothstep(0.04, 0.26, l);
    vec3 targetHue = mix(aur1, aur2, 0.5 + 0.5 * sin(wx * 5.2 + 0.6));
    // Keep realistic photographic luminance + subtle crisp white core in the brightest aurora streaks
    vec3 tinted = mix(targetHue * (l * 1.42), vec3(l * 1.12), smoothstep(0.55, 0.92, l) * 0.45);
    return mix(rgb, tinted, clamp(chromaMask * weight, 0.0, 0.92));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = off + uv * size;
    float wx = clamp(p.x / 3294.0, 0.0, 1.0);

    vec3 idleAur = vec3(0.22, 0.88, 0.62);
    vec3 aur1 = sampleCoverAccent(idleAur);
    vec3 alertCol = vec3(1.0, 0.22, 0.24);
    aur1 = mix(aur1, alertCol, alarm * 0.82);
    vec3 aur2 = auroraSecondary(aur1);

    float bSmooth = smoothBand(wx);

    // =========================================================================
    // 1. LIVE FLOW-MAPPED WATERFALL & SILKY LAKE DISPLACEMENT ON THE REAL PHOTO
    // =========================================================================
    vec2 sampleUV = uv;
    float waterMask = 0.0;
    float waterfallMask = 0.0;

    if (side < 0.5) {
        // OMACE (alpine_tall.webp):
        // Real double waterfalls sit in uv.x in [0.30, 0.58], uv.y in [0.43, 0.61] (y = 825..1170)
        // Plunge pool sits around uv.x in [0.36, 0.66], uv.y in [0.51, 0.62]
        vec2 wfQ = (uv - vec2(0.45, 0.515)) / vec2(0.11, 0.085);
        waterfallMask = exp(-dot(wfQ, wfQ) * 1.35);

        // Dual-phase seamless downward flow-map advection inside the real waterfall!
        float flowSpeed = 0.48 + 0.35 * loud;
        float phA = fract(t * flowSpeed);
        float phB = fract(t * flowSpeed + 0.5);
        float blend = abs(phA * 2.0 - 1.0);
        float drift = (mix(phA, phB, blend) - 0.5) * 0.018 * waterfallMask;
        float swayX = (fbm3(vec2(uv.x * 18.0, uv.y * 12.0 - t * 2.2)) - 0.5) * 0.004 * waterfallMask;
        sampleUV += vec2(swayX, -drift);

        // Gentle concentric ripple glow in the real dark plunge pool on omace
        vec2 poolQ = (uv - vec2(0.51, 0.545)) / vec2(0.18, 0.065);
        waterMask = exp(-dot(poolQ, poolQ) * 1.2) * smoothstep(0.47, 0.52, uv.y);
    } else {
        // ACEPHOS (alpine_wide.webp):
        // Real calm alpine mirror lake sits cleanly below uv.y ~ 0.445 (local y ~ 640) down to lineY (uv.y ~ 0.61)
        waterMask = smoothstep(0.438, 0.456, uv.y) * smoothstep(0.65, 0.58, uv.y);
        if (waterMask > 0.001) {
            float lakeDepth = clamp((uv.y - 0.442) / 0.18, 0.0, 1.0);
            // Smooth, organic, non-checkerboard horizontal glassy water refraction
            float n1 = fbm3(vec2(uv.x * 7.5 - t * 0.18, lakeDepth * 9.0 + t * 0.25)) - 0.5;
            float n2 = fbm3(vec2(uv.x * 14.0 + t * 0.12, lakeDepth * 16.0 - t * 0.18)) - 0.5;

            // Smooth concentric kick swell rolling rightward across the real lake from the left bezel
            float radDist = length(vec2((p.x - 520.0) * 0.42, (p.y - 980.0) * 1.85));
            float kickSwell = 0.0;
            for (int i = 0; i < 3; i++) {
                float age = waves[i];
                if (age >= 0.0 && age < 3.4) {
                    float rad = age * 520.0;
                    float env = exp(-pow((radDist - rad) / (85.0 + age * 30.0), 2.0)) * smoothstep(3.4, 0.12, age);
                    kickSwell += sin((radDist - rad) * 0.052) * env * (0.0045 + 0.004 * kick);
                }
            }
            float horizRip = (n1 * 0.0045 + n2 * 0.0022) * (0.45 + 0.55 * lakeDepth) * (0.75 + 0.65 * loud);
            sampleUV.x += horizRip + kickSwell * 0.5;
            sampleUV.y += (n1 * 0.0025 + kickSwell) * lakeDepth;
        }
    }

    vec3 col = texture(scene, clamp(sampleUV, 0.002, 0.998)).rgb;

    // Slight atmospheric deepening so the night scene feels crisp, cinematic & rich on OLED/IPS
    col = pow(max(col, 0.0), vec3(1.06));

    // =========================================================================
    // 2. REAL-TIME ALBUM-COVER AURORA RECOLORING + BRIGHTENING NOTE/BEAT TRAILS
    // =========================================================================
    float skyMask = side < 0.5
        ? smoothstep(0.46, 0.22, uv.y)
        : smoothstep(0.455, 0.36, uv.y);
    float luma = dot(col, vec3(0.299, 0.587, 0.114));

    // Recolor real aurora sky + water reflections to match the playing album cover
    float tintStrength = max(tint, alarm) * 0.88;
    if (tintStrength > 0.001) {
        col = recolorAurora(col, aur1, aur2, tintStrength * max(skyMask, waterMask * 0.95), wx);
    }

    // Traveling luminous beat waves & note-reactive aurora curtains riding across the REAL sky
    float trailWave = 0.0;
    for (int i = 0; i < 3; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 2.8) {
            float travelX = fract(0.10 + age * 0.36 + float(i) * 0.18);
            float d = abs(wx - travelX);
            trailWave += exp(-pow(d / 0.11, 2.0)) * smoothstep(2.8, 0.12, age) * (0.55 + 0.55 * kick);
        }
    }
    // Smooth vertical pleated aurora shimmer curtains (zero sharp vertical seams!)
    float curtain = 0.5 + 0.5 * sin(p.x * 0.0075 - t * 0.42 + fbm3(vec2(wx * 4.5, uv.y * 2.5 + t * 0.08)) * 3.5);
    float aurBoost = (0.14 * bSmooth + 0.22 * voice + 0.18 * trailWave + 0.10 * snap) * (0.55 + 0.65 * curtain);

    // Brighten the real photograph's aurora trails organically where sky luminance exists
    float photoAur = smoothstep(0.08, 0.42, luma) * skyMask;
    vec3 liveAurCol = mix(aur1, aur2, smoothstep(0.02, 0.42, uv.y));
    col += col * (aurBoost * 1.15 * photoAur) + liveAurCol * (photoAur * aurBoost * 0.42);

    // Subtle additive silky aurora ribbon gliding high across both screens during songs
    if (song > 0.01 && skyMask > 0.01) {
        float ribbonY = (side < 0.5 ? 0.18 : 0.16) + 0.055 * sin(wx * 5.2 + t * 0.18);
        float ribbonEnv = exp(-pow((uv.y - ribbonY) / 0.13, 2.0)) * skyMask;
        col += liveAurCol * ribbonEnv * curtain * (0.08 + 0.18 * bSmooth + 0.16 * trailWave + 0.14 * voice) * song;
    }

    // =========================================================================
    // 3. WATERFALL LUMINESCENCE & MIRROR LAKE AURORA REFLECTION
    // =========================================================================
    if (waterfallMask > 0.005) {
        // Real aerated white waterfalls catch soft album-aurora shimmer & gentle kick mist pulse
        float wfBright = smoothstep(0.18, 0.62, luma) * waterfallMask;
        col += mix(vec3(0.85, 0.92, 1.0), aur1, 0.45 * tint) * wfBright * (0.12 + 0.28 * low.x + 0.35 * kick);
    }
    if (waterMask > 0.005) {
        // Reflect live brightening sky aurora softly across the REAL calm lake surface
        float refGlow = (0.08 + 0.22 * bSmooth + 0.26 * trailWave + 0.20 * voice) * (0.5 + 0.5 * curtain);
        float lakeFade = side > 0.5 ? smoothstep(0.62, 0.45, uv.y) : 1.0;
        col += mix(aur1, aur2, 0.35) * waterMask * lakeFade * refGlow * (0.35 + 0.65 * song);
    }

    // =========================================================================
    // 4. SEAMLESS ORGANIC TRANSITION INTO LOWER PANEL (ZERO HARD CUT!)
    // =========================================================================
    vec3 panelBg = vec3(0.031, 0.043, 0.063); // matches #080b10
    float softCut = smoothstep(lineY - 95.0, lineY + 10.0, p.y);
    col = mix(col, panelBg, softCut);

    // Very gentle atmospheric cushion behind floating serif lyrics on acephos
    if (side > 0.5 && sung > 0.01) {
        float lx = smoothstep(1220.0, 1480.0, p.x) * smoothstep(3200.0, 2940.0, p.x);
        float ly = smoothstep(340.0, 460.0, p.y) * smoothstep(820.0, 700.0, p.y);
        col = mix(col, col * 0.68, sung * lx * ly);
    }

    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
