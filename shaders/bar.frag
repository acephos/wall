#version 440
// The filled part of a song's progress bar, rounded at both ends.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float filled;
    float radius;
    vec2 size;
    vec4 color;
};

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 half_ = vec2(filled, size.y) * 0.5;
    float r = min(radius, min(half_.x, half_.y));
    vec2 q = abs(p - half_) - half_ + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    fragColor = color * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
