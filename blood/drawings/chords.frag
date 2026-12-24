// The player line: five strings that thrash with the music, whipped by every
// hit from where it struck. Where each is over every column, and its light.
layout(location = 0) out vec4 lies;
layout(location = 1) out vec4 shines;

void main() {
    float x = off.x + uv.x * size.x, n = floor(gl_FragCoord.y);
    float span = ends - from.x, u = clamp((x - from.x) / span, 0.0, 1.0);
    float held = min(1.0, min(u, 1.0 - u) * span / 130.0); // tied down at both ends
    float whip = 0.0;
    for (int i = 0; i < 4; i++) {
        if (waves[i] < 0.0) continue;
        float d = abs(x - strikes[i]) - waves[i] * 2400.0;
        whip += exp(-d * d / 16000.0) * exp(-waves[i] * 2.4) * sin(d * 0.034);
    }
    float level = spectrum(x), played = smoothstep(head + 14.0, head - 50.0, x), b = heard(int(n) + 1);
    float k = (0.0058 + 0.0041 * n) * (1.0 + 0.4 * turn), a = x * k + (int(n) % 2 == 0 ? 1.0 : -1.0) * t * (5.0 + 2.6 * n) + n * 1.9;
    float swing = (wsin(a) * (0.25 + b) + 0.5 * wsin(a * 2.7 + t * 9.0) * level) * 0.95 + whip * (1.5 - 0.2 * n);
    float slope = held * from.y * wcos(a) * (0.25 + b) * k * 1.4 * (0.35 + 0.9 * loud);
    lies = vec4(lineY + held * from.y * (swing * (0.35 + 0.9 * loud) * (swing < 0.0 ? 1.7 : 0.55)), 1.0 / sqrt(1.0 + slope * slope), 0.0, 1.0);
    vec3 hue = mix(acid(n * 0.17 + u * 0.5 - t * 0.05 + turn), vec3(1.0, 0.95, 0.84), 0.25 * played);
    float tails = smoothstep(-30.0, 30.0, x - from.x) * smoothstep(30.0, -30.0, x - ends);
    shines = vec4(hue * mix(0.30, 1.0, played) * (1.0 - 0.1 * n) * tails * song, 0.16 + 0.5 * level + 0.45 * kick);
}
