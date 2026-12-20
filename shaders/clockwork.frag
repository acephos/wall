#version 440
#extension GL_GOOGLE_include_directive : enable
#include "stage.glsl"

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Signed distance to a precision milled gear with `teeth` cogs.
float gearMask(vec2 q, float rOuter, float rInner, float teeth, float angle) {
    float r = length(q);
    float a = atan(q.y, q.x) - angle;
    float tooth = smoothstep(-0.25, 0.25, sin(a * teeth)) * 16.0;
    float outer = r - (rOuter + tooth);
    float hole = rInner - r;
    float ring = max(outer, hole);
    // 6 spokes
    float spokeA = abs(sin(a * 3.0)) * r;
    float spokes = max(spokeA - 9.0, max(r - rOuter * 0.92, rInner * 0.42 - r));
    float hub = r - rInner * 0.48;
    return min(min(ring, spokes), hub);
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 col = vec3(0.028, 0.025, 0.024) + sampleCoverGlow(p);
    vec3 artTint = sampleCoverTint(p);

    vec3 brass = mix(vec3(0.86, 0.67, 0.34), vec3(0.95, 0.78, 0.48) * artTint, 0.45);
    vec3 goldHi = vec3(1.0, 0.92, 0.72);
    vec3 steel = vec3(0.56, 0.64, 0.76);
    vec3 alertCol = vec3(1.0, 0.24, 0.18);
    brass = mix(brass, mix(brass, alertCol, 0.65), alarm);

    // Subtle horological architectural grid
    vec2 g = abs(fract(p / 120.0 - 0.5) - 0.5) / fwidth(p / 120.0);
    float grid = 1.0 - min(min(g.x, g.y), 1.0);
    col += vec3(0.14, 0.11, 0.07) * grid * 0.12;

    // --- 1. TALL MONITOR: Pendulum shaft + Counterweights ---
    vec2 pivot = vec2(740.0, 140.0);
    float swingAmp = 0.20 + 0.18 * song + 0.16 * clamp(drum.x, -1.5, 1.5) + 0.12 * kick;
    float theta = sin(t * 1.570796) * swingAmp + 0.06 * claps.x;
    vec2 bob = pivot + vec2(sin(theta), cos(theta)) * 840.0;

    // Pendulum sweep arc tick marks
    float arcR = length(p - pivot);
    float arcA = atan(p.x - pivot.x, p.y - pivot.y);
    float arcBand = smoothstep(5.0, 0.0, abs(arcR - 840.0)) * smoothstep(0.45, 0.36, abs(arcA));
    float ticks = smoothstep(0.75, 0.95, cos(arcA * 48.0));
    col += brass * arcBand * (0.14 + 0.22 * ticks);

    // Pendulum rod
    float dRod = sdSegment(p, pivot, bob);
    float rod = smoothstep(7.0, 2.0, dRod);
    float rodSpec = smoothstep(2.5, 0.0, abs(dRod - 2.0));
    col = mix(col, brass * 0.72, rod * 0.92);
    col += goldHi * rodSpec * 0.45;

    // Pivot mount
    float dPiv = length(p - pivot);
    col += brass * smoothstep(28.0, 22.0, dPiv) * 0.85;
    col += goldHi * smoothstep(10.0, 4.0, dPiv) * 0.8;

    // Heavy milled brass pendulum bob
    float dBob = length(p - bob);
    float bobDisk = smoothstep(92.0, 86.0, dBob);
    if (bobDisk > 0.001) {
        vec2 n = (p - bob) / 90.0;
        float bevel = 0.55 + 0.45 * clamp(dot(normalize(vec3(n, 0.6)), normalize(vec3(-0.4, -0.6, 0.7))), 0.0, 1.0);
        float rings = 0.88 + 0.12 * cos(dBob * 0.45);
        col = mix(col, brass * bevel * rings, bobDisk);
    }
    // Glowing ruby/amber kick core inside the bob
    float coreGlow = exp(-dBob * 0.028) * (0.45 + 1.35 * kick + 0.55 * low.x);
    col += mix(vec3(1.0, 0.62, 0.18), alertCol, alarm) * coreGlow;
    col += goldHi * smoothstep(22.0, 6.0, dBob) * (0.4 + 0.8 * kick);

    // Vertical counterweight cables & brass weights (reflecting active AI threads)
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float cx = 918.0 + fi * 52.0;
        float wy = 280.0 + 520.0 * (0.5 + 0.36 * sin(t * (0.18 + fi * 0.07) + fi * 2.1)) - 140.0 * energy * (fi == 0.0 ? 1.0 : 0.6);
        float cable = smoothstep(2.2, 0.5, abs(p.x - cx)) * smoothstep(0.0, 40.0, p.y) * smoothstep(wy, wy - 4.0, p.y);
        col += brass * cable * 0.35;
        vec2 wd = abs(p - vec2(cx, wy)) - vec2(15.0, 38.0);
        float wMask = smoothstep(2.5, 0.0, max(wd.x, wd.y));
        float lit = step(fi / 3.0, energy + 0.05);
        col = mix(col, brass * (0.45 + 0.45 * lit + 0.3 * band(i + 1)), wMask * 0.9);
    }

    // --- 2. BEZEL SEAM: Giant Meshing Escapement Gear straddling omace + acephos ---
    vec2 seamG = vec2(1107.0, 770.0);
    float gearAng = t * 0.42 + 0.35 * drum.y + 0.18 * sin(t * 1.570796) * (0.2 + 0.8 * song);
    float dG1 = gearMask(p - seamG, 245.0, 178.0, 24.0, gearAng);
    float g1 = smoothstep(3.0, -1.5, dG1);
    float g1Rim = smoothstep(5.0, 0.0, abs(dG1));
    if (g1 > 0.001) {
        vec2 q = (p - seamG) / 260.0;
        float sheen = 0.55 + 0.45 * sin(atan(q.y, q.x) * 2.0 - 0.7);
        col = mix(col, brass * sheen * 0.88, g1 * 0.92);
    }
    col += goldHi * g1Rim * (0.35 + 0.75 * snap + 0.55 * kick);

    // Secondary pinion meshing onto acephos
    vec2 pinG = vec2(1475.0, 770.0);
    float dG2 = gearMask(p - pinG, 118.0, 76.0, 14.0, -gearAng * (24.0 / 14.0) + 0.22);
    float g2 = smoothstep(3.0, -1.5, dG2);
    col = mix(col, steel * 0.78, g2 * 0.88);
    col += vec3(0.85, 0.92, 1.0) * smoothstep(4.0, 0.0, abs(dG2)) * (0.25 + 0.6 * snap);

    // Escapement spark at gear mesh point on treble/snap
    float dMesh = length(p - vec2(1354.0, 770.0));
    col += vec3(1.0, 0.88, 0.55) * exp(-dMesh * 0.025) * (0.18 + 1.4 * snap + 0.6 * kick);

    // --- 3. WIDE MONITOR: Celestial Orrery ---
    vec2 sun = vec2(2230.0, 690.0);
    vec2 oq = p - sun;
    // Perspective squash for planetary disc
    vec2 oqTilt = vec2(oq.x, oq.y * 2.05);
    float rSun = length(oq);

    // Sun core + corona
    float sunGlow = exp(-rSun * 0.0085) * (0.55 + 0.75 * low.x + 0.9 * kick + 0.45 * voice);
    col += mix(brass, goldHi, 0.5) * sunGlow;
    col += goldHi * smoothstep(56.0 + 18.0 * kick, 40.0, rSun) * 0.95;

    // 5 Planetary Orbits driven by FFT bands
    float radii[5] = float[5](190.0, 320.0, 470.0, 645.0, 840.0);
    float speeds[5] = float[5](0.55, -0.34, 0.24, -0.16, 0.11);
    for (int i = 0; i < 5; i++) {
        float b = band(i + 1);
        float R = radii[i] + 22.0 * b + 16.0 * kick * (i == 0 ? 1.0 : 0.4);
        float er = length(oqTilt);
        float track = smoothstep(4.0, 0.0, abs(er - R));
        vec3 trackCol = mix(brass, steel, float(i) * 0.22);
        col += trackCol * track * (0.28 + 0.55 * b + 0.3 * voice);

        float ang = t * speeds[i] + float(i) * 1.45 + 0.4 * drum[i % 4];
        vec2 planetPos = sun + vec2(cos(ang) * R, sin(ang) * R / 2.05);
        float pr = 14.0 + float(i == 2) * 8.0 + 10.0 * b;
        float dp = length(p - planetPos);
        vec3 pCol = mix(mix(goldHi, vec3(0.45, 0.78, 1.0), float(i) / 4.0), artTint, 0.4 * tint);
        col += pCol * exp(-dp * 0.045) * (0.45 + 1.1 * b);
        col = mix(col, pCol * 1.15, smoothstep(pr, pr - 3.5, dp));
    }

    // Cross-monitor news / kick shockwave ripple
    for (int i = 0; i < 4; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 2.2) {
            float rad = age * 1150.0;
            float ring = smoothstep(22.0, 0.0, abs(length(p - seamG) - rad)) * smoothstep(2.2, 0.2, age);
            col += brass * ring * 0.28;
        }
    }

    // Apply lower panel & lyric clarity veil + film grain
    col = mix(vec3(0.022, 0.020, 0.019), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
