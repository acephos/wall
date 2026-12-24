in vec2 p;
flat in vec4 lean;
flat in vec3 beamCol;
flat in vec4 rayAt[2];
layout(location = 0) out vec4 soft;
layout(location = 1) out vec4 light; // and how bright the drum's flash is here

void main() {
    soft = vec4(sampleCoverGlow(p), textVeil(p));
    // The air around the shaft, a pulse that runs down it, and the air around the beam into the crystal
    float dx = abs(p.x - BEAM), d = sdSegment(p, vec2(BEAM, PRISM.y), PRISM);
    float halo = exp(-dx * 0.018) * (0.28 + 0.42 * loud + 0.65 * kick) * smoothstep(PRISM.y + 40.0, PRISM.y - 30.0, p.y);
    float scan = exp(-abs(p.y - mod(t * (260.0 + 280.0 * energy), PRISM.y)) * 0.016 - dx * 0.012) * (0.25 + 0.85 * energy);
    vec3 col = beamCol * (halo * 0.65 + scan * 0.75 + exp(-d * 0.022) * (0.35 + 0.5 * kick));
    float pulse = 0.0;
    vec2 fp = p - PRISM;
    if (fp.x > -40.0) {
        // The mist around the eight rays, and the unrest on the floor below them
        float dist = length(fp), ang = atan(fp.y, fp.x) - lean.z, part = parted(fp.x);
        for (int w = 0; w < 2; w++) if (waves[w] >= 0.0 && waves[w] < 1.8) pulse += exp(-abs(dist - waves[w] * 1450.0) * 0.008) * smoothstep(1.8, 0.1, waves[w]);
        vec3 artTint = sampleCoverTint(p), fan = vec3(0.0);
        for (int i = 0; i < 8; i++) fan += rayColor(i, artTint) * exp(-abs(ang - rayAt[i / 4][i % 4] - (i < 4 ? -part : part)) * 14.0) * 0.28 * shimmer(i, dist) * strength(i, pulse);
        float floor_ = vnoise(vec2(dist * 0.004 - t * 0.35, ang * 9.0)) * smoothstep(-20.0, 140.0, fp.x) * smoothstep(0.62, 0.15, abs(ang));
        col += fan * smoothstep(-20.0, 120.0, fp.x) + spectrumColor(clamp(ang / lean.w * 0.5 + 0.5, 0.0, 1.0)) * floor_ * (0.09 + 0.16 * snap);
    }
    light = vec4(col, pulse);
}
