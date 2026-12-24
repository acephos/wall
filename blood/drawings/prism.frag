// White light comes down to the crystal between the walls, and leaves it as eight rays, one for each band.
in vec2 p;
in vec2 near_;
flat in vec4 lean;
flat in vec3 beamCol;
flat in vec4 rayAt[2];
flat in vec4 rayWide[2];
out vec4 fragColor;
uniform sampler2D soft, light;

float sdEquilateralTriangle(vec2 p, float r) {
    const float k = 1.7320508;
    p.x = abs(p.x) - r;
    p.y = p.y + r / k;
    if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
    p.x -= clamp(p.x, -2.0 * r, 0.0);
    return -length(p) * sign(p.y);
}

void main() {
    vec4 ground = texture(soft, near_), air = texture(light, near_);
    // Subtle optical bench millimeter reticle
    vec2 bench = abs(fract(p / 160.0 - 0.5) - 0.5) * (160.0 / dFdx(p.x));
    vec3 col = vec3(0.016, 0.018, 0.026) + ground.rgb + air.rgb + vec3(0.008, 0.011, 0.018) * (1.0 - min(min(bench.x, bench.y), 1.0));
    vec2 fp = p - PRISM;

    // The shaft, two lenses in it, and the mirror that turns it into the crystal
    float dx = abs(p.x - BEAM);
    if (dx < 111.0 && fp.y < 50.0) {
        col += beamCol * (smoothstep(10.0 + 7.0 * kick, 0.0, dx) * smoothstep(40.0, -30.0, fp.y) * 1.35);
        float lens = length(vec2(dx, (abs(p.y - 415.0) - 105.0) * 3.2));
        col += vec3(0.45, 0.78, 1.0) * (smoothstep(5.5, 0.0, abs(lens - 105.0)) * (0.55 + 0.55 * snap) + smoothstep(105.0, 95.0, lens) * 0.07);
        col += vec3(0.72, 0.88, 1.0) * smoothstep(6.0, 1.0, sdSegment(p, vec2(BEAM - 42.0, PRISM.y - 42.0), vec2(BEAM + 42.0, PRISM.y + 42.0))) * 0.95;
    }
    if (abs(fp.y) < 20.0) col += beamCol * (smoothstep(12.0 + 8.0 * kick, 0.0, length(vec2(p.x - clamp(p.x, BEAM, PRISM.x), fp.y))) * 1.2);

    // The rays themselves; the light around them is in the air already.
    if (fp.x > -20.0) {
        float ang = atan(fp.y, fp.x) - lean.z, part = parted(fp.x);
        for (int i = 0; i < 8; i++) {
            float da = abs(ang - rayAt[i / 4][i % 4] - (i < 4 ? -part : part)) / rayWide[i / 4][i % 4];
            if (da < 3.0) col += rayColor(i, sampleCoverTint(p)) * exp(-da * da) * 0.85 * shimmer(i, length(fp)) * smoothstep(-20.0, 120.0, fp.x) * strength(i, air.a);
        }
    }

    if (dot(fp, fp) < 66000.0) {
        vec2 pq = vec2(lean.x * fp.x + lean.y * fp.y, lean.x * fp.y - lean.y * fp.x);
        float dPrism = sdEquilateralTriangle(pq, 215.0);
        float inside = smoothstep(2.0, -4.0, dPrism);
        if (inside > 0.001) {
            vec3 glass = mix(vec3(0.08, 0.12, 0.20), vec3(0.26, 0.34, 0.48), smoothstep(0.0, 1.0, (pq.x + 180.0) / 360.0));
            // Internal white-to-rainbow dispersion gradient inside the crystal
            vec3 innerSpec = mix(vec3(0.95, 0.98, 1.0), spectrumColor(fract(0.5 + fp.y / 360.0)), smoothstep(-140.0, 140.0, fp.x));
            col = mix(col, glass + innerSpec * (0.28 + 0.35 * loud + 0.4 * kick), inside * 0.86);
        }
        col += vec3(0.82, 0.92, 1.0) * (smoothstep(7.0, 0.0, abs(dPrism)) * (0.85 + 0.5 * snap) + smoothstep(5.0, 0.0, abs(dPrism + 28.0)) * inside * 0.45);
    }

    col = mix(vec3(0.012, 0.014, 0.020), col, ground.a);
    fragColor = vec4(col + dither(gl_FragCoord.xy), 1.0) * qt_Opacity;
}
