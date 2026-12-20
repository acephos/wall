#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Hyperrealistic Nordic / Alpine Night Scenery spanning BOTH monitors (3294 x 1920):
//   - Left edge of omace (x in [0, 620]): towering snow-streaked alpine glacier mountain
//   - Natural two-tier misty waterfall spilling from glacier notch (365, 470) -> plunge pool (440, 888)
//   - Open starry night sky + album-accented volumetric Aurora Australis with brightening note/beat trails
//   - Distant misty alpine mountain range + swaying conifer pine forests along both shorelines
//   - Silky, non-noisy glassy mirror river/lake extending seamlessly from omace across acephos
//     reflecting the live aurora, glacier, and swaying pines with smooth plunge ripples.

const float HORIZON = 868.0;
const vec2 PLUNGE = vec2(440.0, 888.0);

float ridgeFbm(vec2 p) {
    float v = 0.0, a = 0.55;
    mat2 m = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 4; i++) {
        float n = 1.0 - abs(vnoise(p) * 2.0 - 1.0);
        v += a * n * n;
        p = m * p * 2.04 + 13.7;
        a *= 0.48;
    }
    return v;
}

// Secondary harmonious aurora color derived from primary cover accent.
vec3 auroraSecondary(vec3 primary) {
    vec3 idleSec = vec3(0.46, 0.24, 0.92);
    // Gentle hue rotation of primary accent for rich two-tone aurora curtains
    vec3 rot = vec3(primary.b * 0.85 + primary.r * 0.25, primary.r * 0.45 + primary.g * 0.55, primary.g * 0.75 + primary.b * 0.45);
    return mix(idleSec, clamp(rot * 1.15, 0.0, 1.0), tint * 0.85);
}

