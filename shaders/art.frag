#version 440
// Direct rounded-corner cover art with PreserveAspectCrop UV, fallback tint,
// and 1px rim in a single pass, replacing two offscreen FBO layers + MultiEffect.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
    vec2 uvScale;
};

layout(binding = 1) uniform sampler2D src;

const vec3 INK = vec3(0.827, 0.796, 0.722);       // #d3cbb8
const vec3 BRIGHT = vec3(0.961, 0.937, 0.886);    // #f5efe2

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    vec2 q = abs(p) - (size * 0.5 - vec2(radius));
    float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float mask = clamp(0.5 - sd, 0.0, 1.0);
    if (mask <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec2 uv = (qt_TexCoord0 - 0.5) * uvScale + 0.5;
    float rimMask = clamp(sd + 1.5, 0.0, 1.0) * mask;
    float op = qt_Opacity;

    // Exact SRC_OVER equivalent of rim over clipped art over fallback rect.
    float aFb = mix(0.08, 0.16, rimMask) * mask * op;
    vec3 c = INK * aFb;
    float a = aFb;

    float aArt = op; // the picture itself ends in whole pixels, under its soft rim
    c = texture(src, uv).rgb * aArt + c * (1.0 - aArt);
    a = aArt + a * (1.0 - aArt);

    float aRim = 0.14 * rimMask * op;
    c = BRIGHT * aRim + c * (1.0 - aRim);
    a = aRim + a * (1.0 - aRim);

    fragColor = vec4(c, a);
}
