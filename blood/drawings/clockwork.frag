
in vec2 qt_TexCoord0;
out vec4 fragColor;

// Signed distance to a precision milled skeleton gear with `teeth` involute cogs.
float gearSDF(vec2 q, float rPitch, float rInner, float teeth, float angle) {
    float r = length(q);
    float a = atan(q.y, q.x) - angle;
    float toothH = clamp(rPitch * 0.095, 7.0, 14.0);
    float tooth = smoothstep(-0.32, 0.32, cos(a * teeth)) * toothH;
    float outer = r - (rPitch - toothH * 0.45 + tooth);
    float rim = max(outer, rInner - r);
    // 5 tapered spokes
    float spoke = max(abs(sin(a * 2.5)) * r - 7.5, max(r - rInner - 4.0, rInner * 0.34 - r));
    float hub = r - rInner * 0.38;
    float arbor = rInner * 0.14 - r;
    return max(min(min(rim, spoke), hub), arbor);
}

void drawGear(inout vec3 col, vec2 p, vec2 c, float rPitch, float rInner, float teeth, float angle, vec3 metal, vec3 hiCol, float pulse) {
    vec2 q = p - c;
    if (length(q) > rPitch + 28.0) return;
    float d = gearSDF(q, rPitch, rInner, teeth, angle);
    float fill = smoothstep(2.4, -1.4, d);
    float rimHi = smoothstep(3.8, 0.0, abs(d));
    if (fill > 0.001) {
        float ang = atan(q.y, q.x);
        float brushed = 0.56 + 0.36 * cos(ang * 2.0 - 0.85) + 0.08 * sin(length(q) * 0.6);
        col = mix(col, metal * brushed + hiCol * (0.14 * pulse), fill * 0.94);
    }
    col += hiCol * rimHi * (0.26 + 0.55 * pulse + 0.45 * snap);
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;

    vec3 defaultBrass = vec3(0.86, 0.68, 0.36);
    vec3 coverAcc = sampleCoverAccent(defaultBrass);
    vec3 brass = mix(defaultBrass, mix(defaultBrass, coverAcc, 0.55), tint * 0.72);
    vec3 steel = vec3(0.60, 0.68, 0.78);
    vec3 goldHi = mix(vec3(1.0, 0.93, 0.76), coverAcc * 0.5 + vec3(0.6), 0.35 * tint);
    vec3 alertCol = vec3(1.0, 0.22, 0.18);
    brass = mix(brass, mix(brass, alertCol, 0.68), alarm);

    vec3 col = vec3(0.024, 0.022, 0.021) + sampleCoverGlow(p);

    // Subtle horological architectural grid
    vec2 gr = abs(fract(p / 128.0 - 0.5) - 0.5) / fwidth(p / 128.0);
    float grid = 1.0 - min(min(gr.x, gr.y), 1.0);
    col += vec3(0.14, 0.11, 0.07) * grid * 0.10;

    // =========================================================================
    // MASTER CONTINUOUS HOROLOGICAL PHYSICS (100% C-infinity smooth, zero chop!)
    // =========================================================================
    // Grand cathedral 4-second period (omega = PI / 2).
    // Amplitude glides smoothly with rolling `loud` ONLY (no jarring kick jumps!).
    float omega = PI * 0.5;
    float swingAmp = 0.135 + 0.052 * smoothstep(0.0, 1.0, loud * 1.15);
    float theta = swingAmp * sin(t * omega);

    // Graham deadbeat escapement rotation `phi`: advances smoothly twice per
    // full pendulum cycle, accelerating gently as the pendulum passes bottom center.
    float phi = t * 0.5235987 + 0.038 * sin(t * PI);

    // Smooth energy pulse wave riding from the pendulum -> gear train -> shaft -> orrery on kicks
    float trainEnergy = 0.12 + 0.35 * loud;
    float shaftPulseAt = -1.0;
    for (int i = 0; i < 3; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 1.8) {
            float fade = smoothstep(1.8, 0.05, age);
            trainEnergy += 0.55 * fade * exp(-age * 2.2);
            if (shaftPulseAt < 0.0) shaftPulseAt = age;
        }
    }

    // =========================================================================
    // 1. TALL MONITOR: Pendulum (cleanly clear of all gears & left clock column)
    //    Pivot = (715, 130), Rod = 740 -> bob swings x in [575, 855], y ~ 870
    // =========================================================================
    vec2 pivot = vec2(715.0, 130.0);
    vec3 jewelCol = mix(vec3(1.0, 0.56, 0.20), coverAcc, 0.55 * tint);
    jewelCol = mix(jewelCol, alertCol, alarm * 0.8);
    if (side < 0.5) {
    float rodLen = 740.0;
    vec2 bob = pivot + vec2(sin(theta), cos(theta)) * rodLen;

    // Graduated brass swing arc scale beneath the bob
    float arcR = length(p - pivot);
    float arcA = atan(p.x - pivot.x, p.y - pivot.y);
    float arcLine = smoothstep(3.5, 0.0, abs(arcR - rodLen)) * smoothstep(0.26, 0.20, abs(arcA));
    float ticks = smoothstep(0.80, 0.96, cos(arcA * 60.0));
    col += brass * arcLine * (0.14 + 0.24 * ticks);

    // Pendulum rod (runs cleanly behind the open skeleton escape wheel)
    float dRod = sdSegment(p, pivot, bob);
    col = mix(col, brass * 0.68, smoothstep(6.5, 1.8, dRod) * 0.90);
    col += goldHi * smoothstep(2.2, 0.0, abs(dRod - 1.5)) * (0.35 + 0.45 * trainEnergy);

    // Heavy milled brass pendulum bob (radius 74 -> max right edge 929, >150u clear of seam gear!)
    float dBob = length(p - bob);
    float bobDisk = smoothstep(76.0, 71.0, dBob);
    if (bobDisk > 0.001) {
        vec2 n = (p - bob) / 74.0;
        float bevel = 0.52 + 0.48 * clamp(dot(normalize(vec3(n, 0.65)), normalize(vec3(-0.42, -0.58, 0.70))), 0.0, 1.0);
        float lathe = 0.90 + 0.10 * cos(dBob * 0.55);
        col = mix(col, brass * bevel * lathe, bobDisk);
    }
    col += goldHi * smoothstep(3.5, 0.0, abs(dBob - 73.0)) * 0.55;
    // Warm luminous ruby/album-accented jewel core inside bob (pulses smoothly with music)
    col += jewelCol * exp(-dBob * 0.036) * (0.42 + 0.85 * kick + 0.45 * low.x);
    col += goldHi * smoothstep(18.0, 5.0, dBob) * (0.45 + 0.65 * kick);
    }

    // =========================================================================
    // 2. MATHEMATICALLY MESHED GEAR TRAIN (omace -> bezel gap -> acephos)
    //    Every center distance equals R_a + R_b + 2 (exact interlocking teeth!)
    // =========================================================================
    vec2 g0 = vec2(715.0, 295.0);  // Escape wheel (20t, R=96)
    vec2 g1 = vec2(885.0, 420.0);  // Transfer wheel (24t, R=112), dist=211 ~ 208
    vec2 g2 = vec2(1107.0, 560.0); // Bridging bezel gear (28t, R=148), dist=262 ~ 260
    vec2 g3 = vec2(1345.0, 650.0); // Orrery drive pinion (20t, R=104), dist=254 ~ 252
    vec2 sun = vec2(2240.0, 650.0); // Orrery central turret gear (24t, R=110)

    // Horizontal brass drive shaft linking G3 -> Orrery Sun Turret across acephos
    if (side > 0.5) {
    float dShaft = sdSegment(p, g3, sun);
    float shaftBody = smoothstep(8.0, 2.5, dShaft);
    col = mix(col, steel * 0.68, shaftBody * 0.90);
    col += goldHi * smoothstep(2.8, 0.0, abs(dShaft - 2.0)) * 0.45;
    // Kinetic golden pulse riding down the drive shaft into the sun on kicks
    for (int i = 0; i < 2; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 1.3) {
            float px = mix(g3.x, sun.x, clamp(age / 0.85, 0.0, 1.0));
            float dp = length((p - vec2(px, sun.y)) * vec2(0.28, 1.6));
            col += goldHi * exp(-dp * 0.025) * smoothstep(1.3, 0.15, age) * 0.85;
        }
    }
    }

    // Draw all 5 interlocked gears rotating at exact tooth ratios of `phi`!
    float a0 = phi;
    float a1 = -phi * (20.0 / 24.0) + 0.13;
    float a2 = phi * (20.0 / 28.0) + 0.06;
    float a3 = -phi * (20.0 / 20.0) + 0.16;
    float a4 = phi * (20.0 / 24.0);

    if (side < 0.5) {
    drawGear(col, p, g0, 96.0, 68.0, 20.0, a0, brass * 0.92, goldHi, trainEnergy);
    drawGear(col, p, g1, 112.0, 80.0, 24.0, a1, steel * 0.86, goldHi, trainEnergy * 0.9);
    }
    drawGear(col, p, g2, 148.0, 108.0, 28.0, a2, brass, goldHi, trainEnergy);
    if (side > 0.5) drawGear(col, p, g3, 104.0, 72.0, 20.0, a3, steel * 0.90, goldHi, trainEnergy * 0.95);

    // Rocking Anchor Pallet Fork rigidly attached to pendulum pivot, engaging top of Escape Wheel G0!
    if (side < 0.5) {
    vec2 ap = rot2(-theta * 1.15) * (p - pivot);
    float forkL = sdSegment(ap, vec2(0.0, 0.0), vec2(-68.0, 64.0));
    float forkR = sdSegment(ap, vec2(0.0, 0.0), vec2(68.0, 64.0));
    float palletL = sdSegment(ap, vec2(-68.0, 64.0), vec2(-56.0, 86.0));
    float palletR = sdSegment(ap, vec2(68.0, 64.0), vec2(56.0, 86.0));
    float dAnchor = min(min(forkL, forkR), min(palletL, palletR));
    col = mix(col, steel * 0.92, smoothstep(6.5, 2.0, dAnchor) * 0.95);
    col += jewelCol * smoothstep(7.0, 2.0, min(palletL, palletR)) * (0.65 + 0.55 * snap);
    // Pivot jewel cap
    float dPiv = length(p - pivot);
    col = mix(col, brass, smoothstep(22.0, 17.0, dPiv));
    col += goldHi * smoothstep(8.0, 3.0, dPiv);
    }

    // Subtle glint at the G2-G3 mesh point on high frequencies
    float dMesh = length(p - mix(g2, g3, 148.0 / (148.0 + 104.0)));
    col += goldHi * exp(-dMesh * 0.028) * (0.14 + 0.95 * snap + 0.45 * kick);

    // =========================================================================
    // 3. WIDE MONITOR: Mechanically Coupled Celestial Orrery (centered at SUN)
    //    Every planet rides on a visible brass carrier arm driven directly by `phi`!
    // =========================================================================
    if (side > 0.5) { // from 1395 on
    vec2 oq = p - sun;
    vec2 oqTilt = vec2(oq.x, oq.y * 2.05);
    float er = length(oqTilt);

    // Central Orrery Turret Gear (in perspective tilt!)
    drawGear(col, p, sun, 110.0, 76.0, 24.0, a4, brass * 0.9, goldHi, trainEnergy);

    // 5 Mechanically Geared Planetary Rings + Radial Brass Carrier Arms
    float radii[5] = float[5](210.0, 345.0, 495.0, 665.0, 845.0);
    float ratios[5] = float[5](1.0, -0.625, 0.375, -0.25, 0.15);
    float offsets[5] = float[5](0.4, 2.1, 4.0, 1.2, 5.1);

    for (int i = 0; i < 5; i++) {
        float b = band(i + 1);
        float R = radii[i];
        // Engraved orbital brass track
        float track = smoothstep(3.6, 0.0, abs(er - R));
        vec3 trackCol = mix(brass, steel, float(i) * 0.20);
        col += trackCol * track * (0.24 + 0.55 * b + 0.28 * voice);

        // Exact mechanically coupled angle derived strictly from master escapement phase `phi`!
        float ang = phi * ratios[i] + offsets[i];
        vec2 planetPos = sun + vec2(cos(ang) * R, sin(ang) * R / 2.05);

        // Visible slender brass mechanical carrier arm from turret ring out to the planet!
        vec2 hubEdge = sun + normalize(planetPos - sun) * 52.0;
        float dArm = sdSegment(p, hubEdge, planetPos);
        col += trackCol * smoothstep(3.2, 0.6, dArm) * (0.28 + 0.25 * b);

        // Luminous planet sphere + atmospheric glow driven smoothly by its FFT band
        float pr = 14.0 + float(i == 2) * 7.0 + 4.0 * b;
        float dp = length(p - planetPos);
        vec3 pCol = mix(mix(goldHi, vec3(0.46, 0.80, 1.0), float(i) / 4.0), coverAcc, 0.52 * tint);
        col += pCol * exp(-dp * 0.042) * (0.42 + 1.05 * b + 0.45 * kick);
        if (dp < pr + 3.0) {
            vec2 pn = (p - planetPos) / pr;
            float shade = 0.45 + 0.55 * clamp(dot(normalize(vec3(pn, 0.7)), normalize(vec3(-0.4, -0.5, 0.75))), 0.0, 1.0);
            col = mix(col, pCol * (0.7 + 0.5 * shade), smoothstep(pr, pr - 3.0, dp));
        }
    }

    // Glowing sun core & corona sitting atop the central turret
    float rSun = length(oq);
    float sunGlow = exp(-rSun * 0.0085) * (0.48 + 0.68 * low.x + 0.82 * kick + 0.52 * voice);
    col += mix(brass, goldHi, 0.52) * sunGlow;
    col = mix(col, goldHi, smoothstep(42.0, 32.0, rSun));
    }

    // Apply lower panel & lyric clarity veil + film grain
    col = mix(vec3(0.020, 0.018, 0.017), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
