#version 440
#extension GL_GOOGLE_include_directive : enable
#include "ribbons.glsl"
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(binding = 1) uniform sampler2D cover;
layout(location = 0) out vec4 at;    // across, half the width, u, how flat it lies to us
layout(location = 1) out vec3 front;
layout(location = 2) out vec3 back;
layout(location = 3) out vec4 glow;  // light of its own, how lifted, played, lane
layout(location = 4) out vec3 normal;
layout(location = 5) out vec3 thread; // the way it runs
layout(location = 6) out vec2 fall;   // where its shadow falls, across, and how soft

float band(int i) { return i < 4 ? low[i] : high[i - 4]; }
vec3 silk(int i) {
    vec3 c = i < 4 ? (i < 2 ? (i == 0 ? vec3(0.96, 0.90, 0.78) : vec3(0.97, 0.74, 0.29)) : (i == 2 ? vec3(0.94, 0.49, 0.19) : vec3(0.86, 0.25, 0.17)))
                   : (i < 6 ? (i == 4 ? vec3(0.66, 0.13, 0.29) : vec3(0.40, 0.14, 0.43)) : (i == 6 ? vec3(0.17, 0.24, 0.58) : vec3(0.08, 0.50, 0.55)));
    if (tint > 0.0) { // the cover's own colors, as bright as ours
        vec3 a = textureLod(cover, vec2(0.08 + 0.12 * float(i), i % 2 == 0 ? 0.3 : 0.68), 0.0).rgb;
        float l = dot(a, vec3(0.3, 0.59, 0.11)), rich = max(a.r, max(a.g, a.b)) - min(a.r, min(a.g, a.b));
        a = max(vec3(0.0), l + (a - l) * 1.9);
        a *= (0.06 + dot(c, vec3(0.3, 0.59, 0.11))) / max(0.05, dot(a, vec3(0.3, 0.59, 0.11)));
        a = mix(a, vec3(1.0, 0.95, 0.86) * dot(a, vec3(0.3, 0.59, 0.11)), 0.45 * smoothstep(0.45, 0.85, dot(a, vec3(0.3, 0.59, 0.11))));
        c = mix(c, min(a, vec3(1.0)), tint * 0.68 * smoothstep(0.03, 0.14, rich));
        // Never as muted as the light behind them
        float top = max(c.r, max(c.g, c.b)), pale = min(c.r, min(c.g, c.b)), want = (i == 0 ? 0.25 : 0.62) * top;
        c = mix(c, top - (top - c) * want / max(0.02, top - pale), tint * step(top - pale, want));
    }
    return mix(c, (i % 2 == 0 ? vec3(1.0, 0.36, 0.22) : vec3(0.62, 0.07, 0.09)), alarm * 0.85);
}

