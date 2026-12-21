#version 440
// The cover: rounded, cropped to fill, with a fine rim. Around it its own light
// spills softly onto the scene, and swells and settles with the music.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;    // the cover
    vec2 uvScale;
    vec2 full;    // the cover and the room for its light around it
    float glow;   // how much light spills, 0 with no song
};

layout(binding = 1) uniform sampler2D src;

const vec3 INK = vec3(0.827, 0.796, 0.722);       // #d3cbb8
const vec3 BRIGHT = vec3(0.961, 0.937, 0.886);    // #f5efe2

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * full;
    vec2 q = abs(p) - (size * 0.5 - vec2(radius));
    float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float mask = clamp(0.5 - sd, 0.0, 1.0);
    float op = qt_Opacity;
    vec2 uv = (p / size) * uvScale + 0.5;

    // Outside: the cover's own colors, blurred, as light on the air around it
    float spill = glow > 0.0 ? glow * exp(-max(sd, 0.0) / 30.0) * smoothstep(0.0, 6.0, sd + 4.0) * (1.0 - mask) : 0.0;
    vec3 lightC = vec3(0.0);
    if (spill > 0.002) { // a wide blur of the cover's edge, from a ring of samples
        vec2 e = clamp(uv, 0.10, 0.90);
        for (int i = 0; i < 8; i++) { float an = float(i) * 0.785398; lightC += texture(src, e + vec2(cos(an), sin(an)) * 0.09).rgb; }
        lightC = (lightC + texture(src, e).rgb) / 9.0;
    }
    lightC = lightC * lightC * 2.1; // as light
    vec4 halo = vec4(lightC * spill, spill * 0.22) * op;
    if (mask <= 0.0) { fragColor = halo; return; }

    float rimMask = clamp(sd + 1.5, 0.0, 1.0) * mask;
    float aFb = mix(0.08, 0.16, rimMask) * mask * op;
    vec3 c = INK * aFb;
    float a = aFb;

    float aArt = op * mask;
    vec3 art = texture(src, uv).rgb * (1.0 + 0.10 * glow); // a breath of light on the picture too
    c = art * aArt + c * (1.0 - aArt);
    a = aArt + a * (1.0 - aArt);

    float aRim = (0.14 + 0.20 * glow) * rimMask * op;
    c = BRIGHT * aRim + c * (1.0 - aRim);
    a = aRim + a * (1.0 - aRim);

    fragColor = vec4(c, a) + halo * (1.0 - a);
}
