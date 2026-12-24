in vec2 p;
flat in vec3 brass;
flat in vec3 goldHi;
layout(location = 0) out vec4 soft;
layout(location = 1) out vec4 light;

void main() {
    soft = vec4(sampleCoverGlow(p), textVeil(p));
    // The corona of the sun
    light = vec4(mix(brass, goldHi, 0.52) * exp(-length(p - vec2(2240.0, 650.0)) * 0.0085) * (0.48 + 0.68 * low.x + 0.82 * kick + 0.52 * voice), 1.0);
}
