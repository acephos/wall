#version 440
#extension GL_GOOGLE_include_directive : enable
#include "eyes.glsl"
layout(location = 0) in vec2 uv;
layout(location = 1) flat in vec4 bugsA;
layout(location = 2) flat in vec4 bugsB;
layout(location = 3) flat in vec4 there;
layout(location = 4) flat in vec4 mood;
layout(location = 5) flat in vec4 great;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D cover;

const float BLOCK = 324.0;
const vec3 PAPER = vec3(0.024, 0.016, 0.036);

vec3 wet(float x) { // the colors of the irises
    x *= 6.0;
    return x < 1.0 ? vec3(0.72, 0.95, 0.12) : x < 2.0 ? vec3(1.0, 0.36, 0.16) : x < 3.0 ? vec3(0.08, 0.78, 0.92)
        : x < 4.0 ? vec3(1.0, 0.72, 0.10) : x < 5.0 ? vec3(0.95, 0.20, 0.62) : vec3(0.42, 0.34, 1.0);
}
vec3 hide(vec2 p, float x) { // and of the skin: it runs from one into the other
    float a = wsin(p.x * 0.0031 + 1.3 * wsin(p.y * 0.0027 + t * 0.05) + t * 0.07) , b = wsin(p.y * 0.0037 - 1.1 * sin(p.x * 0.0019) - t * 0.06);
    vec3 one = mix(vec3(0.46, 0.10, 0.24), vec3(0.10, 0.27, 0.38), 0.5 + 0.5 * a);
    return mix(one, vec3(0.34, 0.12, 0.50), 0.30 + 0.30 * b) * (0.75 + 0.5 * x);
}

vec3 acid(float x) { return 0.55 + 0.45 * cos(6.2832 * (x + vec3(0.0, 0.36, 0.67))); }
float heard(int i) { i = clamp(i, 0, 7); return i < 4 ? low[i] : high[i - 4]; }
// The sound spread over both walls: deep in the middle, between the monitors,
// sharp at the far ends.
float spectrum(float x) {
    float b = abs(x - 1107.0) / (x < 1107.0 ? 1107.0 : 2190.0) * 6.0 + 1.0;
    float i = floor(b), f = b - i;
    return mix(heard(int(i)), heard(int(i) + 1), f * f * (3.0 - 2.0 * f));
}

// The player line: five strings that thrash with the music, whipped by every
// hit from where it struck.
vec3 strings(vec2 p) {
    float y = p.y - lineY;
    if (y < -3.6 * from.y - 30.0 || y > 1.4 * from.y + 14.0 || p.x < from.x - 30.0 || p.x > ends + 30.0) return vec3(0.0);
    float span = ends - from.x, u = clamp((p.x - from.x) / span, 0.0, 1.0);
    float held = min(1.0, min(u, 1.0 - u) * span / 130.0); // tied down at both ends
    float whip = 0.0;
    for (int i = 0; i < 4; i++) {
        if (waves[i] < 0.0) continue;
        float d = abs(p.x - strikes[i]) - waves[i] * 2400.0;
        whip += exp(-d * d / 16000.0) * exp(-waves[i] * 2.4) * sin(d * 0.034);
    }
    float level = spectrum(p.x);
    float played = smoothstep(head + 14.0, head - 50.0, p.x);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 5; i++) {
        float n = float(i), b = heard(i + 1);
        float k = (0.0058 + 0.0041 * n) * (1.0 + 0.4 * turn), a = p.x * k + (i % 2 == 0 ? 1.0 : -1.0) * t * (5.0 + 2.6 * n) + n * 1.9;
        float swing = (wsin(a) * (0.25 + b) + 0.5 * wsin(a * 2.7 + t * 9.0) * level) * 0.95 + whip * (1.5 - 0.2 * n);
        float at = held * from.y * (swing * (0.35 + 0.9 * loud) * (swing < 0.0 ? 1.7 : 0.55));
        float slope = held * from.y * wcos(a) * (0.25 + b) * k * 1.4 * (0.35 + 0.9 * loud);
        float d = abs(y - at) / sqrt(1.0 + slope * slope);
        float core = smoothstep(2.4 + 1.6 * kick, 0.6, d), glow = exp(-d * 0.11) * (0.16 + 0.5 * level + 0.45 * kick);
        vec3 hue = mix(acid(n * 0.17 + u * 0.5 - t * 0.05 + turn), vec3(1.0, 0.95, 0.84), 0.25 * played);
        sum += hue * (core + glow) * mix(0.30, 1.0, played) * (1.0 - 0.1 * n);
    }
    float tails = smoothstep(-30.0, 30.0, p.x - from.x) * smoothstep(30.0, -30.0, p.x - ends);
    return sum * tails * smoothstep(-3.6 * from.y - 30.0, -2.6 * from.y - 20.0, y) * smoothstep(1.4 * from.y + 14.0, 0.8 * from.y + 8.0, y);
}