// One ribbon at u: how far from the hub, how far it is lifted toward us, how it
// is turned, and half its width. Heavy ones move slowly and far, light ones
// quickly; what moves them are blows. How far each has them swinging by now is
// worked out once a frame, in World.qml; here it is only laid out along u.
vec4 shape(float u, int lane, float loud) {
    float l = float(lane);
    bool treble = lane < 2, bass = lane > 4;
    float heavy = treble ? 0.30 : bass ? 1.0 : 0.55, side = lane < 4 ? -1.0 : 1.0;
    float open = part * smoothstep(0.0, 1.0, (u - 815.0) / 430.0), pitch = mix(PITCH, 42.0, open);
    float r = mix(NEAR + PITCH * (l + 0.5), lane < 4 ? 30.0 + 42.0 * l : 590.0 + 42.0 * (l - 4.0), open);

    // At rest: a slow billow, and a turn that sweeps down it, the next one after the last. Whole turns to the hour.
    float lift = 16.0 * wsin(u * 0.0029 - t * 0.47 + l * 0.8) + 7.0 * wsin(u * 0.0071 - t * 0.83 + l * 2.1);
    float x = t * 240.0 / 3600.0 - u / 3400.0 - l * 0.052 - 0.03 * wsin(l * 2.4 + 1.0);
    float f = min(1.0, fract(x) * 4.6);
    float turned = PI * (floor(x) + f * f * f * (f * (f * 6.0 - 15.0) + 10.0)) + 0.16 * wsin(u * 0.0043 - t * 0.39 + l * 1.7);
    float sway = 5.0 * wsin(u * 0.0031 - t * 0.41 + l * 0.6);
    float wide = pitch * mix(0.42, bass ? 0.40 : treble ? 0.31 : 0.37, song);

    if (song > 0.0) {
        float up = loud * (bass ? 105.0 : 45.0) * (0.78 + 0.22 * wsin(u * 0.0055 - t * 1.3 + l * 1.9)), aside = 0.0, twist = 0.0;
        float far = abs(u - HUB.y - TURN * 0.5);
        // Drums lift all of it at once, and a ripple leaves the corner both ways
        float bow = 0.72 + 0.28 * wcos(u * 0.0042 + l * 0.5);
        up += 190.0 * heavy * bow * (treble ? drum.x : bass ? drum.z : drum.y);
        aside += 0.34 * heavy * bow * drum.w * side;
        for (int k = 0; k < 4; k++) {
            float d = (waves[k] * 5200.0 - far) / 230.0;
            if (waves[k] >= 0.0 && abs(d) < 2.6) up += 46.0 * exp(-d * d) * exp(-waves[k] * 2.4) * wcos(d * 2.2);
        }
        // Notes pluck the string of their third of the scale; its neighbours feel it
        if (lane > 0 && lane < 6) {
            vec4 s = lane == 5 ? 0.22 * string0 : lane == 4 ? string0 + 0.22 * string1 : lane == 3 ? string1 + 0.22 * (string0 + string2)
                : lane == 2 ? string2 + 0.22 * string1 : 0.22 * string2;
            vec4 x = (u - 300.0) * vec4(0.0050, 0.0078, 0.0105, 0.0171);
            x -= 6.2831853 * floor(x * 0.15915494);
            aside += dot(s, sin(x));
            twist += 0.55 * dot(s.xyz, cos(x.xyz));
        }
        for (int k = 0; k < 4; k += 2) { // a clap wrings them around one place
            float near = (u - claps[k + 1] - 34.0 * (l - 3.5)) / 300.0;
            if (abs(near) < 2.6) twist += exp(-near * near) * claps[k] * (lane % 2 == 0 ? 1.0 : -1.0);
        }
        // The light ones flutter with every sharp sound; the ones beside the words tremble with the voice.
        if (treble) {
            float ease = smoothstep(40.0, 260.0, r + part * max(0.0, u - 1100.0));
            aside += ease * (0.16 * loud + 0.26 * snap) * wsin(u * 0.026 - t * 29.0 + l * 2.1);
            up += ease * 34.0 * (0.4 * loud + snap) * wsin(u * 0.019 - t * 21.0 + l);
            twist += ease * 0.5 * (0.3 * loud + snap) * wsin(u * 0.013 - t * 17.0 + l * 1.4);
        }
        if (lane == 3 || lane == 4) aside += open * voice * 0.20 * wsin(u * 0.013 - t * 13.0) * side;
        if (lane == 7) aside *= mix(0.35, 1.0, open); // the cover is beside it
        lift = mix(lift, lift * 0.6 + up, song);
        sway = mix(sway, pitch * aside, song);
        turned += twist * song;
    }
    return vec4(r + sway, lift, turned, wide);
}

