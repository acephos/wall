in vec2 p;
in vec2 near_;
out vec4 fragColor;
uniform sampler2D soft, light, lie;

void main() {
    vec4 ground = texture(soft, near_);
    vec3 col = vec3(0.020, 0.016, 0.032) + ground.rgb + texture(light, near_).rgb;

    if (side < 0.5) {
        if (abs(p.x - 810.0) < 145.0 && p.y < 1300.0) {
            // The cord of the spine, and 14 translucent glass vertebrae along it. They stand 82 apart and are 33 high
            // with their rims, so only the nearest can be seen from here.
            float pulse = impulse(p.y);
            col += vec3(0.95, 0.92, 1.0) * smoothstep(9.0 + 5.0 * pulse, 0.5, abs(p.x - spineAt(p.y))) * 0.95 * smoothstep(1300.0, 1180.0, p.y);
            float n = clamp(floor((p.y - 59.0) / 82.0), 0.0, 13.0), y = 100.0 + n * 82.0;
            if (abs(p.y - y) < 17.0) {
                float b = band(int(n) % 8);
                float vr = length((p - vec2(810.0 + 22.0 * sin(y * 0.0045 + t * 0.55), y)) / vec2(58.0 + 26.0 * sin(n * 0.45) + 22.0 * b + 18.0 * pulse, 14.0));
                vec3 artTint = sampleCoverTint(p);
                col += mix(violetOf(artTint), cyanOf(artTint), n / 14.0) * (smoothstep(1.0, 0.72, vr) * (0.14 + 0.35 * b + 0.4 * pulse) + smoothstep(0.18, 0.0, abs(vr - 1.0)) * (0.55 + 0.65 * snap));
            }
        }
        float d = abs(p.y - 775.0);
        if (d < 10.0 && p.x > 760.0) {
            vec3 artTint = sampleCoverTint(p);
            col += mix(violetOf(artTint), cyanOf(artTint), 0.5) * smoothstep(10.0, 1.0, length(vec2(p.x - clamp(p.x, spineAt(p.y), GANGLION.x), d)));
        }
    } else {
        for (int i = 0; i < 6; i++) {
            ivec2 at = ivec2(int(gl_FragCoord.x), i);
            vec4 l = texelFetch(lie, at, 0);
            float d = abs(p.y - l.x);
            if (d < l.z) {
                float core = smoothstep(l.z, 0.4, d);
                col += branchOf(i, sampleCoverTint(p)) * core * (0.75 + 0.7 * l.y) + vec3(1.0, 0.97, 1.0) * core * l.y * 0.95;
            }
            l = texelFetch(lie, at + ivec2(0, 6), 0);
            if (abs(l.x) < l.z) col += WHITE * smoothstep(l.z, l.z * 0.3, length(vec2(l.x, p.y - l.y))) * l.w;
        }
    }
    vec2 g = p - GANGLION;
    if (dot(g, g) < 3700.0) col += WHITE * smoothstep(42.0 + 18.0 * kick, 12.0, length(g)) * 0.95;

    col = mix(vec3(0.016, 0.013, 0.025), col, ground.a);
    fragColor = vec4(col + dither(gl_FragCoord.xy), 1.0) * qt_Opacity;
}
