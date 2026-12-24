in vec4 v_thread;
out vec4 fragColor;
void main() {
    float w = smoothstep(2.3, 0.4, abs(v_thread.x)) * (0.26 + 0.25 * energy + 1.5 * v_thread.y) * v_thread.z * (1.0 - stops.z);
    fragColor = vec4(mix(vec3(1.0, 0.76, 0.38), vec3(1.0, 0.93, 0.78), v_thread.y) * w, 0.0) * qt_Opacity;
}
