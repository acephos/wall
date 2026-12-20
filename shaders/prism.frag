#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

float sdEquilateralTriangle(vec2 p, float r) {
    const float k = 1.7320508;
    p.x = abs(p.x) - r;
    p.y = p.y + r / k;
    if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
    p.x -= clamp(p.x, -2.0 * r, 0.0);
    return -length(p) * sign(p.y);
}

vec3 spectrumColor(float u) {
    // Physical visible dispersion: deep red -> amber -> gold -> emerald -> cyan -> indigo -> violet
    vec3 c = 0.55 + 0.45 * cos(TAU * (u * 0.82 + vec3(0.00, 0.14, 0.34)));
    return pow(max(c, 0.0), vec3(1.15));
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 col = vec3(0.016, 0.018, 0.026) + sampleCoverGlow(p);
    vec3 artTint = sampleCoverTint(p);

    // Subtle optical bench millimeter reticle
    vec2 bench = abs(fract(p / 160.0 - 0.5) - 0.5) / fwidth(p / 160.0);
    float ret = 1.0 - min(min(bench.x, bench.y), 1.0);
    col += vec3(0.08, 0.11, 0.18) * ret * 0.10;

    // Prism center straddles the exact bezel gap between omace (1080) and acephos (1134)
    vec2 prismC = vec2(1070.0, 740.0);
    float prismTilt = 0.06 * sin(t * 0.45) + 0.14 * claps.x + 0.08 * drum.x;

    // --- 1. TALL MONITOR: Collimated vertical white laser shaft + optical lenses ---
    float beamX = 820.0;
    float inShaft = smoothstep(prismC.y + 40.0, prismC.y - 30.0, p.y);
    float dxBeam = abs(p.x - beamX);
    float beamCore = smoothstep(10.0 + 7.0 * kick, 0.0, dxBeam) * inShaft;
    float beamHalo = exp(-dxBeam * 0.018) * (0.28 + 0.42 * loud + 0.65 * kick) * inShaft;
    // Scanning laser pulse along shaft for active AI threads
    float scanY = mod(t * (260.0 + 280.0 * energy), prismC.y);
    float scanPulse = exp(-abs(p.y - scanY) * 0.016) * exp(-dxBeam * 0.012) * (0.25 + 0.85 * energy);
    vec3 beamCol = mix(vec3(0.95, 0.97, 1.0), vec3(1.0, 0.35, 0.28), alarm * 0.75);
    col += beamCol * (beamCore * 1.35 + beamHalo * 0.65 + scanPulse * 0.75);

    // Two floating optical condenser lenses along the vertical beam
    for (int i = 0; i < 2; i++) {
        vec2 lc = vec2(beamX, i == 0 ? 310.0 : 520.0);
        vec2 lq = (p - lc) * vec2(1.0, 3.2);
        float lr = length(lq);
        float lensRim = smoothstep(5.5, 0.0, abs(lr - 105.0));
        float lensBody = smoothstep(105.0, 95.0, lr);
        col += vec3(0.45, 0.78, 1.0) * (lensRim * (0.55 + 0.55 * snap) + lensBody * 0.07);
    }

    // Horizontal entry beam from shaft bend into the prism apex
    float dEntry = sdSegment(p, vec2(beamX, prismC.y), prismC);
    col += beamCol * (smoothstep(12.0 + 8.0 * kick, 0.0, dEntry) * 1.2 + exp(-dEntry * 0.022) * (0.35 + 0.5 * kick));
    // 45-degree mirror at (beamX, prismC.y)
    float dMir = sdSegment(p, vec2(beamX - 42.0, prismC.y - 42.0), vec2(beamX + 42.0, prismC.y + 42.0));
    col += vec3(0.72, 0.88, 1.0) * smoothstep(6.0, 1.0, dMir) * 0.95;

    // --- 2. WIDE MONITOR: 8-Band Refracted Spectral Dispersion Fan ---
    vec2 fp = p - prismC;
    if (fp.x > -40.0) {
        float dist = length(fp);
        float ang = atan(fp.y, fp.x) - prismTilt * 0.45;
        float spread = 0.46 + 0.16 * song + 0.12 * kick;
        float u = (ang / spread) * 0.5 + 0.5;

        // Continuous volumetric spectral fan + 8 discrete FFT-reactive rays
        vec3 fan = vec3(0.0);
        for (int i = 0; i < 8; i++) {
            float fi = (float(i) + 0.5) / 8.0;
            float rayAng = (fi - 0.5) * spread * 1.75;
            // Subtle singing arc parting around lyrics when sung > 0
            float lyricPart = sung * 0.09 * sign(fi - 0.5) * smoothstep(120.0, 900.0, fp.x);
            float da = abs(ang - (rayAng + lyricPart));
            float b = band(i);
            float width = 0.011 + 0.014 * b + 0.008 * kick;
            float rayCore = exp(-pow(da / width, 2.0));
            float rayMist = exp(-da * 14.0) * 0.28;
            // Travelling caustic shimmer along the ray
            float caustic = 0.78 + 0.22 * sin(dist * 0.018 - t * (3.2 + float(i) * 0.45) + float(i));
            // Kick shockwave flash riding out along the beam
            float pulse = 0.0;
            for (int w = 0; w < 2; w++) {
                if (waves[w] >= 0.0 && waves[w] < 1.8) {
                    pulse += exp(-abs(dist - waves[w] * 1450.0) * 0.008) * smoothstep(1.8, 0.1, waves[w]);
                }
            }
            vec3 rc = mix(spectrumColor(fi), spectrumColor(fi) * artTint * 1.25, 0.35 * tint);
            rc = mix(rc, vec3(1.0, 0.22, 0.16), alarm * 0.78);
            float env = smoothstep(-20.0, 120.0, fp.x) * (0.42 + 1.15 * b + 0.55 * voice + 0.75 * pulse);
            fan += rc * (rayCore * 0.85 + rayMist) * caustic * env;
        }
        // Subtle caustic interference floor across the wide screen
        float nCaustic = vnoise(vec2(dist * 0.004 - t * 0.35, ang * 9.0));
        float envFan = smoothstep(-20.0, 140.0, fp.x) * smoothstep(0.62, 0.15, abs(ang));
        col += fan + spectrumColor(clamp(u, 0.0, 1.0)) * nCaustic * envFan * (0.09 + 0.16 * snap);
    }

    // --- 3. BEZEL SEAM: Monumental Crystal Prism ---
    vec2 pq = rot2(prismTilt - 0.523598) * (p - prismC);
    float dPrism = sdEquilateralTriangle(pq, 215.0);
    float inside = smoothstep(2.0, -4.0, dPrism);
    float edge = smoothstep(7.0, 0.0, abs(dPrism));
    float innerFacet = smoothstep(5.0, 0.0, abs(dPrism + 28.0)) * inside;
    if (inside > 0.001) {
        vec3 glass = mix(vec3(0.08, 0.12, 0.20), vec3(0.26, 0.34, 0.48), smoothstep(0.0, 1.0, (pq.x + 180.0) / 360.0));
        // Internal white-to-rainbow dispersion gradient inside the crystal
        float disp = smoothstep(-140.0, 140.0, p.x - prismC.x);
        vec3 innerSpec = mix(vec3(0.95, 0.98, 1.0), spectrumColor(fract(0.5 + (p.y - prismC.y) / 360.0)), disp);
        col = mix(col, glass + innerSpec * (0.28 + 0.35 * loud + 0.4 * kick), inside * 0.86);
    }
    col += vec3(0.82, 0.92, 1.0) * (edge * (0.85 + 0.5 * snap) + innerFacet * 0.45);

    col = mix(vec3(0.012, 0.014, 0.020), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
