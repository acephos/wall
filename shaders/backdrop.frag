#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 off;
    vec2 size;
    float fade;
    float t;
    float warm; // how loud the song has been
};
layout(binding = 1) uniform sampler2D cover;

void main() {
    vec2 p = off + qt_TexCoord0 * size, uv = p / vec2(3294.0, 1920.0);
    // Drifts slowly, by whole turns to the hour
    float a = t * 6.2831853 / 90.0;
    uv = 0.5 + (uv - 0.5) * 0.80 + 0.045 * vec2(sin(a), cos(a * 2.0));
    vec2 r = vec2(0.055, 0.094);
    vec3 c = (texture(cover, uv).rgb * 2.0 + texture(cover, uv + r).rgb + texture(cover, uv - r).rgb
        + texture(cover, uv + vec2(r.x, -r.y)).rgb + texture(cover, uv - vec2(r.x, -r.y)).rgb) / 6.0;
    float l = dot(c, vec3(0.3, 0.59, 0.11));
    c = max(vec3(0.0), l + (c - l) * 1.35);
    // However bright the cover is, its light stays low; darker toward the text below
    float most = (0.105 + 0.03 * warm) * mix(1.0, 0.55, smoothstep(700.0, 1250.0, p.y));
    c *= most / (0.22 + l) * smoothstep(0.0, 0.25, l + 0.08);
    float grain = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
    fragColor = vec4(mix(vec3(0.039, 0.031, 0.031), c + 0.016, fade) + grain / 255.0, 1.0);
}
