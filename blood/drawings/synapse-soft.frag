in vec2 p;
layout(location = 0) out vec4 soft;
layout(location = 1) out vec4 light;

void main() {
    soft = vec4(sampleCoverGlow(p), textVeil(p));
    vec3 artTint = sampleCoverTint(p), violet = violetOf(artTint), cyan = cyanOf(artTint);
    // The glow of the spine, of the trunk from it to the hub, and of the hub
    float x = spineAt(p.y);
    vec3 col = violet * exp(-abs(p.x - x) * 0.024) * (0.38 + 0.85 * impulse(p.y) + 0.45 * loud) * smoothstep(1300.0, 1180.0, p.y);
    col += mix(violet, cyan, 0.5) * exp(-sdSegment(p, vec2(x, 775.0), GANGLION) * 0.022) * (0.5 + 0.8 * voice + 0.7 * kick);
    col += mix(violet, vec3(0.96, 0.92, 1.0), 0.45) * exp(-length(p - GANGLION) * 0.009) * (0.65 + 1.15 * voice + 0.95 * kick + 0.4 * loud) * 0.75;
    if (side > 0.5) {
        float xNorm = clamp((p.x - GANGLION.x) / 2180.0, 0.0, 1.0);
        for (int i = 0; i < 6; i++) {
            float fi = float(i), b = band(i + 1);
            // Chats at work light up their branches, and a pulse glides along those.
            float agent = exp(-abs(xNorm - fract(t * (0.18 + fi * 0.05) + fi * 0.31)) * 12.0) * (0.25 + 0.75 * energy) * step(fi / 6.0, energy + 0.34);
            float glow = exp(-abs(p.y - axonY(xNorm, i)) * 0.045) * (0.22 + 0.55 * b + 0.95 * fired(xNorm, i) + 0.45 * agent) * 0.65;
            for (int n = 1; n <= 3; n++) {
                float nx = nodeAt(i, n);
                glow += exp(-length(p - vec2(GANGLION.x + nx * 2180.0, axonY(nx, i))) * 0.032) * (0.35 + 1.15 * nodeFire(nx, i) + 0.65 * snap * b);
            }
            col += branchOf(i, artTint) * glow;
        }
    }
    light = vec4(col, 1.0);
}