// =========================================================================
// 1. STARRY NIGHT SKY + ALBUM-ACCENTED VOLUMETRIC AURORA (reused for water reflection!)
// =========================================================================
vec3 renderSkyAndAurora(vec2 sp, vec3 aur1, vec3 aur2, float detail) {
    float skyH = clamp(1.0 - sp.y / HORIZON, 0.0, 1.0);
    // Deep alpine midnight sky gradient with soft mist glow toward horizon
    vec3 zenith = vec3(0.010, 0.015, 0.032);
    vec3 midSky = mix(vec3(0.022, 0.036, 0.068), aur1 * 0.09 + vec3(0.014, 0.020, 0.036), 0.55);
    vec3 horSky = mix(vec3(0.042, 0.070, 0.112), aur1 * 0.20 + vec3(0.025, 0.035, 0.052), 0.65);
    vec3 sky = mix(horSky, mix(midSky, zenith, smoothstep(0.28, 0.95, skyH)), smoothstep(0.0, 0.65, skyH));

    // Crisp twinkling stars (skipped on low-detail water reflections for silky glassy smoothness)
    if (detail > 0.5 && sp.y < HORIZON) {
        vec2 sc = floor(sp * 0.085);
        vec2 sf = fract(sp * 0.085) - 0.5;
        float h = hash21(sc);
        if (h > 0.945) {
            vec2 offS = (vec2(hash21(sc + 7.1), hash21(sc + 19.3)) - 0.5) * 0.65;
            float d = length(sf - offS);
            float tw = 0.65 + 0.35 * sin(t * (1.8 + fract(h * 73.0) * 3.5) + h * 100.0);
            float star = smoothstep(0.14, 0.02, d) * tw * smoothstep(0.06, 0.35, skyH);
            sky += mix(vec3(0.82, 0.90, 1.0), vec3(1.0, 0.92, 0.80), fract(h * 19.0)) * star * 0.95;
        }
        // Finer secondary star dust
        vec2 sc2 = floor(sp * 0.17);
        float h2 = hash21(sc2 + 41.0);
        if (h2 > 0.968) {
            float d2 = length(fract(sp * 0.17) - 0.5);
            sky += vec3(0.75, 0.85, 1.0) * smoothstep(0.12, 0.02, d2) * 0.45 * smoothstep(0.1, 0.4, skyH);
        }
    }

    // 3 Sweeping Volumetric Aurora Curtains across both omace & acephos
    float wx = sp.x / 3294.0;
    vec3 aurora = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        // Smooth organic sweeping ribbon baseline across both monitors
        float baseY = (290.0 + fi * 135.0)
                    + sin(wx * (4.2 + fi * 1.4) + t * (0.11 + fi * 0.03) + fi * 2.1) * 92.0
                    + cos(wx * 8.5 - t * 0.08 + fi * 1.3) * 38.0;
        // Gentle vertical undulation with low-mid song energy (smooth, never choppy)
        int bi = clamp(int(floor(wx * 7.99)), 0, 7);
        float b = band(bi);
        float curtainH = (165.0 + 45.0 * fi) * (0.78 + 0.42 * loud + 0.35 * voice + 0.30 * b);
        float dy = baseY - sp.y; // > 0 means rising upward into the sky from the bright lower edge

        // Sharp luminous lower aurora edge fading softly upward into vertical silk curtains
        float lowerEdge = smoothstep(-28.0, 14.0, dy);
        float upperFade = exp(-max(dy, 0.0) / max(curtainH, 40.0));
        float verticalEnv = lowerEdge * upperFade;

        if (verticalEnv > 0.004) {
            // Vertical pleated light rays shimmering gracefully across the curtain
            float pleatX = sp.x * (0.011 + fi * 0.004) + sin(sp.y * 0.004 + t * 0.25) * 1.6;
            float rays = 0.48 + 0.52 * sin(pleatX - t * (0.45 + fi * 0.15) + vnoise(vec2(wx * 9.0 + t * 0.07, fi * 3.1)) * 4.0);
            float fineRays = 0.65 + 0.35 * sin(sp.x * 0.032 + t * 0.7 + fi);

            // Brightening note & beat trails gliding smoothly along the aurora ribbon!
            float trailBoost = 0.0;
            for (int w = 0; w < 3; w++) {
                float age = waves[w];
                if (age >= 0.0 && age < 2.8) {
                    float travelX = fract(0.12 + age * (0.34 + fi * 0.05) + float(w) * 0.15);
                    float dTrail = abs(wx - travelX);
                    trailBoost += exp(-pow(dTrail / 0.11, 2.0)) * smoothstep(2.8, 0.12, age) * (0.75 + 0.55 * kick);
                }
            }
            // Note-tone shimmer pockets driven by FFT bands across the sky width
            float toneGlow = 0.35 + 0.85 * b + 0.55 * voice + 0.45 * snap * fineRays + trailBoost;

            // Color shifts smoothly from vivid lower edge (aur1) to ethereal upper fringe (aur2)
            float heightFrac = clamp(dy / (curtainH * 1.4), 0.0, 1.0);
            vec3 cCurtain = mix(mix(aur1, vec3(0.95, 0.99, 1.0), 0.18 * (1.0 - heightFrac)), aur2, smoothstep(0.15, 0.88, heightFrac));
            aurora += cCurtain * verticalEnv * rays * fineRays * toneGlow * (0.46 - fi * 0.08);
        }
    }

    return sky + aurora;
}

// Distant alpine mountain ridge silhouette spanning both monitors across the horizon.
float distantMountainY(float x) {
    float wx = x / 3294.0;
    float h = 58.0 + 78.0 * sin(wx * 7.5 + 0.8) * sin(wx * 7.5 + 0.8);
    h += 54.0 * ridgeFbm(vec2(wx * 5.2, 1.3));
    h += 28.0 * ridgeFbm(vec2(wx * 13.5, 4.7));
    // Dip gently into a valley near the bezel/mid-acephos so the aurora & river breathe wide open
    float valley = 1.0 - 0.38 * exp(-pow((wx - 0.52) / 0.24, 2.0));
    return HORIZON - h * valley;
}

// Hero alpine glacier mountain anchored solidly on the LEFT EDGE of omace (x in [0, 620]).
// Features a natural stepped rock notch around x = 365, y = 470 where the waterfall emerges!
float heroMountainY(float x) {
    if (x > 650.0) return HORIZON + 80.0;
    // Steep alpine glacier silhouette rising to dramatic summit on left edge (x ~ 115, y ~ 205)
    float u = clamp(x / 620.0, 0.0, 1.0);
    float peak = 665.0 * exp(-pow((u - 0.16) / 0.34, 2.0));
    // Secondary shoulder shelf around x = 365 where the glacier stream emerges
    float shoulder = 395.0 * exp(-pow((u - 0.56) / 0.22, 2.0));
    float crag = 68.0 * ridgeFbm(vec2(u * 6.5, 2.4)) * (1.0 - u * 0.7);
    // Natural carved valley notch right at u = 0.59 (x ~ 365) for the waterfall spillway
    float notch = 62.0 * exp(-pow((u - 0.59) / 0.075, 2.0));
    float baseH = max(peak, shoulder) + crag - notch;
    // Smooth slope tapering cleanly into the water at x ~ 610
    float slopeFade = smoothstep(1.0, 0.78, u);
    return HORIZON + 24.0 - baseH * slopeFade;
}

