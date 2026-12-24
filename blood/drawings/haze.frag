#version 300 es
// The wall behind the ribbons: almost black, a breath of light on it from the
// lamp up to the left. While a song plays, its cover, far out of focus. All of
// that is so soft that it is drawn small, and only now and then (ground.frag
// puts it on the wall).
precision highp float;
uniform sampler2D cover;
uniform float t, fade;
in vec2 place;
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 corner; // the light the corner throws on the wall behind it with a drum
void main() {
    vec2 far = (place - vec2(420.0, 60.0)) / vec2(1500.0, 1150.0);
    vec3 c = vec3(0.036, 0.029, 0.029) + vec3(0.030, 0.026, 0.024) * exp(-dot(far, far) * 1.6);
    if (fade > 0.0) {
        float a = t * 6.2831853 / 90.0; // drifts slowly, by whole turns to the hour
        vec2 uv = 0.5 + (place / vec2(3294.0, 1920.0) - 0.5) * 0.80 + 0.045 * vec2(sin(a), cos(a * 2.0)), r = vec2(0.055, 0.094);
        vec3 b = (texture(cover, uv).rgb * 2.0 + texture(cover, uv + r).rgb + texture(cover, uv - r).rgb
            + texture(cover, uv + vec2(r.x, -r.y)).rgb + texture(cover, uv - vec2(r.x, -r.y)).rgb) / 6.0;
        float l = dot(b, vec3(0.3, 0.59, 0.11));
        b = max(vec3(0.0), l + (b - l) * 1.35);
        // However bright the cover is, its light stays low; darker toward the text below
        float most = 0.105 * mix(1.0, 0.55, smoothstep(700.0, 1250.0, place.y));
        c = mix(c, b * most / (0.22 + l) * smoothstep(0.0, 0.25, l + 0.08) + 0.016, fade);
    }
    color = vec4(c, 1.0);
    float d = length((place - vec2(880.0, 540.0)) / vec2(460.0, 470.0));
    d = max(0.0, 1.0 - d * d);
    corner = vec4(d * d * mix(vec3(0.20, 0.10, 0.06), textureLod(cover, vec2(0.5, 0.45), 0.0).rgb * 0.22 + 0.03, fade), 1.0);
}
