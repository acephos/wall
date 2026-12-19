#version 440
#extension GL_GOOGLE_include_directive : enable
#include "world.glsl"

const vec3 GOLD = vec3(1.0, 0.76, 0.38);
const vec3 PALE = vec3(1.0, 0.93, 0.78);
const vec3 ROSE = vec3(1.0, 0.36, 0.46);

// What passes between the hands: a spark in the gap, and threads of light that
// run through it and open out over both screens.
vec3 threads(vec2 p) {
    vec2 d = p - touch;
    float far = abs(d.x) / (d.x < 0.0 ? 1050.0 : 1750.0);
    if (far > 1.0 || abs(d.y) > 480.0) return vec3(0.0);
    float side = sign(d.x);
    float open = 300.0 * pow(far, 0.85) * (1.0 - 0.25 * far);
    float middle = -95.0 * far;
    float seen = smoothstep(1.0, 0.45, far) * smoothstep(0.0, 0.12, bond * 1.12 - far);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 7; i++) {
        float n = float(i);
        float a = far * (4.0 + 1.1 * n) - t * (0.30 + 0.05 * n) + n * 0.9;
        float b = far * 13.0 - t * (0.75 + 0.06 * n) + n * 2.4;
        float y = middle + open * (0.74 * sin(a) + 0.20 * sin(b));
        float slope = open * (0.74 * cos(a) * (4.0 + 1.1 * n) + 0.20 * cos(b) * 13.0) / 1400.0;
        float off = abs(d.y - y) / sqrt(1.0 + slope * slope);
        // Pulses pass through the gap: in on one screen, out on the other.
        float way = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;
        float pulse = pow(0.5 + 0.5 * sin(d.x / 150.0 - way * t * (1.6 + 0.1 * n + energy) + n * 2.0), 18.0);
        light += mix(GOLD, PALE, pulse) * (smoothstep(2.3, 0.4, off) * (0.26 + 0.25 * energy + 1.5 * pulse)
            + (0.03 + 0.34 * pulse) / (1.0 + off * off * 0.035));
    }
    light *= seen;
    float r = length(d), beat = 0.75 + 0.5 * noise(vec2(t * 5.0, 1.0)) + 0.5 * pow(0.5 + 0.5 * sin(t * 6.28318 - 1.6), 12.0);
    float rays = pow(noise(vec2(atan(d.y, d.x) * 4.0 + 10.0, t * 0.9)), 3.0);
    light += (PALE * exp(-r / 34.0) * 1.5 + GOLD * exp(-r / 120.0) * (0.35 + 1.3 * rays)) * beat * smoothstep(0.0, 0.3, bond);
    // Sparks shed by it
    vec2 polar = vec2(atan(d.y, d.x) * 9.0, r / 30.0 - t * 2.6);
    float h = hash(floor(polar));
    vec2 f = (fract(polar) - 0.5) * vec2(r / 9.0, 30.0);
    light += PALE * step(0.84 - 0.1 * energy, h) * exp(-dot(f, f) * 0.12) * exp(-r / 210.0) * 1.6 * smoothstep(0.5, 1.0, bond);
    return light;
}

// Alone, the light gathers into a crown around the head.
vec3 crown(vec2 p) {
    vec2 d = p - halo.xy;
    float r = length(d);
    if (r > halo.z * 1.9 || r < halo.z * 0.5) return vec3(0.0);
    float angle = atan(d.y, d.x);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 5; i++) {
        float n = float(i), way = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;
        float wave = 0.055 * sin(angle * (2.0 + n) + way * t * (0.35 + 0.06 * n) + n) + 0.018 * sin(angle * 9.0 - t * 0.9 + n * 2.0);
        float off = abs(r - halo.z * (1.0 + 0.045 * (n - 2.0) + wave));
        float pulse = pow(0.5 + 0.5 * sin(angle + way * t * (0.5 + 0.08 * n) + n * 1.9), 26.0);
        light += mix(GOLD, PALE, pulse) * (smoothstep(2.1, 0.4, off) * (0.20 + 0.2 * energy + 1.5 * pulse)
            + (0.025 + 0.30 * pulse) / (1.0 + off * off * 0.03));
    }
    return light;
}

