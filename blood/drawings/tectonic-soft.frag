in vec2 p;
layout(location = 0) out vec4 soft;
layout(location = 1) out vec4 light; // on the wide wall the glow of the rift, on the tall one the tint of the cover

void main() {
    soft = vec4(sampleCoverGlow(p), textVeil(p));
    vec3 artTint = sampleCoverTint(p);
    if (side > 0.5) {
        float x = riftAt(p.y);
        light = vec4(magmaOf(artTint) * (exp(-abs(p.x - x) * 0.022) * (0.45 + 0.85 * kick + 0.45 * loud) * smoothstep(1260.0, 1140.0, p.y)
            + exp(-sdSegment(p, vec2(x, 820.0), vec2(1260.0, 820.0)) * 0.025) * (0.55 + 0.9 * kick)), 1.0);
    } else light = vec4(artTint, 1.0);
}