// Organic swaying conifer pine forest mask along a given baseline `baseY`.
// Returns 1.0 inside dark swaying pine silhouette, 0.0 outside.
float pineForest(vec2 p, float baseY, float xMin, float xMax, float spacing, float maxH, float seedOff, float windAmp) {
    if (p.x < xMin - 40.0 || p.x > xMax + 40.0 || p.y > baseY + 18.0 || p.y < baseY - maxH - 25.0) return 0.0;
    float treeMask = 0.0;
    float baseCell = floor(p.x / spacing);
    // Check 3 neighboring tree cells so trees can overlap naturally & sway smoothly across cell bounds
    for (int d = -1; d <= 1; d++) {
        float cell = baseCell + float(d);
        float cx = (cell + 0.5) * spacing;
        if (cx < xMin || cx > xMax) continue;
        float r1 = hash21(vec2(cell, seedOff));
        float r2 = hash21(vec2(cell, seedOff + 31.7));
        if (r1 < 0.18) continue; // natural organic gaps in the forest
        cx += (r2 - 0.5) * spacing * 0.55;
        float h = maxH * (0.48 + 0.52 * r1);
        float hFromBase = baseY - p.y;
        if (hFromBase < -4.0 || hFromBase > h + 4.0) continue;

        float hn = clamp(hFromBase / h, 0.0, 1.0); // 0 at trunk root, 1 at needle tip
        // Silky continuous wind + music sway (pure smooth harmonics, ZERO choppy kick jumps!)
        float phase = t * (1.15 + 0.35 * r2) + cell * 1.7 + seedOff;
        float sway = (sin(phase) * 0.65 + sin(phase * 1.85 + 1.2) * 0.35) * windAmp * h;
        // Quadratic cantilever bend: root stays firmly planted, spire sways gracefully!
        float tx = (p.x - cx) - sway * hn * hn;

        // Tiered conifer pine bough silhouette (authentic jagged spruce tiers tapering to spire)
        float tier = fract(hn * (5.0 + floor(r2 * 3.0)));
        float boughW = h * (0.24 + 0.06 * r2) * (1.0 - hn * 0.88) * (0.58 + 0.48 * (1.0 - tier));
        float trunk = smoothstep(3.2, 1.0, abs(tx)) * step(hn, 0.22);
        float foliage = smoothstep(boughW + 1.8, boughW - 1.8, abs(tx)) * smoothstep(0.06, 0.14, hn);
        treeMask = max(treeMask, max(trunk, foliage));
    }
    return treeMask;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;

    // Vivid album-cover-accented Aurora palette (classic Nordic emerald & violet when idle)
    vec3 idleAur = vec3(0.16, 0.90, 0.68);
    vec3 aur1 = sampleCoverAccent(idleAur);
    vec3 alertCol = vec3(1.0, 0.20, 0.24);
    aur1 = mix(aur1, alertCol, alarm * 0.82);
    vec3 aur2 = auroraSecondary(aur1);

    // Smooth non-choppy wind sway amplitude responding gracefully to rolling song loudness & bass
    float windAmp = 0.042 + 0.088 * smoothstep(0.0, 1.0, loud * 1.15) + 0.032 * voice;

    // -------------------------------------------------------------------------
    // A. NIGHT SKY & AURORA ABOVE HORIZON
    // -------------------------------------------------------------------------
    vec3 col = renderSkyAndAurora(p, aur1, aur2, 1.0);

    // -------------------------------------------------------------------------
    // B. DISTANT ALPINE MOUNTAIN RANGE ALONG THE HORIZON (both omace & acephos)
    // -------------------------------------------------------------------------
    float farY = distantMountainY(p.x);
    if (p.y > farY - 4.0 && p.y < HORIZON + 20.0) {
        float mMask = smoothstep(farY - 2.0, farY + 3.0, p.y);
        float depthFog = smoothstep(farY, HORIZON + 12.0, p.y);
        vec3 farRock = mix(vec3(0.022, 0.032, 0.052), aur1 * 0.11 + vec3(0.018, 0.024, 0.038), 0.55);
        // Delicate moonlit & aurora rim glow along the distant peaks
        float rim = exp(-max(p.y - farY, 0.0) * 0.075) * (0.28 + 0.35 * loud);
        vec3 farCol = mix(farRock + aur1 * rim * 0.45, mix(vec3(0.032, 0.048, 0.074), aur1 * 0.16, 0.5), depthFog * 0.55);
        col = mix(col, farCol, mMask);
    }

    // -------------------------------------------------------------------------
    // C. HERO HYPERREALISTIC ALPINE GLACIER MOUNTAIN ON LEFT EDGE OF OMACE
    // -------------------------------------------------------------------------
    float heroY = heroMountainY(p.x);
    if (p.x < 660.0 && p.y > heroY - 4.0 && p.y < HORIZON + 45.0) {
        float hMask = smoothstep(heroY - 2.2, heroY + 2.5, p.y);
        // Compute 3D geological cliff facets & snow-covered ridges
        float eps = 5.0;
        float fC = ridgeFbm(p * 0.0085 + vec2(1.4, 0.6));
        float fX = ridgeFbm((p + vec2(eps, 0.0)) * 0.0085 + vec2(1.4, 0.6));
        float fY = ridgeFbm((p + vec2(0.0, eps)) * 0.0085 + vec2(1.4, 0.6));
        vec3 mN = normalize(vec3(-(fX - fC) * 4.5 + 0.35, -(fY - fC) * 3.8 - 0.25, 1.0));
        vec3 moonDir = normalize(vec3(0.58, -0.62, 0.52));
        float diff = clamp(dot(mN, moonDir), 0.0, 1.0);

        // Snow & glacial ice settle on higher, upward/moonlit facets; dark wet basalt in crags
        float alt = clamp((HORIZON - p.y) / 620.0, 0.0, 1.0);
        float snowLine = smoothstep(0.24, 0.72, alt + (fC - 0.45) * 0.42 + diff * 0.28);
        vec3 basalt = vec3(0.020, 0.026, 0.040) * (0.65 + 0.75 * diff);
        vec3 glacierSnow = mix(vec3(0.28, 0.38, 0.52), mix(vec3(0.58, 0.72, 0.86), aur1 * 0.75 + vec3(0.35), 0.52), diff);
        vec3 mCol = mix(basalt, glacierSnow, snowLine * 0.82);

        // Subtle aurora bounce lighting along the right-facing glacier slope
        mCol += aur1 * pow(max(0.0, dot(mN, normalize(vec3(0.85, -0.35, 0.38)))), 2.5) * (0.24 + 0.32 * loud);
        // Crisp silver-aurora rim along the silhouette crest
        float crestRim = exp(-max(p.y - heroY, 0.0) * 0.09);
        mCol += mix(vec3(0.75, 0.88, 1.0), aur1, 0.45) * crestRim * (0.42 + 0.32 * voice);
        // Atmospheric alpine mist near the mountain foot
        float baseMist = smoothstep(HORIZON - 150.0, HORIZON + 20.0, p.y);
        mCol = mix(mCol, mix(vec3(0.032, 0.048, 0.072), aur1 * 0.16, 0.45), baseMist * 0.48);

        col = mix(col, mCol, hMask);
    }

    // -------------------------------------------------------------------------
    // D. NATURAL TWO-TIER MISTY ALPINE WATERFALL (glacier notch -> PLUNGE)
    //    Spills naturally out of the rocky glacier cleft at (365, 470) -> (440, 888)
    // -------------------------------------------------------------------------
    if (p.x > 250.0 && p.x < 620.0 && p.y > 445.0 && p.y < 935.0) {
        float wDrop = clamp((p.y - 465.0) / (PLUNGE.y - 465.0), 0.0, 1.0);
        // Natural rocky cliff cascade: slight gentle step-out over a rock terrace at wDrop ~ 0.38
        float wfCenter = 368.0 + 72.0 * pow(wDrop, 1.35) + 8.0 * sin(wDrop * 5.0);
        // Narrows out of the rocky cleft, fans softly into misty white-water veil toward the plunge
        float wfHalfW = (24.0 + 44.0 * pow(wDrop, 0.85)) * (1.0 + 0.12 * low.x);
        float dx = abs(p.x - wfCenter);
        float wNoise = fbm3(vec2((p.x - wfCenter) * 0.055, p.y * 0.022 - t * (3.2 + 1.4 * loud)));
        float wNoise2 = fbm3(vec2((p.x - wfCenter) * 0.11, p.y * 0.045 - t * (5.2 + 1.8 * loud)));
        float edge = smoothstep(wfHalfW + 18.0 * wNoise, wfHalfW * 0.35, dx);
        float yEnv = smoothstep(462.0, 488.0, p.y) * smoothstep(PLUNGE.y + 22.0, PLUNGE.y - 16.0, p.y);
        float fallAlpha = edge * yEnv;

        if (fallAlpha > 0.002) {
            // Silky white-silver aerated mountain water catching live aurora luminescence
            float silk = 0.55 + 0.55 * wNoise + 0.35 * wNoise2;
            // Subtle rock-ledge spray burst mid-cliff at y ~ 625
            float ledgeSpray = exp(-pow((p.y - 625.0) / 34.0, 2.0)) * 0.45;
            // Smooth bass/kick luminescence flowing naturally down the waterfall
            float pulse = 0.0;
            for (int i = 0; i < 2; i++) {
                float age = waves[i];
                if (age >= 0.0 && age < 0.9) {
                    float py = 470.0 + age * 620.0;
                    pulse += exp(-pow((p.y - py) / 68.0, 2.0)) * smoothstep(0.9, 0.05, age);
                }
            }
            vec3 waterCol = mix(vec3(0.45, 0.62, 0.78), vec3(0.92, 0.97, 1.0), clamp(silk * 0.7 + ledgeSpray, 0.0, 1.0));
            waterCol = mix(waterCol, mix(aur1, vec3(1.0), 0.48), 0.42 + 0.25 * pulse);
            col = mix(col, waterCol * (0.78 + 0.32 * loud + 0.35 * pulse), fallAlpha * 0.88);
        }
    }

    // -------------------------------------------------------------------------
    // E. SWAYING CONIFER PINE FORESTS ALONG THE DISTANT SHORELINE (both monitors)
    // -------------------------------------------------------------------------
    float farPinesL = pineForest(p, HORIZON + 8.0, 0.0, 345.0, 34.0, 138.0, 1.7, windAmp);
    float farPinesMid = pineForest(p, HORIZON + 6.0, 565.0, 1080.0, 32.0, 118.0, 4.3, windAmp);
    float farPinesR = pineForest(p, HORIZON + 6.0, 1134.0, 3294.0, 36.0, 128.0, 9.1, windAmp);
    float shorePines = max(max(farPinesL, farPinesMid), farPinesR);
    if (shorePines > 0.001) {
        vec3 pineCol = mix(vec3(0.012, 0.018, 0.028), aur1 * 0.06 + vec3(0.008, 0.012, 0.020), 0.45);
        col = mix(col, pineCol, shorePines * 0.96);
    }

    // -------------------------------------------------------------------------
    // F. HYPERREALISTIC PERSPECTIVE-MAPPED ALPINE MIRROR LAKE (y > HORIZON)
    //    True 3D multi-directional Gerstner-inspired water surface normals +
    //    exact Fresnel reflection of the live aurora, stars, glacier & waterfall!
    // -------------------------------------------------------------------------
    float inLake = smoothstep(HORIZON - 3.0, HORIZON + 5.0, p.y);
    if (inLake > 0.001) {
        float depth = max(2.0, p.y - HORIZON);
        // True perspective projection onto the horizontal lake plane (Z = distance from camera)
        // Gives authentic horizontally-elongated wave facets near horizon & broad glassy swells up close!
        float zPersp = 260.0 / (depth + 18.0);
        vec2 wp = vec2((p.x - 1100.0) * (0.011 + 0.0045 * zPersp), zPersp * 3.4);

        // 5 coherent directional water swells (analytical wave slopes dH/dx, dH/dz -> ZERO grain!)
        vec2 slope = vec2(0.0);
        float swellSpeed = 1.0 + 0.45 * loud;
        // Wave 1: broad glassy lake swell rolling gently rightward
        float ph1 = dot(wp, vec2(1.4, 3.2)) - t * 1.35 * swellSpeed;
        slope += vec2(1.4, 3.2) * cos(ph1) * 0.028;
        // Wave 2: cross-breeze facet wave
        float ph2 = dot(wp, vec2(-2.1, 5.4)) - t * 1.85 * swellSpeed;
        slope += vec2(-2.1, 5.4) * cos(ph2) * 0.022;
        // Wave 3: finer perspective capillary wave (fades smoothly near horizon to avoid aliasing!)
        float nearMask = smoothstep(2.0, 95.0, depth);
        float ph3 = dot(wp, vec2(4.2, 9.8)) - t * 2.65 * swellSpeed;
        slope += vec2(4.2, 9.8) * cos(ph3) * 0.012 * nearMask;
        // Wave 4: counter-ripples modulated subtly by song mids/vocals
        float ph4 = dot(wp, vec2(-5.5, 12.6)) + t * 2.25;
        slope += vec2(-5.5, 12.6) * cos(ph4) * (0.007 + 0.008 * voice) * nearMask;

        // Smooth concentric radial plunge waves & kick swells expanding from PLUNGE = (440, 888)
        vec2 dp = p - PLUNGE;
        vec2 q = vec2(dp.x * 0.45, dp.y * 2.20);
        float r = max(length(q), 1.0);
        vec2 rDir = q / r;
        float atten = 1.0 / (1.0 + r * 0.0022);
        float cSpeed = 3.8 + 1.4 * loud;
        float plungeSlope = cos(r * 0.048 - t * cSpeed) * atten * (0.095 + 0.055 * loud);

        // Expanding song-beat concentric crests radiating gracefully across both monitors
        float beatSlope = 0.0;
        float beatCrest = 0.0;
        for (int i = 0; i < 3; i++) {
            float age = waves[i];
            if (age >= 0.0 && age < 3.6) {
                float rad = age * 490.0;
                float env = exp(-pow((r - rad) / (72.0 + age * 34.0), 2.0)) * smoothstep(3.6, 0.15, age);
                beatSlope += cos((r - rad) * 0.066) * env * (0.14 + 0.08 * kick);
                beatCrest += max(0.0, sin((r - rad) * 0.066)) * env * (0.65 + 0.55 * kick);
            }
        }
        slope += rDir * (plungeSlope + beatSlope);

        // Reconstruct true 3D water surface normal (Y up, Z toward viewer)
        vec3 N = normalize(vec3(-slope.x, 1.0, -slope.y * 0.65));
        // Grazing view vector across the alpine lake surface
        vec3 V = normalize(vec3(0.0, 0.24 + 0.34 * smoothstep(0.0, 320.0, depth), 0.92));
        float NoV = clamp(dot(N, V), 0.0, 1.0);
        // Physically accurate Schlick Fresnel for water (F0 = 0.02 -> ~0.95 at grazing horizon!)
        float fresnel = 0.02 + 0.98 * pow(1.0 - NoV, 4.2);

        // Distorted mirror reflection coordinate driven directly by 3D water normal
        float distAmt = smoothstep(0.0, 180.0, depth);
        vec2 refP = vec2(p.x + N.x * 165.0 * distAmt, HORIZON - depth * 1.15 + N.z * 95.0 * distAmt);
        vec3 reflSky = renderSkyAndAurora(vec2(refP.x, max(0.0, refP.y)), aur1, aur2, 0.0);

        // Reflect distant mountains & hero glacier silhouette into the water
        float refFarY = distantMountainY(refP.x);
        float refHeroY = heroMountainY(refP.x);
        float refLand = max(smoothstep(refFarY - 8.0, refFarY + 14.0, refP.y), smoothstep(refHeroY - 8.0, refHeroY + 14.0, refP.y));
        vec3 refCol = mix(reflSky * 0.92, vec3(0.010, 0.016, 0.026) + aur1 * 0.045, refLand * 0.72);

        // Shimmering vertical reflection of the waterfall column right below PLUNGE
        float wfRef = exp(-pow((p.x - PLUNGE.x + N.x * 80.0) / 52.0, 2.0)) * smoothstep(260.0, 0.0, depth);
        refCol += mix(vec3(0.72, 0.86, 0.98), aur1, 0.42) * wfRef * (0.38 + 0.28 * loud);

        // Specular moon & aurora light grazing across the tilted wave facets
        vec3 Lmoon = normalize(vec3(0.18, 0.26, -0.94));
        vec3 H = normalize(Lmoon + V);
        float specSharp = pow(max(0.0, dot(N, H)), 96.0);
        float specBroad = pow(max(0.0, dot(N, H)), 14.0);

        // Deep cold glacial water absorption + physical Fresnel mirror reflection + facet speculars
        vec3 deepWater = mix(vec3(0.007, 0.015, 0.026), aur1 * 0.065 + vec3(0.005, 0.010, 0.018), 0.55);
        vec3 water = mix(deepWater, refCol, clamp(fresnel * 1.15, 0.16, 0.94));
        water += mix(aur1, vec3(0.92, 0.97, 1.0), 0.45) * (specBroad * (0.24 + 0.28 * loud) + specSharp * (0.95 + 0.65 * snap + 0.45 * voice));
        water += mix(aur1, vec3(0.95, 0.99, 1.0), 0.35) * beatCrest * 0.28 * smoothstep(0.0, 28.0, depth);

        col = mix(col, water, inLake);
    }

    // -------------------------------------------------------------------------
    // G. SOFT VOLUMETRIC WATERFALL MIST AT PLUNGE POOL (440, 888)
    // -------------------------------------------------------------------------
    vec2 mp = p - PLUNGE;
    float dMist = length(mp * vec2(0.48, 1.15));
    float mistDrift = 0.65 + 0.35 * fbm3(mp * 0.012 - vec2(t * 0.35, -t * 0.45));
    float mistCloud = exp(-dMist * 0.0072) * mistDrift * (0.34 + 0.32 * loud + 0.38 * kick);
    float foamCore = exp(-length(mp * vec2(0.55, 1.85)) * 0.018) * (0.55 + 0.45 * low.x + 0.45 * kick);
    col += mix(vec3(0.75, 0.86, 0.96), aur1, 0.42) * mistCloud * 0.55;
    col += mix(vec3(0.92, 0.97, 1.0), aur1, 0.28) * foamCore * 0.72;

    // -------------------------------------------------------------------------
    // H. ORGANIC FOREGROUND SHORELINE & SWAYING EDGE PINES (eliminates any straight bottom cut!)
    //    Dark rocky foreground banks & pine silhouettes frame the edges and dissolve
    //    naturally into the dark lower panel around lineY = 1176!
    // -------------------------------------------------------------------------
    float bankY = lineY - 26.0
                - 68.0 * exp(-pow(p.x / 340.0, 2.0))                   // left rocky bank on omace
                - 58.0 * exp(-pow((p.x - 3294.0) / 480.0, 2.0))        // right wooded point on acephos
                - 24.0 * sin(p.x * 0.0045 + 1.1) * sin(p.x * 0.0045 + 1.1)
                - 14.0 * fbm3(vec2(p.x * 0.006, 2.2));
    // Soft organic foreground mist & dark shoreline transition into lower panel
    float fgBank = smoothstep(bankY - 14.0, bankY + 28.0, p.y);
    vec3 nightGround = vec3(0.010, 0.013, 0.019);
    col = mix(col, nightGround, fgBank);

    // Tall silhouetted foreground pines swaying gracefully on the left & right corners
    float fgPineL = pineForest(p, bankY + 42.0, -20.0, 240.0, 58.0, 260.0, 14.2, windAmp * 1.15);
    float fgPineR = pineForest(p, bankY + 48.0, 2860.0, 3320.0, 62.0, 250.0, 22.8, windAmp * 1.15);
    col = mix(col, vec3(0.007, 0.009, 0.014), max(fgPineL, fgPineR) * 0.98);

    // Soft readability cushion behind synced lyrics floating in the upper aurora sky on acephos
    float lowerPanel = smoothstep(lineY - 22.0, lineY + 48.0, p.y);
    col = mix(col, vec3(0.010, 0.012, 0.018), lowerPanel * 0.94);
    if (side > 0.5 && sung > 0.01) {
        float lx = smoothstep(1200.0, 1420.0, p.x) * smoothstep(3220.0, 3000.0, p.x);
        float ly = smoothstep(330.0, 440.0, p.y) * smoothstep(820.0, 720.0, p.y);
        col = mix(col, col * 0.52, sung * lx * ly);
    }

    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
