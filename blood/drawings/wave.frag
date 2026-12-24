// The line's wave, which only changes along it: one point for every column of the screen. First how high it stands, how
// much its slope thins it, and what the look makes of it; in the second row how high it stands where the song is.
out vec4 told;
// Time as an angle, kept small: Intel's chip loses the fine part of a large angle, and the line came out in steps
float ph(float k) { return mod(t * k, 6.2831853); }
// The string: plucked notes stand on it, the bands run along it.
float acousticWave(float wx, float along, float env) {
    // Low/mid/high note string harmonics (smooth, organic curve — never jagged)
    float s0 = (string0.x * sin(wx * 0.0042) + string0.y * sin(wx * 0.0084) + string0.z * sin(wx * 0.0126)) * 12.0;
    float s1 = (string1.x * sin(wx * 0.011 + 1.2) + string1.y * sin(wx * 0.017 - 0.7)) * 9.5;
    float s2 = (string2.x * sin(wx * 0.024 + 2.1) + string2.y * sin(wx * 0.032)) * 5.5;

    // Continuous multi-band traveling harmonic wave
    float bass = (low.x * 0.7 + low.y * 0.9) * sin(wx * 0.0055 - ph(5.2)) * 12.5;
    float mid  = (low.z * 0.7 + low.w * 0.8 + voice * 0.9) * sin(wx * 0.0135 + ph(7.2)) * 8.5;
    float treb = (high.x * 0.5 + high.y * 0.7 + snap * 0.9) * sin(wx * 0.028 - ph(11.5)) * 4.0;

    // Smooth kick ripple traveling outward from playhead
    float kWave = 0.0;
    float dHead = sqrt((wx - fromX - head) * (wx - fromX - head) + 900.0);
    for (int i = 0; i < 2; i++) {
        float age = waves[i];
        if (age >= 0.0 && age < 1.4) {
            float rad = age * 1250.0;
            kWave += sin((dHead - rad) * 0.034) * exp(-(dHead - rad) * (dHead - rad) * 0.00003) * smoothstep(1.4, 0.05, age) * 14.0;
        }
    }

    float anchor = smoothstep(0.0, 0.04, along) * smoothstep(1.0, 0.96, along);
    return 32.0 * tanh((s0 + s1 + s2 + bass + mid + treb + kWave) * anchor * env / 32.0); // no corner at the limit
}

void main() {
    float x = qt_TexCoord0.x * size.x, wx = fromX + x;
    if (gl_FragCoord.y > 1.0) { told = vec4(song > 0.5 ? acousticWave(fromX + head, clamp((fromX + head - 93.0) / 3117.0, 0.0, 1.0), 1.0) : 0.0); return; }
    float along = clamp((wx - 93.0) / 3117.0, 0.0, 1.0), env = song > 0.5 ? (x <= head ? 1.0 : 0.26) : 0.08;
    float y = acousticWave(wx, along, env), slope = (acousticWave(wx + 2.0, along, env) - y) * 0.5;
    vec2 own = vec2(0.0);
    if (style < 1.5) {
    } else if (style < 2.5) {
        own = vec2(y * 1.18 + sin(wx * 0.013 - ph(6.0)) * (3.0 + 7.0 * low.y) * env, y * 0.84 - sin(wx * 0.019 + ph(8.5)) * (3.0 + 7.0 * high.x) * env);
    } else if (style < 3.5) {
        own.x = y * 0.78 + sin(wx * 0.012 - ph(3.8)) * (2.5 + 5.5 * low.y) * env;
    } else if (style < 4.5) {
        own.x = clamp(y * 1.10 + sin(wx * 0.085 - ph(22.0)) * sin(wx * 0.037 + ph(14.0)) * (5.0 + 14.0 * snap + 10.0 * high.y) * env, -34.0, 34.0);
    } else {
        float braid = sin(wx * 0.015 - ph(4.2)) * (4.5 + 6.5 * voice + 4.5 * low.z) * env;
        own = y * 0.78 + vec2(braid, -braid);
    }
    told = vec4(y, inversesqrt(1.0 + slope * slope), own);
}
