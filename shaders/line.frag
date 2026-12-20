#version 440
// The continuous cross-monitor player & link line.
// style 0: classic calm line
// style 1: clockwork — taut brass harpsichord wire + engraved ticks + rotating sun-wheel playhead
// style 2: prism     — chromatic 3-filament refracted laser fiber + diamond crystal playhead
// style 3: mercury   — a thread of the aurora's light on the lake
// style 4: tectonic  — live volcanic seismograph trace + incandescent magma epicenter playhead
// style 5: synapse   — dual myelinated neural strands firing action potentials + pulsing ganglion playhead

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float fromX;      // world X offset of this screen
    float node;       // x of this monitor's endpoint node
    float nodeFirst;  // 1: line runs right from node, 0: left to node
    float linked;
    float song;
    float head;       // local x of playhead
    float pulse;      // local x of idle sync pulse
    float way;        // 1 rightward, -1 leftward, 0 none
    float near;       // proximity of idle pulse to node
    float style;      // 0..5
    float t;
    float kick;
    float snap;
    float voice;
    float loud;
    vec4 low;
    vec4 high;
    vec4 string0;
    vec4 string1;
    vec4 string2;
    vec4 waves;
    vec4 claps;
    vec4 ink;
    vec4 accent;
    float tint;
};

layout(binding = 1) uniform sampler2D cover;

const vec4 PALE = vec4(1.0, 0.965, 0.88, 1.0);
const vec4 DARK = vec4(0.055, 0.050, 0.048, 1.0);
const float PI = 3.14159265;

vec3 sampleCoverAccent(vec3 fallback) {
    if (tint <= 0.001) return fallback;
    vec2 pts[5] = vec2[5](vec2(0.5, 0.5), vec2(0.25, 0.30), vec2(0.75, 0.30), vec2(0.28, 0.72), vec2(0.72, 0.72));
    vec3 best = fallback;
    float bestScore = -1.0;
    for (int i = 0; i < 5; i++) {
        vec3 s = texture(cover, pts[i]).rgb;
        float hi = max(s.r, max(s.g, s.b));
        float lo = min(s.r, min(s.g, s.b));
        float sat = (hi - lo) / max(hi, 0.001);
        float score = sat * (0.35 + 0.65 * hi);
        if (score > bestScore) {
            bestScore = score;
            best = s;
        }
    }
    float l = dot(best, vec3(0.299, 0.587, 0.114));
    vec3 vivid = max(vec3(0.06), l + (best - l) * 1.65);
    float peak = max(vivid.r, max(vivid.g, vivid.b));
    vivid = peak > 0.08 ? vivid * (0.96 / peak) : fallback;
    return mix(fallback, vivid, tint * 0.92);
}

vec4 light = vec4(0.0);
void lay(vec4 color, float cover) {
    color *= clamp(cover, 0.0, 1.0) * qt_Opacity;
    light = color + light * (1.0 - color.a);
}

// Time as an angle, kept small: Intel's chip loses the fine part of a large angle, and the line came out in steps
float ph(float k) { return mod(t * k, 6.2831853); }

float hash11(float x) {
    return fract(sin(x * 127.1) * 43758.5453);
}

