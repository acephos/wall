#version 440
layout(location = 0) in vec2 across;
layout(location = 1) flat in vec4 ink;
layout(location = 0) out vec4 fragColor;
void main() {
    float a = max(0.0, 1.0 - dot(across, across)) * ink.a;
    fragColor = vec4(ink.rgb * a, a * 0.35);
}