void main() {
    int row = int(qt_MultiTexCoord0.y * float(LANES * ROWS - 1) + 0.5);
    int lane = row / ROWS, i = row - lane * ROWS;
    float side = qt_MultiTexCoord0.x > 0.5 ? 1.0 : -1.0, l = float(lane);
    // The first and last row of a lane are points: nothing shows between two lanes.
    float u = mix(span.x, span.y, clamp(float(i - 1) / float(ROWS - 3), 0.0, 1.0));

    float loud = band(LANES - 1 - lane) * song;
    vec4 now = shape(u, lane, loud), next = shape(u + 9.0, lane, loud);
    float r = now.x, lift = now.y, over = cos(now.z), tilt = sin(now.z);
    float open = part * smoothstep(0.0, 1.0, (u - 815.0) / 430.0);
    bool notes = lane >= 2 && lane <= 4;

    // Nearer is larger
    float near_ = clamp(1.0 + lift / 430.0, 0.72, 1.62), wide = min(now.w * near_, r * 0.66);
    if (lane == 7) wide = min(wide, mix(47.0, 30.0, open)); // the cover, or the time, is beside it
    float played = song > 0.0 ? smoothstep(6.0, -6.0, u - head) : 1.0;
    float half_ = max(1.2, wide * abs(over));

    // Where that is: down, around the hub, and on
    float a = clamp((u - HUB.y) / ARM, 0.0, PI * 0.5);
    vec2 along = vec2(sin(a), cos(a)), outward = vec2(-along.y, along.x);
    float rest = u < HUB.y ? u - HUB.y : u - HUB.y - a * ARM;
    vec2 p = HUB + outward * r + along * rest;

    // Its surface, as a strip in space: the way it runs, the way it is wide, and what stands on both
    vec3 run = normalize(vec3(along + outward * (next.x - now.x) / 9.0, (next.y - now.y) / 9.0));
    vec3 broad = vec3(outward * over, tilt);
    vec3 stands = normalize(cross(run, broad));
    if (stands.z < 0.0) { stands = -stands; broad = -broad; }
    normal = stands + broad * side * sign(over == 0.0 ? 1.0 : over) * 0.42 * sign(dot(broad.xy, outward) * over + 1e-5); // it is a little round across
    thread = run;

    // The light is up and to the left, so the shadow falls down and to the right, further from what is lifted
    float height = 9.0 + max(0.0, lift + 24.0) * 0.16;
    fall = vec2(dot(vec2(0.5, 0.86), outward) * height, 5.0 + height * 0.62);
    float reach = half_ + height + fall.y * 2.2;
    p += outward * side * reach;
    if (i == 0 || i == ROWS - 1) p = HUB + outward * r + along * rest;

    // Lights that travel: each minute, news, and one comet for every chat at work
    float lamp = 0.0, way = mod(t, 60.0) * 1500.0 - u;
    lamp += way > 0.0 ? exp(-way / 260.0) : exp(way / 24.0);
    if (song > 0.0 && notes) { // a note lights its string at its own place: low at the top, high at the far end
        vec4 s = lane == 4 ? lamp0 : lane == 3 ? lamp1 : lamp2;
        for (int n = 0; n < 4; n += 2) {
            float d = (u - mix(140.0, 2850.0, s[n + 1])) / 120.0;
            if (abs(d) < 2.6) lamp += song * 1.1 * s[n] * exp(-d * d);
        }
    }
    if (news.z >= 0.0) {
        way = news.z * 1500.0 - (news.x > 1100.0 ? 3020.0 - u : u);
        lamp += 1.3 * (way > 0.0 ? exp(-way / 320.0) : exp(way / 24.0));
    }
    for (int k = 0; k < 4; k++) {
        float run = t / 7.2 + float(k) * 0.29;
        int on = (int(floor(run)) * 3 + k * 5) % LANES;
        way = fract(run) * 4200.0 - u;
        if (on == lane) lamp += (1.0 - song) * smoothstep(float(k), float(k) + 0.8, energy * 4.0) * (way > 0.0 ? exp(-way / 330.0) : exp(way / 16.0));
    }

    front = silk(lane);
    back = silk(LANES - 1 - lane);
    at = vec4(side * reach, half_, u, over);
    glow = vec4(lamp, lift, played, l);
    gl_Position = qt_Matrix * vec4(p - off, 0.0, 1.0);
}
