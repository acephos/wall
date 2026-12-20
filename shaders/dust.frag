#version 440
layout(location = 0) in vec2 v_f;
layout(location = 1) flat in vec3 v_color;
layout(location = 2) flat in float v_k;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float dustGain;
    float totalRows;
    vec2 off;
    vec2 size;
    vec4 grid;
};

void main() {
    float d2 = dot(v_f, v_f);
    // Additive premultiplied output (alpha = 0 adds cleanly over the opaque wall pass).
    fragColor = vec4(v_color * exp(-d2 * v_k), 0.0) * qt_Opacity;
}
