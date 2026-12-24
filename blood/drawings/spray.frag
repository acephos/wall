in vec2 across;
flat in vec4 ink;
out vec4 fragColor;
void main() {
    float a = max(0.0, 1.0 - dot(across, across)) * ink.a;
    fragColor = vec4(ink.rgb * a, a * 0.35);
}
