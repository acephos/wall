in vec2 v_f;
flat in vec3 v_color;
flat in float v_k;
out vec4 fragColor;

layout(std140) uniform buf {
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