// The singing mouth: sing.w opens it around the words, whose height is in lipsTall
float maw(float x) { return sqrt(max(0.0, 1.0 - x * x / 0.95)); }
float gape(float arch) { return sing.z * (lipsTall / 1060.0 + 0.034 + 0.034 * sing.w + 0.012 * kick) * pow(arch, 0.8); }
float lips(vec2 g, float arch) {
    float bow = g.y < 0.0 ? 1.0 - 0.34 * exp(-g.x * g.x * 260.0) + 0.20 * exp(-pow((abs(g.x) - 0.13) * 8.0, 2.0)) : 1.15 - 0.25 * g.x * g.x;
    return sing.z * (0.056 * bow * sqrt(arch) + 0.0001);
}

void main() {
    vec2 p = off + uv * size;
    float y = uv.y;
    float dark = y < stops.x ? mix(shade.x, shade.y, y / stops.x)
        : y < stops.y ? mix(shade.y, shade.z, (y - stops.x) / (stops.y - stops.x))
        : mix(shade.z, shade.w, (y - stops.y) / (1.0 - stops.y));
    // ---- Music, over everything
    vec3 show = vec3(0.0);
    vec2 push = vec2(0.0);
    if (song > 0.0) {
        for (int i = 0; i < 4; i++) { // each hit sends a wave from the line over both walls
            if (waves[i] < 0.0) continue;
            vec2 a = p - vec2(strikes[i], lineY);
            float far = length(a) + 1.0, d = far - waves[i] * (2600.0 - 500.0 * waves[i]), fade = smoothstep(1.4, 0.2, waves[i]);
            float ring = exp(-d * d / 6400.0) * fade;
            push += a / far * ring * 74.0;
            show += acid(strikes[i] * 0.0017 + far * 0.0003) * (ring * 0.20 + exp(-abs(d) * 0.07) * fade * 0.42);
        }
        // Northern lights rise from the line, as high as it sounds there.
        float level = spectrum(p.x + 46.0 * wsin(p.y * 0.008 + t * 2.0)), up = lineY - p.y;
        float curtain = 0.62 + 0.38 * wsin(p.x * 0.031 + 2.2 * wsin(p.y * 0.006 - t * 1.3) + t * 1.7);
        float tall = up > 0.0 ? exp(-up / (40.0 + 620.0 * level * level)) : exp(up / (30.0 + 90.0 * level));
        show += acid(p.x * 0.00032 + t * 0.03 - up * 0.0004) * tall * curtain * level * (0.50 + 0.5 * kick);
        show += strings(p);
        // The playhead is an eye too.
        vec2 e = (p - vec2(head, lineY)) / (19.0 + 13.0 * kick + 5.0 * loud);
        float r = length(e);
        if (r < 3.0) {
            show += vec3(1.0, 0.75, 0.4) * exp(-r * 1.6) * 0.8;
            vec2 look = e - 0.30 * vec2(cos(turn * 44.0), sin(turn * 44.0));
            float w = length(look);
            vec3 ball = mix(vec3(0.02), mix(acid(turn) * (0.7 + 0.3 * sin(atan(look.y, look.x) * 13.0)), vec3(0.97, 0.93, 0.84), smoothstep(0.52, 0.58, w)), smoothstep(0.20 + 0.16 * kick, 0.26 + 0.16 * kick, w));
            show = mix(show, ball, smoothstep(1.0, 0.92, r));
        }
        show *= song;
        push *= song;
    }

    if (dark > 0.985) { // nothing to see behind the chats and readings
        fragColor = vec4((PAPER + show * 0.5) * (1.0 - stops.z), 1.0) * qt_Opacity;
        return;
    }

    // The flesh is never still.
    float sway = 15.0 + song * (26.0 * loud + 24.0 * kick) + 34.0 * mood.w;
    // Waves over waves, so no row of eyes stays a row
    vec2 w = p + vec2(62.0, 50.0) * wsin(p.yx * vec2(0.0041, 0.0047) + vec2(t * 0.11, 1.7 - t * 0.09));
    w += vec2(30.0, 34.0) * wsin(w.yx * vec2(0.0123, 0.0111) + vec2(2.1 - t * 0.17, t * 0.14));
    w += sway * vec2(wsin(p.y * 0.0062 + t * 0.7) + 0.5 * wsin(p.y * 0.0231 - t * 1.1),
                     wsin(p.x * 0.0057 - t * 0.6) + 0.5 * wsin(p.x * 0.0213 + t * 0.9));
    if (song > 0.0) { // a hit throws the whole skin at you, a little askew
        vec2 a = w - home;
        float turned = song * kick * (turn - 0.5) * 0.16, big = 1.0 - 0.13 * song * kick;
        w = home + big * vec2(a.x - turned * a.y, a.y + turned * a.x) - push;
    }
    if (mood.w > 0.0) {
        vec2 a = w - home;
        float turn = mood.w * 1.5 * exp(-dot(a, a) / 640000.0) * sin((t - 8.2) * 1.4);
        float cs = cos(turn), sn = sin(turn);
        w = home + vec2(cs * a.x - sn * a.y, sn * a.x + cs * a.y);
    }

    // ---- Which eye is this? Blocks split in four, and some of those again;
    // every twenty seconds a block shuts and opens divided another way.
    int row = int(floor(w.y / BLOCK));
    w.x += (row & 1) == 0 ? 0.0 : BLOCK * 0.5;
    ivec2 block = ivec2(int(floor(w.x / BLOCK)), row);
    vec2 cell = w - vec2(block) * BLOCK;
    float age = t / 21.0 + four(dice(block, 1)).x;
    int life = int(floor(age));
    age = fract(age);
    float lids = smoothstep(0.0, 0.028, age) * smoothstep(1.0, 0.980, age);
    float S = BLOCK;
    uint h = dice(block, life + 10);
    if ((h & 255u) < 176u) {
        S *= 0.5;
        ivec2 s = ivec2(step(vec2(S), cell));
        cell -= vec2(s) * S;
        block = block * 2 + s;
        h = dice(block, life + 400);
        if ((h & 255u) < 84u) {
            S *= 0.5;
            s = ivec2(step(vec2(S), cell));
            cell -= vec2(s) * S;
            block = block * 2 + s;
            h = dice(block, life + 800);
        }
    }
    vec4 r = four(pcg(h));
    vec2 cell_ = cell; float S_ = S;
    vec2 q = cell / (S * 0.5) - 1.0;
    vec2 c = p - q * S * 0.5; // its middle
    float band = r.w < 0.25 ? low.y : r.w < 0.5 ? low.z : r.w < 0.75 ? high.x : high.y;

    float tilt = (r.x - 0.5) * 1.5;
    bool mouth = r.w > 0.90 - 0.13 * song && S > 100.0;

    // ---- How far is it open?
    float mine = t * (0.16 + 0.2 * r.y) + r.z * 7.0;
    float blink = smoothstep(0.0, 0.018, fract(mine)) * smoothstep(1.0, 0.985, fract(mine));
    float wake = mix(0.50, 0.80, max(bond, energy)) + 0.2 * r.z;
    wake = max(wake, max(alarm, max(mood.y, mood.z)));
    wake *= 1.0 + song * ((band - 0.35) * 0.9 + 0.5 * kick);
    if (r.y > 0.6) wake *= 1.0 - 0.85 * song * snap; // these blink on the snare
    float open = wake * blink * lids * 1.12;
    if (news.z >= 0.0) // news makes them wince, one after another
        open *= smoothstep(40.0, 190.0, abs(length(c - news.xy) - 1250.0 * news.z));
    if (great.y < 10.0) {
        float far = length(c - home) / 1900.0;
        open *= max(1.0 - smoothstep(far * 0.7, far * 0.7 + 0.22, great.y), smoothstep(7.1 + far * 1.1, 7.4 + far * 1.1, great.y));
    }

    // ---- The great eye lies over all of them, half of it on each monitor.
    bool giant = false;
    float brow = 0.0;
    if (great.w > 0.0) {
        vec2 g = (p - home) / (990.0 * great.w);
        float half_ = max(0.0, 1.0 - g.x * g.x / 0.774);
        float over = abs(g.x) < 0.88 ? max(-0.60 * half_ - g.y, g.y - 0.40 * half_) : length(vec2(abs(g.x) - 0.88, g.y));
        if (over < 0.085) {
            giant = true; mouth = false; brow = over; band = loud;
            q = g; S = 1980.0; tilt = 0.0; c = home; open = great.x * 1.02;
            cell_ = vec2(S_ * 0.5); r = four(dice(ivec2(int(t / 60.0), 5), 60)); r.y = fract(r.y * 0.33);
        }
    }

    // ---- And the great mouth sings the lyrics on the right monitor: the line
    // now sung stands in its dark.
    bool singer = false;
    if (sing.z > 0.01) {
        vec2 g = (p - sing.xy) / 1060.0;
        float arch = maw(g.x), wide = gape(arch), thick = lips(g, arch);
        if (abs(g.y) < wide + thick && abs(g.x) < 0.974) {
            singer = true; giant = true; mouth = true;
            q = g; S = 2120.0; tilt = 0.0; c = sing.xy; cell_ = vec2(S_ * 0.5);
            brow = max(0.0, abs(g.y) - wide) / thick;
            r = vec4(0.37, 0.5, 0.4, 0.95);
        }
    }

    // ---- The bugs light the place.
    vec2 spots[4] = vec2[4](bugsA.xy, bugsA.zw, bugsB.xy, bugsB.zw);
    vec3 lamp = vec3(0.0);
    vec2 seen = spots[0];
    float nearest = 1e9;
    for (int k = 0; k < 4; k++) {
        if (there[k] <= 0.0) continue;
        vec2 a = spots[k] - p;
        lamp += bugColor(k) * there[k] / (1.0 + dot(a, a) / 110000.0);
        a = spots[k] - c;
        float near = dot(a, a) / max(there[k], 0.01);
        if (near < nearest) { nearest = near; seen = spots[k]; }
    }
    if (!giant) open *= 1.0 - 0.75 * exp(-nearest / (S * S * 0.16)); // they flinch

    float cs = cos(tilt), sn = sin(tilt);
    q = vec2(cs * q.x - sn * q.y, sn * q.x + cs * q.y);
    lamp *= 1.0 + song * (0.4 * loud + 1.0 * kick);
    lamp /= 1.0 + 0.45 * song * max(lamp.r, max(lamp.g, lamp.b));
    float px = 2.2 / S; // a pixel, softened
    vec3 skin = hide(p, giant ? 0.5 : r.y);
    vec3 tint = wet(fract(r.x * 3.7 + r.z));
    if (song > 0.0) {
        vec3 air = texture(cover, c * vec2(1.0 / 3296.0, 1.0 / 1920.0)).rgb;
        float most = max(air.r, max(air.g, air.b));
        tint = mix(tint, mix(tint, air / max(most, 0.2), 0.5), stops.w);
        skin = mix(skin, air * 0.55 + skin * 0.3, stops.w);
    }
    if (song > 0.0) tint = mix(tint, acid(r.x + turn), song * 0.55); // another color with every hit
    tint = mix(tint, vec3(1.0, 0.10, 0.06), alarm * 0.92);

    // ---- Lids
    float m = max(0.0, 1.0 - q.x * q.x / 0.774);
    float top, low_;
    if (mouth) {
        float say = song > 0.5 ? 0.06 + 1.15 * band + 0.5 * kick : 0.10 + 0.34 * energy * abs(wsin(t * 7.0 + r.x * 9.0) * wsin(t * 2.3 + r.z * 5.0));
        say = max(say, mood.z * 0.8) * lids;
        if (great.y < 8.0) say *= 0.2;
        top = 0.16 * m - 0.10 - say * 0.34 * m;
        low_ = 0.16 * m - 0.10 + 0.05 * m + say * 0.60 * m;
        open = 1.0;
        if (singer) {
            float arch = maw(q.x);
            low_ = gape(arch);
            top = -low_;
            m = arch;
        }
    } else {
        low_ = 0.40 * m * (0.55 + 0.45 * clamp(open, 0.0, 1.0));
        top = mix(low_, -0.60 * m, min(open, 1.15));
    }
    float gap = max(top - q.y, q.y - low_);
    float outside = singer ? max(gap, 0.0) : length(vec2(max(abs(q.x) - 0.88, 0.0), max(gap, 0.0)));
    float inside = smoothstep(px, -px, singer || abs(q.x) < 0.88 ? gap : outside);

    // ---- Skin: folds around every opening
    float folds = 0.5 + 0.5 * sin(outside * 30.0 - 1.1);
    vec3 flesh = skin * (0.30 + 0.70 * mix(0.75, folds, exp(-outside * 2.4)));
    float lip = exp(-outside * (singer ? 30.0 : mouth ? 11.0 : 24.0));
    flesh += (mouth ? vec3(0.62, 0.05, 0.16) : skin + vec3(0.22, 0.10, 0.10)) * lip * 0.8;
    flesh *= smoothstep(1.02, 0.78, length(max(abs(cell_ / (S_ * 0.5) - 1.0) - 0.45, 0.0)) / 0.55) * 0.72 + 0.28;
    if (singer) {
        // Lips: full and wet, creased, gone into the skin at their edge
        float round_ = sin(PI * clamp(brow * 0.9 + 0.08, 0.0, 1.0));
        float crease = 0.80 + 0.20 * sin(q.x * 210.0 + 5.0 * sin(q.x * 37.0) + 3.0 * brow) * round_;
        flesh = mix(vec3(0.30, 0.018, 0.055), vec3(0.17, 0.03, 0.10), brow) * crease * (0.25 + 1.1 * round_);
        float wetline = exp(-pow((brow - (q.y < 0.0 ? 0.62 : 0.36)) * 7.0, 2.0));
        flesh += vec3(0.50, 0.34, 0.36) * wetline * (0.10 + 0.16 * crease) * (0.6 + 0.6 * sing.w);
        flesh *= smoothstep(1.0, 0.80, brow) * (0.9 + 0.5 * sing.w);
    }
    else if (giant) flesh *= smoothstep(0.085, 0.05, brow);
    vec3 glow = (giant ? 0.42 : 0.19) + lamp * 1.15;
    vec3 color = flesh * glow;

    if (inside > 0.0) {
        vec3 wetness;
        if (singer) {
            // Only its teeth show at the edges; the words need the dark.
            float upper = step(q.y, 0.0), n = q.x * (upper > 0.5 ? 19.0 : 23.0) + 0.35 * sin(q.x * 31.0) + upper * 0.5;
            vec4 which = four(dice(ivec2(int(floor(n)), int(upper) + 9), 5));
            float across = fract(n) * 2.0 - 1.0, rounded = 1.0 - pow(abs(across), 5.0);
            float reach = which.x < 0.10 ? 0.004 : (0.020 + 0.022 * which.y * which.y + 0.008 * sing.w) * sqrt(m) * (0.55 + 0.45 * rounded) * (1.0 - 0.35 * which.z * abs(across));
            float deep = upper > 0.5 ? q.y - top : low_ - q.y;
            float tooth = smoothstep(px, -px, deep - reach) * smoothstep(0.96, 0.84, abs(across));
            vec3 enamel = mix(vec3(0.80, 0.72, 0.52), vec3(0.62, 0.48, 0.26), which.w) * (0.25 + 0.75 * smoothstep(0.0, 0.016, deep)) * (1.0 - 0.45 * across * across);
            vec3 throat = mix(vec3(0.055, 0.0, 0.018), vec3(0.012, 0.0, 0.006), smoothstep(0.0, 0.09, deep)) + acid(turn) * 0.07 * sing.w * exp(-q.y * q.y * 90.0) * m;
            wetness = mix(throat, enamel * (glow * 0.8 + 0.22 + 0.3 * sing.w) * (0.35 + 0.65 * m), tooth);
        } else if (mouth) {
            float down = (q.y - top) / max(low_ - top, 1e-3);
            wetness = mix(vec3(0.16, 0.0, 0.04), vec3(0.02, 0.0, 0.01), smoothstep(0.0, 0.5, down));
            // a tongue, and crooked teeth
            float tongue = smoothstep(0.03, -0.03, length(vec2(q.x * 0.9, q.y - low_ + 0.02)) - 0.26);
            wetness = mix(wetness, vec3(0.85, 0.16, 0.28), tongue);
            float n = q.x * 6.5 + r.x * 3.0, tooth = fract(n), which = four(dice(ivec2(int(floor(n)), block.x), 5)).x;
            float side = smoothstep(0.02, 0.14, tooth) * smoothstep(0.98, 0.86, tooth);
            float reach = (0.085 + 0.075 * which) * m;
            float teeth = side * smoothstep(px, -px, q.y - top - reach * (0.75 + 0.25 * side));
            float n2 = n * 1.2 + 0.4, tooth2 = fract(n2);
            teeth = max(teeth, smoothstep(0.02, 0.14, tooth2) * smoothstep(0.98, 0.86, tooth2) * smoothstep(px, -px, low_ - q.y - 0.07 * m));
            wetness = mix(wetness, which > 0.86 ? vec3(1.0, 0.72, 0.16) : vec3(0.93, 0.88, 0.72), teeth);
            wetness *= glow * 1.25;
        } else {
            vec2 e = q / 0.94;
            float r2 = min(dot(e, e), 0.999);
            vec3 n = vec3(e, sqrt(1.0 - r2));
            // Where it looks: at the nearest bug, unless they all have a fit
            vec2 to = seen - c;
            vec2 look = to / sqrt(dot(to, to) + (giant ? 250000.0 : 32000.0));
            float spin = t * 7.0 + (c.x + c.y) * 0.004;
            look = mix(look, vec2(wcos(spin), wsin(spin)) * 0.9, mood.x);
            vec2 wild = four(dice(block, int(t * 2.6 + r.x * 4.0) + 5000)).xy * 2.0 - 1.0;
            look = mix(look, wild, mood.z);
            // They dance: all the same way with a hit, then back to the bugs.
            look = mix(look, vec2(cos(turn * 44.0), sin(turn * 44.0)), song * smoothstep(0.10, 0.45, kick));
            look *= 1.0 - max(max(mood.y, alarm), giant ? great.z : 0.0);
            look = vec2(cs * look.x - sn * look.y, sn * look.x + cs * look.y) * vec2(0.62, 0.46);
            vec3 g = vec3(look, sqrt(1.0 - dot(look, look)));
            vec3 gx = normalize(vec3(g.z, 0.0, -g.x)), gy = cross(g, gx);
            vec2 i = vec2(dot(n, gx), dot(n, gy));
            float d = length(i);
            float R = giant ? 0.42 : 0.40 + 0.12 * r.z;

            vec3 ball = mix(vec3(0.94, 0.90, 0.80), vec3(0.78, 0.30, 0.28), smoothstep(0.35, 1.0, r2));
            if (d < R + px * 2.0) {
                float a = atan(i.y, i.x);
                float deep = d / R;
                float fiber = 0.5 + 0.5 * wsin(a * 24.0 + 2.2 * wsin(a * 7.0 + r.x * 20.0) + deep * 5.0);
                if (giant) fiber = fiber * 0.6 + 0.4 * (0.5 + 0.5 * wsin(a * 71.0 + 3.0 * wsin(a * 13.0) - deep * 11.0 + t));
                vec3 iris = mix(tint.brg * 0.5 + tint * 0.6, tint, smoothstep(0.35, 0.75, deep)) * (0.42 + 0.75 * fiber);
                iris *= smoothstep(1.02, 0.80, deep) * 0.9 + 0.1;
                // Pupils: round, a cat's, a goat's
                float kind = giant ? 0.0 : r.z;
                vec2 slit = kind < 0.55 ? vec2(1.0) : kind < 0.8 ? vec2(2.7, 0.72) : vec2(0.75, 2.5);
                float wide = R * (0.34 + 0.14 * r.x + song * (0.30 * band + 0.26 * kick) + 0.16 * alarm - 0.12 * clamp(lamp.g, 0.0, 1.0));
                float pupil = smoothstep(-px, px * 1.5, length(i * slit) - wide);
                iris *= pupil;
                ball = mix(ball, iris * 1.25, smoothstep(R + px, R - px, d));
                // In the dark they shine by themselves.
                color = iris * (0.30 + 0.5 * alarm + song * (0.25 + 0.7 * band + 0.6 * kick)) * smoothstep(R + px, R - px, d);
            } else color = vec3(0.0);
            float lidShadow = smoothstep(0.0, giant ? 0.22 : 0.30, q.y - top) * 0.75 + 0.25;
            wetness = color + ball * glow * 0.92 * lidShadow * (0.35 + 0.65 * n.z);
            // The bug itself, mirrored in the wet
            vec2 l2 = seen - p;
            vec3 toBug = normalize(vec3(l2, giant ? 420.0 : 130.0));
            toBug.xy = vec2(cs * toBug.x - sn * toBug.y, sn * toBug.x + cs * toBug.y);
            float gloss = max(0.0, dot(n, normalize(toBug + vec3(0.0, 0.0, 1.0))));
            gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss;
            wetness += (giant ? gloss * gloss * gloss : gloss * gloss) * vec3(1.0, 0.97, 0.86) * (0.25 + 1.1 * min(1.0, lamp.g));
        }
        color = mix(flesh * glow, wetness, inside);
    }

    // News rolls over it as a bright ring.
    if (news.z >= 0.0) {
        float ring = (length(p - news.xy) - 1250.0 * news.z) / 60.0;
        color += (news.w > 1.5 ? vec3(1.0, 0.12, 0.2) : vec3(0.75, 1.0, 0.3)) * exp(-ring * ring) * 0.35 * smoothstep(4.2, 1.2, news.z);
    }

    // In the soft dark behind the text only a hint of it is left.
    color = color / (1.0 + 0.25 * max(color.r, max(color.g, color.b)));
    color *= 1.0 + song * 0.35 * kick;
    if (singer) { dark *= 0.25; show *= 0.35 + 0.65 * (1.0 - inside); }
    color = (mix(color, PAPER, dark) + show * (1.0 - 0.45 * dark)) * (1.0 - stops.z);
    fragColor = vec4(color, 1.0) * qt_Opacity;
}
