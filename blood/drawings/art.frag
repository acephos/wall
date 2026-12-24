#version 300 es
// The cover: rounded, cropped to fill, with a fine rim. Around it its own light
// spills softly onto the scene, and swells and settles with the music.
precision highp float;
uniform sampler2D src;
uniform vec4 how;     // points to a unit, how round, how much light spills, how much of all this is there
uniform vec4 lid;     // the color under it, where nothing may show through
uniform vec4 fit;     // the cover's side in points, then what of the picture fills it, and into how many dots it is coarsened
in vec2 from;
out vec4 color;
const vec3 INK = vec3(0.827, 0.796, 0.722), BRIGHT = vec3(0.961, 0.937, 0.886);
void main() {
    float unit = how.x, radius = how.y, glow = how.z, op = how.w;
    vec2 q = abs(from) - fit.x * 0.5 + radius;
    float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius, mask = clamp(0.5 - sd, 0.0, 1.0);
    vec2 uv = from / fit.x * fit.yz + 0.5;
    if (fit.w > 0.0) uv = (floor(uv * fit.w) + 0.5) / fit.w;
    // Outside: the cover's own colors, blurred, as light on the air around it
    float far = sd / unit, spill = glow > 0.0 ? glow * exp(-max(far, 0.0) / 30.0) * (1.0 - smoothstep(16.0, 70.0, far)) * smoothstep(0.0, 6.0, far + 4.0) * (1.0 - mask) : 0.0;
    vec3 light = vec3(0.0);
    if (spill > 0.002) { // a wide blur of the cover's edge, from smaller ones of it, wider the farther out
        vec2 e = clamp(uv, 0.08, 0.92);
        float wide = 0.07 + 0.0012 * max(far, 0.0);
        for (int i = 0; i < 8; i++) { float an = float(i) * 0.785398; light += textureLod(src, clamp(e + vec2(cos(an), sin(an)) * wide, 0.03, 0.97), 4.6).rgb; }
        light = (light + textureLod(src, e, 4.6).rgb) / 9.0;
    }
    light = light * light * 2.1; // as light
    vec4 halo = vec4(light * spill, spill * 0.22) * op;
    if (mask <= 0.0) { color = halo; return; }
    float rim = clamp(sd + 1.5, 0.0, 1.0) * mask, a = mask * op;
    vec3 c = (fit.w > 0.0 ? textureLod(src, uv, log2(float(textureSize(src, 0).x) / fit.w) - 1.0) : texture(src, uv)).rgb * (1.0 + 0.10 * glow) * a;
    float edge = (0.14 + 0.20 * glow) * rim * op * step(fit.w, 0.0);
    c = BRIGHT * edge + c * (1.0 - edge);
    a = edge + a * (1.0 - edge);
    if (lid.w > 0.0) { c += lid.rgb * (mask - a); a = mask; }
    color = vec4(c, a) + halo * (1.0 - a);
}