// Smooth standing-wave string displacement driven by World.qml's plucked notes & 8 FFT bands.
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
    vec2 p = vec2(qt_TexCoord0.x * size.x, (qt_TexCoord0.y - 0.5) * size.y);
    float px = max(fwidth(p.x), 0.75);
    vec4 liveAcc = vec4(sampleCoverAccent(accent.rgb), 1.0);
    float first = nodeFirst > 0.5 ? node : 0.0;
    float last = nodeFirst > 0.5 ? size.x : node;
    float wx = fromX + p.x;
    float along = clamp((wx - 93.0) / 3117.0, 0.0, 1.0);
    bool inSpan = (p.x >= first && p.x <= last);

    // Classic style 0 (calm wall) — original fast path
    if (style < 0.5) {
        float highY = abs(p.y);
        if (highY > 2.5 && abs(p.x - node) > 24.0 && abs(p.x - (song > 0.5 ? head : pulse)) > 28.0) discard;
        if (highY < 2.0 && inSpan) {
            float locAlong = (p.x - first) / max(last - first, 1.0);
            if (highY < 1.0) lay(linked > 0.5 ? liveAcc * (song > 0.5 ? 0.28 : 0.55) : ink * 0.3 * (nodeFirst > 0.5 ? 1.0 - locAlong : locAlong), 1.0);
            if (song > 0.5 && p.x < head) lay(liveAcc, 1.0);
            float behind = (pulse - p.x) * way;
            if (behind > 0.0 && behind < 420.0) lay(PALE * (1.0 - behind / 420.0), 1.0);
        }
        if (song > 0.5) {
            float d = length(p - vec2(head, 0.0));
            lay(liveAcc * 0.30, exp(-d * d / 130.0));
            lay(PALE, clamp(0.5 - (d - 7.0) / px, 0.0, 1.0));
        }
        if (way != 0.0) lay(PALE, clamp(0.5 - (length(p - vec2(pulse, 0.0)) - 5.0) / px, 0.0, 1.0));
        float d = length(p - vec2(node, 0.0));
        lay(liveAcc * 0.32 * near, clamp(0.5 - (d - 23.0) / px, 0.0, 1.0));
        float r = song > 0.5 ? 5.0 : 9.0;
        vec4 fill = linked > 0.5 ? liveAcc : mix(DARK, ink * 0.5, clamp(0.5 + (d - r + 3.0) / px, 0.0, 1.0));
        lay(fill, clamp(0.5 - (d - r) / px, 0.0, 1.0));
        fragColor = light;
        return;
    }

    // =========================================================================
    // BESPOKE REACTIVE PLAYER LINES FOR THE 5 ARCHITECTURAL STAGE WALLS
    // =========================================================================
    bool played = song > 0.5 && p.x <= head;
    float playEnv = song > 0.5 ? (played ? 1.0 : 0.26) : 0.08;
    float yOff = inSpan ? acousticWave(wx, along, playEnv) : 0.0;
    float yOffNext = inSpan ? acousticWave(wx + 2.0, along, playEnv) : 0.0;
    float slope = (yOffNext - yOff) * 0.5, invNorm = inversesqrt(1.0 + slope * slope); // pow() of a negative number is undefined: Intel's chip gave spikes
    float headY = song > 0.5 ? acousticWave(fromX + head, clamp((fromX + head - 93.0) / 3117.0, 0.0, 1.0), 1.0) : 0.0;

    if (inSpan) {
        if (style < 1.5) {
            // 1. CLOCKWORK: Taut vibrating brass wire + engraved vernier ticks along played span
            float dLine = abs(p.y - yOff) * invNorm;
            float core = smoothstep(2.6 + 1.4 * kick, 0.6, dLine);
            float glow = exp(-dLine * 0.16) * (played ? 0.55 + 0.55 * loud : 0.16);
            float tickPos = fract(wx / 28.0);
            float isMajor = step(0.8, fract(wx / 140.0));
            float tickH = isMajor > 0.5 ? 8.5 : 4.5;
            float tick = smoothstep(0.08, 0.02, abs(tickPos - 0.5)) * smoothstep(tickH, tickH - 1.5, abs(p.y));
            lay(liveAcc, tick * (played ? 0.52 : 0.16));
            lay(liveAcc, glow);
            lay(mix(liveAcc, PALE, played ? 0.55 + 0.35 * voice : 0.12), core * (played ? 1.0 : 0.38));
        } else if (style < 2.5) {
            // 2. PRISM: 3 refracted chromatic spectral laser filaments tinted with live album accent
            float yR = yOff * 1.18 + sin(wx * 0.013 - ph(6.0)) * (3.0 + 7.0 * low.y) * playEnv;
            float yG = yOff;
            float yB = yOff * 0.84 - sin(wx * 0.019 + ph(8.5)) * (3.0 + 7.0 * high.x) * playEnv;
            float dR = abs(p.y - yR) * invNorm, dG = abs(p.y - yG) * invNorm, dB = abs(p.y - yB) * invNorm;
            vec3 c1 = mix(vec3(1.0, 0.32, 0.42), liveAcc.rgb, 0.35 * tint);
            vec3 c2 = mix(vec3(0.32, 0.96, 0.72), liveAcc.rgb, 0.45 * tint);
            vec3 c3 = mix(vec3(0.42, 0.68, 1.00), liveAcc.rgb, 0.35 * tint);
            vec3 spec = c1 * (smoothstep(2.4, 0.5, dR) + exp(-dR * 0.18) * 0.45)
                      + c2 * (smoothstep(2.4, 0.5, dG) + exp(-dG * 0.18) * 0.45)
                      + c3 * (smoothstep(2.4, 0.5, dB) + exp(-dB * 0.18) * 0.45);
            lay(vec4(spec, clamp(max(spec.r, max(spec.g, spec.b)), 0.0, 1.0)), played ? 1.0 : 0.34);
        } else if (style < 3.5) {
            // 3. MERCURY: a thread of light on the lake, in the aurora's color
            float ripple = sin(wx * 0.012 - ph(3.8)) * (2.5 + 5.5 * low.y) * playEnv;
            float dy = (p.y - (yOff * 0.78 + ripple)) * invNorm;
            float thickness = (played ? 2.8 + 1.8 * kick + 1.5 * voice : 1.5);
            float body = smoothstep(thickness + 1.4, max(0.2, thickness - 1.0), abs(dy));
            float spec = smoothstep(1.5, 0.2, abs(dy + thickness * 0.25)) * (0.55 + 0.45 * snap);
            float aura = exp(-abs(dy) * 0.13) * (played ? 0.55 + 0.42 * loud : 0.16);
            aura *= smoothstep(93.0, 190.0, wx);
            lay(liveAcc, aura);
            lay(mix(liveAcc, PALE, 0.35), body * (played ? 0.96 : 0.38));
            lay(vec4(1.0), spec * (played ? 0.85 : 0.20));
        } else if (style < 4.5) {
            // 4. TECTONIC: Razor-sharp live volcanic seismograph trace synced to album accent
            float tremor = sin(wx * 0.085 - ph(22.0)) * sin(wx * 0.037 + ph(14.0)) * (5.0 + 14.0 * snap + 10.0 * high.y) * playEnv;
            float dy = abs(p.y - clamp(yOff * 1.10 + tremor, -34.0, 34.0)) * invNorm;
            float trace = smoothstep(2.4 + 1.5 * kick, 0.4, dy);
            float heat = exp(-dy * 0.14) * (played ? 0.62 + 0.55 * kick : 0.15);
            lay(liveAcc, heat);
            lay(mix(liveAcc, PALE, clamp(abs(yOff) / 22.0 + 0.25 * voice, 0.0, 1.0)), trace * (played ? 1.0 : 0.36));
        } else {
            // 5. SYNAPSE: Dual intertwined neural axon strands + traveling action-potential sparks
            float braid = sin(wx * 0.015 - ph(4.2)) * (4.5 + 6.5 * voice + 4.5 * low.z) * playEnv;
            float dA = abs(p.y - (yOff * 0.78 + braid)) * invNorm;
            float dB = abs(p.y - (yOff * 0.78 - braid)) * invNorm;
            float pulseRun = played ? exp(-abs(fract((wx - t * 680.0) / 420.0) - 0.5) * 14.0) * (0.45 + 0.85 * kick) : 0.0;
            vec4 strandA = mix(liveAcc, vec4(0.37, 0.95, 1.0, 1.0), 0.28);
            vec4 strandB = mix(liveAcc, vec4(1.0, 0.35, 0.72, 1.0), 0.35);
            lay(strandA, (smoothstep(2.2, 0.5, dA) + exp(-dA * 0.16) * 0.42) * (played ? 0.95 : 0.32));
            lay(strandB, (smoothstep(2.0, 0.5, dB) + exp(-dB * 0.16) * 0.36) * (played ? 0.88 : 0.24));
            lay(PALE, smoothstep(3.5, 0.5, min(dA, dB)) * pulseRun);
        }

        // Idle cross-monitor sync pulse when no song is playing
        if (way != 0.0) {
            float behind = (pulse - p.x) * way;
            if (behind > 0.0 && behind < 420.0) {
                lay(PALE, (1.0 - behind / 420.0) * smoothstep(2.5, 0.5, abs(p.y - yOff)) * 0.85);
            }
            float dp = length(p - vec2(pulse, yOff));
            lay(PALE, smoothstep(6.0, 3.0, dp));
        }
    }

    // =========================================================================
    // SIGNATURE PLAYHEAD RIDING THE LIVE WAVE AT (head, headY)
    // =========================================================================
    if (song > 0.5 && abs(p.x - head) < 46.0) {
        vec2 hp = p - vec2(head, headY);
        float hd = length(hp);
        lay(liveAcc, exp(-hd * hd / (220.0 + 280.0 * kick)) * (0.52 + 0.52 * voice + 0.45 * kick));
        if (style < 1.5) {
            float ang = atan(hp.y, hp.x) - t * 2.4;
            float r = 9.0 + 2.5 * smoothstep(-0.3, 0.3, cos(ang * 8.0)) + 2.5 * kick;
            lay(liveAcc, smoothstep(r + 1.2, r - 1.0, hd));
            lay(PALE, smoothstep(4.2, 2.2, hd));
        } else if (style < 2.5) {
            float diam = abs(hp.x) + abs(hp.y) - (11.5 + 4.0 * kick);
            lay(PALE, smoothstep(1.4, -1.0, diam));
            lay(liveAcc, smoothstep(2.8, 0.0, abs(diam - 3.5)) * 0.80);
        } else if (style < 3.5) {
            float r = 9.5 + 3.2 * kick;
            lay(mix(liveAcc, PALE, 0.50), smoothstep(r + 1.2, r - 1.2, hd));
            lay(vec4(1.0), smoothstep(4.0, 1.0, length(hp + vec2(2.6, 2.6))));
        } else if (style < 4.5) {
            float ring = smoothstep(2.2, 0.0, abs(hd - (13.0 + 5.0 * kick)));
            lay(liveAcc, ring * 0.92);
            lay(PALE, smoothstep(6.5 + 2.5 * kick, 3.0, hd));
        } else {
            float ring = smoothstep(2.2, 0.0, abs(hd - (12.5 + 5.5 * voice)));
            lay(liveAcc, ring * 0.92);
            lay(PALE, smoothstep(7.0 + 3.0 * kick, 2.5, hd));
        }
    }

    // Monitor endpoint anchor node
    float dNode = length(p - vec2(node, 0.0));
    lay(liveAcc * 0.35 * near, clamp(0.5 - (dNode - 23.0) / px, 0.0, 1.0));
    float nr = song > 0.5 ? 5.5 : 8.5;
    vec4 nFill = linked > 0.5 ? liveAcc : mix(DARK, ink * 0.5, clamp(0.5 + (dNode - nr + 3.0) / px, 0.0, 1.0));
    lay(nFill, clamp(0.5 - (dNode - nr) / px, 0.0, 1.0));

    fragColor = light;
}
