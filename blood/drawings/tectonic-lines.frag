in vec2 uv;
out vec4 lie; // on the tall wall where the rift is in every row; on the wide one how high each ridge is over every column

void main() {
    if (side < 0.5) { lie = vec4(riftAt(off.y + (1.0 - uv.x) * size.y), 0.0, 0.0, 1.0); return; }
    float x = off.x + uv.x * size.x, n = floor(gl_FragCoord.y), row = n / 17.0;
    float xNorm = clamp((x - 1150.0) / 2080.0, 0.0, 1.0), scroll = t * (0.55 + 0.65 * song);
    // Gaussian mountain envelope centered across acephos
    float center = exp(-pow((xNorm - 0.5) * 2.55, 2.0));
    float env = center + 0.45 * exp(-pow((xNorm - 0.22) * 4.5, 2.0)) + 0.45 * exp(-pow((xNorm - 0.78) * 4.5, 2.0));
    float n1 = fbm3(vec2(xNorm * 6.5 - scroll * 0.42, row * 3.8 + scroll * 0.14));
    float n2 = vnoise(vec2(xNorm * 16.0 - scroll * 1.1, row * 9.0));
    float at = xNorm * 7.0;
    float b = mix(band(int(at)), band(int(at) + 1), smoothstep(0.0, 1.0, fract(at)));
    float quake = 0.0;
    for (int w = 0; w < 2; w++) if (waves[w] >= 0.0 && waves[w] < 2.0) quake += exp(-abs(xNorm - waves[w] * 0.65) * 10.0) * smoothstep(2.0, 0.05, waves[w]);
    float h = (38.0 + 135.0 * n1 + 38.0 * n2 * (0.4 + snap)) * env;
    h *= 0.58 + 0.85 * b + 0.65 * kick * center + 0.55 * voice * exp(-pow((xNorm - 0.5) * 4.0, 2.0)) + 0.65 * quake;
    // Treble lightning crackles on the highest peaks.
    float heat = clamp(h / 180.0, 0.0, 1.0);
    float spark = smoothstep(0.75, 0.98, vnoise(vec2(x * 0.04, t * 18.0 + n))) * snap * heat;
    lie = vec4(470.0 + row * 645.0 - h, heat, spark, smoothstep(0.0, 0.06, xNorm) * smoothstep(1.0, 0.94, xNorm));
}
