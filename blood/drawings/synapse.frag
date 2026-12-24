
in vec2 qt_TexCoord0;
out vec4 fragColor;

// Y coordinate of one of 6 organic axon branches spanning acephos from the bezel ganglion.
float axonY(float xNorm, int idx) {
    float fi = float(idx);
    float spread = (fi - 2.5) * 165.0;
    float wave1 = sin(xNorm * (4.2 + fi * 0.65) - t * (0.45 + fi * 0.08) + fi * 1.3) * (38.0 + 28.0 * band(idx + 1));
    float wave2 = cos(xNorm * 8.5 + t * 0.9 + fi * 2.1) * (10.0 + 18.0 * drum[idx % 4]);
    float lyricGap = sung * 52.0 * sign(fi - 2.5) * smoothstep(0.08, 0.45, xNorm);
    return 775.0 + spread * smoothstep(0.0, 0.55, xNorm) + (wave1 + wave2) * smoothstep(0.0, 0.25, xNorm) + lyricGap;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 col = vec3(0.020, 0.016, 0.032) + sampleCoverGlow(p);
    vec3 artTint = sampleCoverTint(p);

    vec3 violet = mix(vec3(0.62, 0.36, 1.0), vec3(0.72, 0.45, 1.0) * artTint, 0.48 * tint);
    vec3 cyan = mix(vec3(0.24, 0.88, 0.98), vec3(0.35, 0.92, 1.0) * artTint, 0.42 * tint);
    vec3 magenta = mix(vec3(1.0, 0.30, 0.68), artTint, 0.45 * tint);
    vec3 alertCol = vec3(1.0, 0.16, 0.24);
    violet = mix(violet, alertCol, alarm * 0.82);
    cyan = mix(cyan, vec3(1.0, 0.42, 0.32), alarm * 0.8);

    // --- 1. TALL MONITOR: Translucent Crystalline Glass Spine ---
    float spineX = 810.0 + 22.0 * sin(p.y * 0.0045 + t * 0.55) + 14.0 * drum.x * sin(p.y * 0.009);
    float dCord = abs(p.x - spineX);
    float inSpine = smoothstep(1300.0, 1180.0, p.y);

    // Action potential travelling UP the spine on kicks
    float spinePulse = 0.0;
    for (int w = 0; w < 3; w++) {
        if (waves[w] >= 0.0 && waves[w] < 1.8) {
            float pulseY = 1220.0 - waves[w] * 920.0;
            spinePulse += exp(-abs(p.y - pulseY) * 0.0085) * smoothstep(1.8, 0.05, waves[w]);
        }
    }
    // Central neural cord
    col += violet * exp(-dCord * 0.024) * (0.38 + 0.85 * spinePulse + 0.45 * loud) * inSpine;
    col += vec3(0.95, 0.92, 1.0) * smoothstep(9.0 + 5.0 * spinePulse, 0.5, dCord) * 0.95 * inSpine;

    // 14 Sculpted translucent glass vertebrae along the spine
    // They stand 82 apart and are 33 high with their rims, so only the nearest can be seen from here
    int i = int(clamp(floor((p.y - 59.0) / 82.0), 0.0, 13.0));
    float vy = 100.0 + float(i) * 82.0;
    if (abs(p.y - vy) < 17.0) {
        float vx = 810.0 + 22.0 * sin(vy * 0.0045 + t * 0.55);
        float b = band(i % 8);
        float halfW = 58.0 + 26.0 * sin(float(i) * 0.45) + 22.0 * b + 18.0 * spinePulse;
        vec2 vq = (p - vec2(vx, vy)) / vec2(halfW, 14.0);
        float vr = length(vq);
        float rim = smoothstep(0.18, 0.0, abs(vr - 1.0));
        float body = smoothstep(1.0, 0.72, vr);
        vec3 vCol = mix(violet, cyan, float(i) / 14.0);
        col += vCol * (body * (0.14 + 0.35 * b + 0.4 * spinePulse) + rim * (0.55 + 0.65 * snap));
    }

    // --- 2. BEZEL SEAM: Central Ganglion Hub straddling omace + acephos ---
    vec2 ganglion = vec2(1095.0, 775.0);
    // Nerve trunk linking spine to bezel ganglion
    float dTrunk = sdSegment(p, vec2(spineX, 775.0), ganglion);
    col += mix(violet, cyan, 0.5) * (exp(-dTrunk * 0.022) * (0.5 + 0.8 * voice + 0.7 * kick) + smoothstep(10.0, 1.0, dTrunk));

    float dGang = length(p - ganglion);
    float gangPulse = 0.65 + 1.15 * voice + 0.95 * kick + 0.4 * loud;
    col += mix(violet, vec3(0.96, 0.92, 1.0), 0.45) * exp(-dGang * 0.009) * gangPulse * 0.75;
    col += vec3(1.0, 0.96, 1.0) * smoothstep(42.0 + 18.0 * kick, 12.0, dGang) * 0.95;

    // --- 3. WIDE MONITOR: 6 Branching Axons + Firing Synaptic Canopy ---
    if (p.x > 1107.0) {
        float xNorm = clamp((p.x - ganglion.x) / 2180.0, 0.0, 1.0);
        for (int i = 0; i < 6; i++) {
            float fi = float(i);
            float ay = axonY(xNorm, i);
            float da = abs(p.y - ay);
            float b = band(i + 1);
            // Active AI threads brighten their corresponding neural branches
            float threadLit = step(fi / 6.0, energy + 0.34);
            vec3 branchCol = mix(mix(violet, cyan, fi / 5.0), magenta, 0.35 * sin(fi * 1.4 + t * 0.2) + 0.25);
            branchCol = mix(branchCol, alertCol, alarm * 0.8);

            // Action potentials racing outward along this axon on kicks & claps
            float fire = 0.0;
            for (int w = 0; w < 3; w++) {
                if (waves[w] >= 0.0 && waves[w] < 2.2) {
                    float px = waves[w] * (0.78 + 0.14 * mod(fi, 3.0));
                    fire += exp(-abs(xNorm - px) * 14.0) * smoothstep(2.2, 0.08, waves[w]);
                }
            }
            // Ambient thread pulse gliding along active branches
            float agentPulse = exp(-abs(xNorm - fract(t * (0.18 + fi * 0.05) + fi * 0.31)) * 12.0) * (0.25 + 0.75 * energy) * threadLit;

            float core = smoothstep(3.6 + 2.5 * b + 3.0 * fire, 0.4, da);
            float halo = exp(-da * 0.045) * (0.22 + 0.55 * b + 0.95 * fire + 0.45 * agentPulse);
            col += branchCol * (core * (0.75 + 0.7 * fire) + halo * 0.65);
            col += vec3(1.0, 0.97, 1.0) * core * fire * 0.95;

            // Synaptic cluster nodes along each branch
            for (int n = 1; n <= 3; n++) {
                float nx = 0.22 * float(n) + 0.07 * sin(fi * 2.3 + float(n) * 1.7);
                vec2 nodePos = vec2(ganglion.x + nx * 2180.0, axonY(nx, i));
                float dn = length(p - nodePos);
                float nodeFire = 0.0;
                for (int w = 0; w < 2; w++) {
                    if (waves[w] >= 0.0 && waves[w] < 2.2) {
                        nodeFire += exp(-abs(nx - waves[w] * (0.78 + 0.14 * mod(fi, 3.0))) * 16.0);
                    }
                }
                float rNode = 10.0 + 8.0 * b + 12.0 * nodeFire;
                col += branchCol * exp(-dn * 0.032) * (0.35 + 1.15 * nodeFire + 0.65 * snap * b);
                col += vec3(1.0, 0.96, 1.0) * smoothstep(rNode, rNode * 0.3, dn) * (0.65 + 0.55 * nodeFire);
            }
        }
    }

    col = mix(vec3(0.016, 0.013, 0.025), col, textVeil(p));
    col += dither(gl_FragCoord.xy);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