// During a song the line itself is the threads: strings that sound along it.
vec3 strings(vec2 p) {
    float y = p.y - lineY;
    if (abs(y) > 130.0 || p.x < from.x || p.x > ends) return vec3(0.0);
    float s = (p.x - from.x) / (ends - from.x);
    float held = smoothstep(0.0, 0.04, s) * smoothstep(1.0, 0.96, s);
    float played = smoothstep(head + 3.0, head - 3.0, p.x);
    vec3 light = vec3(0.0);
    for (int i = 0; i < 6; i++) {
        float n = float(i);
        float loud = i < 4 ? low[i] : high[i - 4];
        float k = (9.0 + n * 7.0) * (ends - from.x) / 3117.0 + 2.0;
        float a = s * k * 3.14159 - t * (1.2 + n * 0.5), b = s * k * 1.31 + t * (2.1 + n * 0.3) + n;
        float move = (sin(a) * 0.65 + sin(b) * 0.35) * held * loud * from.y * (1.0 - n * 0.1);
        float slope = cos(a) * 0.65 * k * 3.14159 / (ends - from.x) * held * loud * from.y * (1.0 - n * 0.1);
        float d = abs(y - move) / sqrt(1.0 + slope * slope);
        light += mix(GOLD, PALE, n / 6.0) * (smoothstep(2.2, 0.3, d) * 0.55 + 0.10 * loud / (1.0 + d * d * 0.02)) * (0.30 + loud);
    }
    // Sparks thrown off the playhead by the beat
    float past = p.x - head;
    vec2 g = vec2((p.x + t * 60.0) / 24.0, y / 24.0 + (y > 0.0 ? -t : t) * 1.6);
    float h = hash(floor(g));
    vec2 f = fract(g) - 0.5;
    light += PALE * exp(-dot(f, f) * 40.0) * step(0.72, h) * exp(-past * past / 26000.0) * smoothstep(110.0, 10.0, abs(y)) * low.x * 1.5;
    return light * mix(0.35, 1.0, played);
}

// Dust drifting through both rooms
vec3 dust(vec2 p) {
    vec3 light = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float n = float(i), wide = 150.0 - 55.0 * n;
        vec2 g = (p + vec2(t * (15.0 + 9.0 * n) + 30.0 * sin(t * 0.2 + p.y * 0.004), t * (11.0 + 8.0 * n))) / wide + n * 17.0;
        vec2 cell = floor(g);
        float h = hash(cell);
        if (h < 0.62) continue;
        vec2 f = (fract(g) - 0.5 - 0.6 * (vec2(hash(cell + 1.3), hash(cell + 9.2)) - 0.5)) * wide;
        light += GOLD * exp(-dot(f, f) * (0.16 + 0.2 * n)) * (0.25 + 0.75 * pow(0.5 + 0.5 * sin(t * (0.5 + h) + h * 90.0), 3.0));
    }
    return light * (0.55 + 0.5 * energy + song * low.x);
}

vec3 burst(vec2 p, vec2 o, float age, float power, vec3 tint) {
    vec2 a = ring(p, o, age, 16.0), b = ring(p, o, age - 0.13, 46.0);
    vec3 light = tint * (a.x * 0.75 + b.x * 0.22) * power;
    // Dust lights up as the front passes.
    if (b.x > 0.02) light += PALE * step(0.955, hash(floor(p / 7.0))) * b.x * power * 1.3;
    return light;
}

void main() {
    vec2 p = off + qt_TexCoord0 * size;
    vec3 light = dust(p);
    if (song < 1.0) {
        vec3 shape = vec3(0.0);
        if (bond > 0.0) shape += threads(p);
        if (bond < 1.0) shape += crown(p) * smoothstep(0.6, 0.0, bond);
        light += shape * (1.0 - song);
    }
    if (song > 0.0) light += strings(p) * song;
    light += burst(p, CLOCK, minuteAge(), minutePower() * 0.8, GOLD);
    light += burst(p, news.xy, news.z, 1.1, news.w > 1.5 ? ROSE : GOLD);
    // In the same pass, the shading behind the text and the night dimming
    float y = qt_TexCoord0.y;
    float dark = y < stops.x ? mix(shade.x, shade.y, y / stops.x)
        : y < stops.y ? mix(shade.y, shade.z, (y - stops.x) / (stops.y - stops.x))
        : mix(shade.z, shade.w, (y - stops.y) / (1.0 - stops.y));
    float dim = 1.0 - stops.z;
    vec3 paper = vec3(0.071, 0.063, 0.055);
    fragColor = vec4((light + paper * dark) * dim, 1.0 - (1.0 - dark) * dim) * qt_Opacity;
}
