// The light between the two fingertips and its rays, and the glow around the threads: soft enough to be drawn for every fourth point.
in vec2 qt_TexCoord0;
flat in vec4 v_scales;
layout(location = 0) out vec4 none;
layout(location = 1) out vec4 light;

void main() {
    vec2 d = off - 8.0 + qt_TexCoord0 * (size + 16.0) - touch;
    float r = length(d), rays = noise(vec2(atan(d.y, d.x) * 4.0 + 10.0, t * 0.9));
    rays *= rays * rays;
    none = vec4(0.0);
    vec2 glow = vec2(0.0);
    if (abs(d.y) < 480.0) for (int i = 0; i < 7; i++) {
        vec4 l = thread(d.x, float(i));
        float w = d.y - l.x;
        w = (0.03 + 0.34 * l.z) / (1.0 + w * w / (1.0 + l.y * l.y) * 0.035) * l.w;
        glow += w * vec2(1.0, l.z);
    }
    light = vec4((vec3(1.0, 0.93, 0.78) * exp(-r * (1.0 / 34.0)) * 1.5 + vec3(1.0, 0.76, 0.38) * exp(-r * (1.0 / 120.0)) * (0.35 + 1.3 * rays)) * v_scales.x
        + vec3(1.0, 0.76, 0.38) * glow.x + vec3(0.0, 0.17, 0.40) * glow.y, exp(-r * (1.0 / 260.0)) * v_scales.w);
}
