#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

float ridgeHeight(float xNorm, float rowNorm, float timeScroll) {
    // Gaussian mountain envelope centered across acephos
    float center = exp(-pow((xNorm - 0.5) * 2.55, 2.0));
    float sidePeak = 0.45 * exp(-pow((xNorm - 0.22) * 4.5, 2.0)) + 0.45 * exp(-pow((xNorm - 0.78) * 4.5, 2.0));
    float env = center + sidePeak;

    float n1 = fbm3(vec2(xNorm * 6.5 - timeScroll * 0.42, rowNorm * 3.8 + timeScroll * 0.14));
    float n2 = vnoise(vec2(xNorm * 16.0 - timeScroll * 1.1, rowNorm * 9.0));

    int bi = int(clamp(floor(xNorm * 7.99), 0.0, 7.0));
    float b = band(bi);
    float quake = 0.0;
    for (int w = 0; w < 2; w++) {
        if (waves[w] >= 0.0 && waves[w] < 2.0) {
            float waveX = waves[w] * 0.65;
            quake += exp(-abs(xNorm - waveX) * 10.0) * smoothstep(2.0, 0.05, waves[w]);
        }
    }
    float h = (38.0 + 135.0 * n1 + 38.0 * n2 * (0.4 + snap)) * env;
    h *= 0.58 + 0.85 * b + 0.65 * kick * center + 0.55 * voice * exp(-pow((xNorm - 0.5) * 4.0, 2.0)) + 0.65 * quake;
    return h;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 col = vec3(0.025, 0.021, 0.023) + sampleCoverGlow(p);
    vec3 artTint = sampleCoverTint(p);

    vec3 magma = mix(vec3(1.0, 0.42, 0.16), vec3(1.0, 0.54, 0.28) * artTint, 0.42 * tint);
    vec3 amber = mix(vec3(1.0, 0.82, 0.48), artTint, 0.35 * tint);
    vec3 alertCol = vec3(1.0, 0.16, 0.18);
    magma = mix(magma, alertCol, alarm * 0.85);
    amber = mix(amber, vec3(1.0, 0.45, 0.42), alarm * 0.8);

    // Subtle seismic station graticule
    vec2 gr = abs(fract(p / 140.0 - 0.5) - 0.5) / fwidth(p / 140.0);
    float grid = 1.0 - min(min(gr.x, gr.y), 1.0);
    col += vec3(0.14, 0.09, 0.08) * grid * 0.12;

    // --- 1. TALL MONITOR: Vertical Tectonic Fault-Line / Live Seismograph Needle ---
    float riftBaseX = 815.0;
    float yNorm = clamp(p.y / 1220.0, 0.0, 1.0);
    float seg = sin(p.y * 0.028 - t * 6.5) * (16.0 + 72.0 * low.x + 85.0 * kick)
              + sin(p.y * 0.075 + t * 11.0) * (8.0 + 46.0 * low.z + 55.0 * voice)
              + (vnoise(vec2(p.y * 0.045, t * 4.5)) - 0.5) * (24.0 + 95.0 * snap);
    // Concentrate strongest tremor near mid-height where the fault tears across the seam
    float focus = 0.35 + 0.85 * exp(-pow((p.y - 780.0) / 360.0, 2.0));
    float riftX = riftBaseX + seg * focus * (0.28 + 0.72 * song + 0.4 * energy);
    float dRift = abs(p.x - riftX);
    float inRiftY = smoothstep(1260.0, 1140.0, p.y);
    col += magma * exp(-dRift * 0.022) * (0.45 + 0.85 * kick + 0.45 * loud) * inRiftY;
    col += amber * smoothstep(8.0 + 5.0 * kick, 0.5, dRift) * 1.15 * inRiftY;

    // Horizontal bridge tearing straight across the bezel seam into acephos
    float dBridge = sdSegment(p, vec2(riftX, 820.0), vec2(1260.0, 820.0));
    col += magma * exp(-dBridge * 0.025) * (0.55 + 0.9 * kick);
    col += amber * smoothstep(7.0 + 4.0 * kick, 0.5, dBridge) * 1.1;

    // --- 2. WIDE MONITOR: 18 Rolling 3D Topographic Ridges (painter-occluded) ---
    if (p.x > 1060.0 && p.y < lineY + 40.0) {
        float xNorm = clamp((p.x - 1150.0) / 2080.0, 0.0, 1.0);
        float edgeFade = smoothstep(0.0, 0.06, xNorm) * smoothstep(1.0, 0.94, xNorm);
        float timeScroll = t * (0.55 + 0.65 * song);

        // Evaluate 18 ridges from back (top) to front (bottom)
        vec3 terrain = col;
        for (int i = 0; i < 18; i++) {
            float fi = float(i) / 17.0;
            // Base horizon y of this ridge row
            float baseY = 470.0 + fi * 645.0;
            float h = ridgeHeight(xNorm, fi, timeScroll);
            float ridgeY = baseY - h;

            float dy = p.y - ridgeY;
            if (dy > -12.0) {
                // Dark volcanic body cleanly occludes everything behind this ridge
                float body = smoothstep(-2.0, 2.5, dy);
                vec3 slopeFill = mix(vec3(0.022, 0.018, 0.020), vec3(0.065, 0.032, 0.028), exp(-max(dy, 0.0) * 0.035) * fi);
                terrain = mix(terrain, slopeFill, body);

                // Luminous glowing ridge crest line
                float lineW = 2.6 + 1.6 * fi + 1.5 * kick;
                float crest = smoothstep(lineW, 0.0, abs(dy));
                float glow = exp(-abs(dy) * 0.09) * (0.22 + 0.55 * fi);
                float heat = clamp(h / 180.0, 0.0, 1.0);
                vec3 lineCol = mix(magma * 0.72, amber * 1.25, heat);
                // Treble lightning crackle on the highest peaks
                float spark = smoothstep(0.75, 0.98, vnoise(vec2(p.x * 0.04, t * 18.0 + float(i)))) * snap * heat;
                terrain += (lineCol * (crest * 1.15 + glow * 0.45) + vec3(1.0, 0.95, 0.85) * spark * crest * 1.4) * edgeFade;
            }
        }
        col = terrain;
    }

    col = mix(vec3(0.020, 0.017, 0.019), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
