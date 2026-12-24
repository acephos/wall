in vec2 p;
in vec2 near_;
out vec4 fragColor;
uniform sampler2D soft, light, lie;

void main() {
    vec4 ground = texture(soft, near_);
    vec3 air = texture(light, near_).rgb;
    // Subtle seismic station graticule
    vec2 gr = abs(fract(p / 140.0 - 0.5) - 0.5) * (140.0 / dFdx(p.x));
    vec3 col = vec3(0.025, 0.021, 0.023) + ground.rgb + vec3(0.0168, 0.0108, 0.0096) * (1.0 - min(min(gr.x, gr.y), 1.0));

    if (side < 0.5) {
        if (p.y < 1260.0) {
            float x = texelFetch(lie, ivec2(int(gl_FragCoord.y), 0), 0).x, d = abs(p.x - x), glow = 0.0, bright = 0.0;
            float there = smoothstep(1260.0, 1140.0, p.y);
            if (d < 370.0) {
                glow = exp(-d * 0.022) * (0.45 + 0.85 * kick + 0.45 * loud) * there;
                bright = smoothstep(8.0 + 5.0 * kick, 0.5, d) * 1.15 * there;
            }
            // It tears straight across the gap to the other wall.
            float y = p.y - 820.0;
            if (abs(y) < 320.0) {
                d = length(vec2(max(x - p.x, 0.0), y));
                glow += exp(-d * 0.025) * (0.55 + 0.9 * kick);
                bright += smoothstep(7.0 + 4.0 * kick, 0.5, d) * 1.1;
            }
            col += magmaOf(air) * glow + amberOf(air) * bright;
        }
    } else {
        col += air;
        vec3 artTint = sampleCoverTint(p), magma = magmaOf(artTint), amber = amberOf(artTint);
        float d = length(vec2(max(p.x - 1260.0, 0.0), p.y - 820.0));
        if (d < 11.0) col += amber * smoothstep(7.0 + 4.0 * kick, 0.5, d) * 1.1;
        if (p.y < lineY + 40.0) {
            // 18 ridges, each before the one behind it: from the nearest on, until nothing shines through
            vec3 seen = vec3(0.0);
            float through = 1.0;
            for (int i = 17; i >= 0; i--) {
                vec4 at = texelFetch(lie, ivec2(int(gl_FragCoord.x), i), 0);
                float dy = p.y - at.x;
                if (dy <= -12.0) continue;
                float fi = float(i) / 17.0, body = smoothstep(-2.0, 2.5, dy);
                // Dark volcanic slope, and the glowing line of its crest
                vec3 slope = mix(vec3(0.022, 0.018, 0.020), vec3(0.065, 0.032, 0.028), exp(-max(dy, 0.0) * 0.035) * fi) * body;
                if (abs(dy) < 80.0) {
                    float crest = smoothstep(2.6 + 1.6 * fi + 1.5 * kick, 0.0, abs(dy)), glow = exp(-abs(dy) * 0.09) * (0.22 + 0.55 * fi);
                    slope += (mix(magma * 0.72, amber * 1.25, at.y) * (crest * 1.15 + glow * 0.45) + vec3(1.0, 0.95, 0.85) * at.z * crest * 1.4) * at.w;
                }
                seen += through * slope;
                through *= 1.0 - body;
                if (through <= 0.0) break;
            }
            col = seen + through * col;
        }
    }

    col = mix(vec3(0.020, 0.017, 0.019), col, ground.a);
    fragColor = vec4(col + dither(gl_FragCoord.xy), 1.0) * qt_Opacity;
}
