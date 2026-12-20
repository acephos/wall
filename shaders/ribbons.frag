#version 440
#extension GL_GOOGLE_include_directive : enable
#include "ribbons.glsl"
layout(location = 0) in vec4 at;
layout(location = 1) in vec3 front;
layout(location = 2) in vec3 back;
layout(location = 3) in vec4 glow;
layout(location = 0) out vec4 fragColor;

void main() {
    float d = abs(at.x) - at.y, u = at.z, n = at.x / max(at.y, 1.0);
    float edge = fwidth(at.x) * 0.75;
    float body = smoothstep(edge, -edge, d);
    float lean = at.w; // 1 flat to us, 0 on its edge, below 0 its back
    vec3 c = mix(back, front, smoothstep(-0.06, 0.06, lean));
    // Silk: round across, darker where it turns away, with a slow sheen along it
    float lum = (0.34 + 0.66 * abs(lean)) * (0.74 + 0.30 * cos(n * 1.35 + 0.55));
    float sheen = 0.5 + 0.5 * wsin(u * 0.0052 - t * 0.5 + glow.w * 0.9 + n * 0.5);
    lum += 0.20 * sheen * sheen * sheen * sheen + 0.42 * glow.y * (1.0 - 0.5 * n * n);
    c *= lum * mix(1.0, 0.58, (1.0 - glow.z) * song);
    c += (c * 1.4 + 0.22) * min(glow.x, 1.5);
    // The song's place: one bright edge over all eight
    float here = abs(u - head);
    c += song * vec3(1.0, 0.95, 0.86) * (smoothstep(5.0, 2.0, here) + 0.5 * exp(-here / 34.0) * glow.z);
    c += c * kick * 0.5;
    // Each throws a little shadow on the one before
    float shadow = 0.62 * exp(-max(d, 0.0) / 6.5) * smoothstep(18.0, 12.0, d);
    float fade = light * mix(smoothstep(1010.0, 640.0, u), 1.0, max(bend, slim));
    fragColor = vec4(c * body * fade, max(body, shadow) * smoothstep(0.0, 0.2, fade)) * qt_Opacity;
}
