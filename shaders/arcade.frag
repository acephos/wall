#version 440
#extension GL_GOOGLE_include_directive : enable
#include "arcade.glsl"
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float song;
    float tint;
    float kick;
    float snap;
    float voice;
    float loud;
    float open;     // how far the portal is torn open; over 1 it bursts
    float rush;     // the big entrance: stars become streaks out of the portal
    float flash;
    float shake;
    float job;      // how far a build is, along the grass; -1 for none
    float alarm;    // somebody waits for an answer
    float lost;     // acephos is off: the portal has gone quiet
    float whale;    // x of the whale, -100 while there is none
    float shower;   // shooting stars, 0 to 1
    float level;    // the hero's, for the colour of the scarf
    float clock;    // 0: the clock stands small elsewhere
    vec4 low;
    vec4 high;
    vec4 digits;    // the time, digit by digit
    vec4 drop;      // and how far each is above its place
    mat4 who0;      // eight figures, a column each: x, y of the feet, cell in the picture (+ 100: mirrored), size
    mat4 who1;
    vec4 burst0;    // things that burst: x, y, seconds since, seed
    vec4 burst1;
    vec4 burst2;
};
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor; // alpha: how much of this is the portal's own light
layout(binding = 1) uniform sampler2D art;
layout(binding = 2) uniform sampler2D cover;

const vec3 SKY[8] = vec3[8](vec3(.024, .016, .070), vec3(.043, .027, .125), vec3(.075, .043, .200), vec3(.125, .063, .290),
                            vec3(.200, .086, .380), vec3(.310, .114, .440), vec3(.470, .157, .470), vec3(.700, .230, .450));
const vec3 GLOW[6] = vec3[6](vec3(.06, .02, .24), vec3(.22, .08, .62), vec3(.50, .16, .95), vec3(.95, .24, .82), vec3(.25, .86, 1.0), vec3(.93, 1.0, 1.0));

float dither; // of this point
float steps(float v, float n) { return floor(clamp(v, 0.0, 1.0) * n + dither) / n; }

float ridge(float x) { return 139.0 - floor(24.0 * noise1(x * 0.034 + 3.0) + 7.0 * noise1(x * 0.11)); }
float hill(float x) { return 168.0 - floor(12.0 * noise1(x * 0.045 + 11.0)); }

vec4 figure(vec2 p, vec4 w) { // x, y, cell, size
    if (w.w <= 0.0) return vec4(0.0);
    float n = floor(w.z + 0.5), turned = step(100.0, n);
    n -= 100.0 * turned;
    vec2 q = floor((p - floor(w.xy)) / w.w) + vec2(16.0, 24.0);
    if (turned > 0.5) q.x = 31.0 - q.x;
    if (q.x < 0.0 || q.y < 0.0 || q.x > 31.0 || q.y > 23.0) return vec4(0.0);
    return texelFetch(art, ivec2(q + vec2(mod(n, 8.0) * 32.0, floor(n / 8.0) * 24.0)), 0);
}

vec3 dye(vec3 c) { // the scarf by level: red, gold, green, blue, white hot
    if (distance(c, vec3(1.0, .231, .420)) > 0.03 && distance(c, vec3(.659, .110, .341)) > 0.03) return c;
    float dark = c.r > 0.8 ? 1.0 : 0.62;
    vec3 to = level < 3.0 ? vec3(1.0, .231, .420) : level < 5.0 ? vec3(1.0, .72, .20) : level < 7.0 ? vec3(.30, 1.0, .55) : level < 10.0 ? vec3(.35, .62, 1.0)
            : 0.6 + 0.4 * cos(6.283 * (t * 0.35 + vec3(0.0, 0.33, 0.67)));
    return to * dark;
}

// Pixels that fly apart: x, y, age, seed
float shards(vec2 p, vec4 b, out float heat) {
    heat = 0.0;
    if (b.z < 0.0 || b.z > 1.1 || distance(p, b.xy) > 58.0) return 0.0;
    for (int i = 0; i < 14; i++) {
        float h = hash1(b.w + float(i) * 1.7), a = 6.283 * hash1(b.w * 1.3 + float(i)), v = 16.0 + 44.0 * h;
        vec2 at = b.xy + vec2(cos(a), sin(a) - 0.6) * v * b.z * (1.0 - 0.32 * b.z) + vec2(0.0, 46.0 * b.z * b.z);
        vec2 d = abs(p - floor(at));
        float big = h > 0.6 ? 1.0 : 0.0;
        if (d.x <= big * 0.5 && d.y <= big * 0.5 && hash1(h * 9.0) > b.z * 0.8) { heat = h; return 1.0; }
    }
    return 0.0;
}

void main() {
    vec2 p = floor(qt_TexCoord0 * GRID);
    dither = bayer(p);
    p += floor(shake * vec2(sin(t * 71.0), cos(t * 93.0)) * 3.0 + 0.5);
    // Close to the tear whole rows slip aside now and then
    float slip = step(0.945 - 0.2 * rush, hash2(vec2(floor(p.y / 3.0), floor(t * 7.0)))) * smoothstep(118.0, 178.0, p.x) * step(p.y, GROUND) * min(open, 1.0);
    p.x += floor(slip * (hash2(vec2(floor(p.y / 3.0), 5.0)) - 0.5) * 18.0);

    vec2 toGate = p - GATE;
    float far = length(toGate * vec2(1.0, 0.72));
    float pulse = 0.88 + 0.12 * sin(t * 1.7) + 0.9 * kick * song;
    float power = min(open, 1.6) * pulse * mix(1.0, 0.22, lost);
    vec3 hue = mix(vec3(1.0), texture(cover, vec2(0.5, 0.45)).rgb * 1.9, 0.62 * tint);

    // ---- the sky
    float v = 6.6 * pow(clamp(p.y / 170.0, 0.0, 1.0), 1.75);
    vec3 col = SKY[int(min(7.0, floor(v + dither)))] * mix(vec3(1.0), hue, 0.6);
    vec2 cellAt = floor(p / 11.0), star = cellAt * 11.0 + floor(vec2(hash2(cellAt), hash2(cellAt + 7.3)) * 11.0);
    float bright = hash2(cellAt + 3.1);
    if (bright > 0.45 && p.y < 138.0) {
        float blink = sin(t * (0.6 + 2.2 * hash2(cellAt + 1.7)) + bright * 40.0);
        if (p == star) col += vec3(.75, .80, 1.0) * (0.30 + 0.45 * bright) * step(-0.75, blink);
        else if (bright > 0.965 && blink > 0.55 && abs(p.x - star.x) + abs(p.y - star.y) < 1.5) col += vec3(.35, .40, .62);
    }
    if (rush > 0.01) { // out of the portal, fast
        float a = atan(toGate.y, toGate.x), ray = floor(a * 26.0), len = length(toGate);
        float run = fract(hash1(ray) + t * (0.9 + hash1(ray + 4.0)) - len / 210.0);
        if (hash1(ray + 9.0) > 0.45 && run < 0.10 + 0.12 * rush) col = mix(col, GLOW[3 + int(hash1(ray + 2.0) * 2.99)], rush * step(dither, 1.0 - run * 5.0));
    }
    for (int i = 0; i < 2; i++) { // northern lights: each column stands for a band of the music
        float n = float(i), base = 62.0 + 26.0 * n + 9.0 * sin(p.x * 0.041 + t * 0.13 + n * 2.1) + 5.0 * sin(p.x * 0.10 - t * 0.21);
        float up = base - p.y, tall = 34.0 + 12.0 * n;
        if (up > -9.0 && up < tall) {
            int b = int(clamp(p.x / 22.5, 0.0, 7.0));
            float heard = b < 4 ? low[b] : high[b - 4];
            float ray = 0.45 + 0.55 * noise2(vec2(p.x * 0.31 + n * 40.0, t * 0.7));
            float glow = pow(1.0 - max(up, 0.0) / tall, 1.5) * smoothstep(-9.0, 5.0, up) * ray * (0.40 + 0.35 * noise1(p.x * 0.05 + t * 0.16 + n * 9.0) + 1.5 * heard * song);
            vec3 c = mix(vec3(.10, .95, .72), vec3(.55, .22, .98), max(up, 0.0) / tall);
            col += mix(c, c * hue, 0.7) * steps(glow * 0.64, 5.0);
        }
    }
    vec2 m = p - vec2(112.0, 25.0); // the moon
    if (dot(m, m) < 74.0) {
        float crater = step(length(m - vec2(-2.0, 2.0)), 2.3) + step(length(m - vec2(3.0, -3.0)), 1.6) + step(length(m - vec2(3.0, 4.0)), 1.2);
        col = mix(vec3(.93, .86, .74), vec3(.76, .66, .68), min(1.0, crater));
        if (length(m - vec2(3.4, -2.2)) > 8.4) col *= vec3(.72, .62, .80);
    }
    if (shower > 0.0) for (int i = 0; i < 7; i++) {
        float n = float(i), at = fract(shower * 3.0 + hash1(n) ), run = at * 1.7 - 0.2;
        vec2 head = vec2(30.0 + 190.0 * hash1(n + floor(shower * 3.0 + hash1(n)) * 7.0) - run * 110.0, -8.0 + run * 96.0), d = p - floor(head);
        float along = (d.x - d.y * 1.146) * 0.5; // up and to the right
        if (abs(d.x + d.y * 1.146) < 1.3 && along >= -0.5 && along < 15.0 && dither > along / 15.0) col = mix(vec3(1.0), vec3(.45, .75, 1.0), along / 15.0);
    }
    if (whale > -90.0) {
        vec2 q = p - floor(vec2(whale, 84.0 + 5.0 * sin(t * 0.8)));
        q.y -= floor(1.6 * sin(t * 2.2 - q.x * 0.10) * smoothstep(30.0, 0.0, q.x)); // its tail beats
        if (q.x >= 0.0 && q.y >= 0.0 && q.x < 60.0 && q.y < 28.0) { vec4 c = texelFetch(art, ivec2(q) + ivec2(48, 168), 0); if (c.a > 0.5) col = c.rgb * 0.82 + 0.05; }
    }

    // ---- the land, lit from the portal's side
    float lit = 0.0; // how much of the portal's light this takes
    float far1 = ridge(p.x), near1 = hill(p.x);
    if (p.y >= far1) {
        float deep = p.y - far1;
        col = mix(vec3(.082, .055, .235), vec3(.230, .105, .370), steps(deep / 40.0, 5.0)) * mix(vec3(1.0), hue, 0.4);
        lit = 0.30 + 0.9 * step(deep, 1.0 + 3.0 * step(0.5, ridge(p.x + 2.0) - far1));
        if (deep < 4.0 + 3.0 * hash1(floor(p.x / 2.0)) && far1 < 120.0) col = vec3(.62, .56, .86) * (0.75 + 0.25 * step(0.0, ridge(p.x + 1.0) - far1));
    }
    vec2 c = p - vec2(94.0, 130.0);
    if (c.x >= 0.0 && c.y >= 0.0 && c.x < 44.0 && c.y < 40.0) {
        vec4 s = texelFetch(art, ivec2(c) + ivec2(0, 168), 0);
        if (s.a > 0.5) {
            col = s.rgb * 0.62; lit = 0.22 + 0.7 * step(0.30, s.r) * step(s.r, 0.5);
            if (s.r > 0.9) { col = s.rgb; float on = hash2(floor(c / 3.0) + floor(t * 0.12)); col *= on > 0.24 ? 0.86 + 0.14 * sin(t * 5.0 + on * 60.0) + 0.5 * loud * song : 0.3; lit = 0.0; }
        }
    }
    float mist = noise2(vec2(p.x * 0.028 - t * 0.12, p.y * 0.14)) * smoothstep(145.0, 163.0, p.y);
    if (steps(mist * 0.55, 4.0) > 0.25) col = mix(col, vec3(.40, .20, .55) * mix(vec3(1.0), hue, 0.5), 0.35);
    if (p.y >= near1) { col = vec3(.070, .040, .185); lit = 0.16 + 0.9 * step(p.y - near1, 0.5); }
    for (int i = -1; i <= 1; i++) { // pines, swaying
        float n = floor(p.x / 9.0) + float(i), tall = 13.0 + floor(15.0 * hash1(n + 2.0)), foot = 183.0 - floor(4.0 * hash1(n + 5.0));
        if (hash1(n + 8.0) < 0.30 || (n > 9.5 && n < 15.5 && hash1(n) < 0.7)) continue;
        float up = foot - p.y;
        float x = n * 9.0 + 4.0 + floor(4.0 * hash1(n)) + floor(up / tall * (1.1 * sin(t * 0.8 + n) + 2.6 * (low.x + low.y - 0.4) * song * sin(t * 3.1 + n)) + 0.5);
        float half1 = floor((tall - up) * 0.30 + 1.5 * fract((tall - up) / 5.0));
        if (up >= 0.0 && up < tall && abs(p.x - x) <= half1) {
            col = mix(vec3(.030, .055, .150), vec3(.050, .120, .200), step(x, p.x) * step(0.5, dither));
            lit = p.x - x > half1 - 1.5 ? 0.85 : 0.10;
        }
    }

    // ---- the clock, standing in the sky
    if (clock > 0.5) {
        for (int i = 0; i < 4; i++) {
            float right = mod(float(i), 2.0), below = floor(float(i) / 2.0);
            vec2 q = p - vec2(14.0 + 36.0 * right, 26.0 + 48.0 * below - floor(drop[i]));
            vec2 s = q - vec2(2.0, 2.0); // its shadow
            ivec2 from = ivec2(int(digits[i]) * 32, 76 + int(below) * 44);
            if (q.x >= 0.0 && q.y >= 0.0 && q.x < 30.0 && q.y < 42.0) {
                vec4 g = texelFetch(art, from + ivec2(q), 0);
                if (g.a > 0.5) { col = g.rgb; col += vec3(.20, .30, .34) * step(0.985, fract((q.x + q.y) / 180.0 - t * 0.11)); lit = 0.0; continue; }
            }
            if (s.x >= 0.0 && s.y >= 0.0 && s.x < 30.0 && s.y < 42.0 && texelFetch(art, from + ivec2(s), 0).a > 0.5) { col *= 0.28; lit *= 0.3; }
        }
    }

    // ---- the ground, and the dark below it where the words are
    float blade = GROUND - floor(3.2 * pow(hash1(p.x + 0.5), 2.0) * (1.0 + 0.8 * kick * song));
    if (p.y >= blade) {
        float deep = p.y - GROUND;
        if (deep < 2.0) col = deep < 0.0 ? vec3(.28, 1.0, .70) : vec3(.16, .80, .62);
        else if (deep < 4.0) col = vec3(.07, .42, .47);
        else col = mix(vec3(.110, .072, .235), vec3(.040, .028, .098), steps((deep - 4.0) / 15.0, 4.0)) * (hash2(floor(p / 2.0)) > 0.86 && deep < 12.0 ? 1.7 : 1.0);
        lit = deep < 4.0 ? 0.5 : 0.35 * step(deep, 12.0);
        if (job >= 0.0 && deep < 2.0 && p.x >= 14.0) { // a build runs along the grass
            float done = (p.x - 14.0) / 152.0;
            if (done < job) col = deep < 1.0 ? vec3(1.0, .95, .62) : vec3(1.0, .74, .22);
            if (abs(done - fract(t / 2.4) * max(job, 0.12)) < 0.02) col = vec3(1.0);
        }
        if (deep >= 19.0) { // bricks, barely there
            vec2 b = vec2(p.x + 10.0 * mod(floor(p.y / 8.0), 2.0), p.y);
            float edge = max(step(mod(b.y, 8.0), 0.5), step(mod(b.x, 20.0), 0.5));
            col = vec3(.034, .024, .086) + vec3(.017, .012, .040) * edge * step(0.35, hash2(floor(vec2(b.x / 20.0, b.y / 8.0))));
        }
    }

    // ---- light from the portal on all of it
    float reach = power / (1.0 + pow(far / 46.0, 2.0)) * smoothstep(GROUND + 16.0, GROUND - 6.0, p.y);
    float side = 0.5 + 0.5 * sin(t * 0.7);
    vec3 beam = mix(vec3(.72, .26, 1.0), vec3(.20, .86, 1.0), side) * mix(vec3(1.0), hue, 0.35);
    beam = mix(beam, vec3(1.0, .30, .25), alarm * (0.5 + 0.5 * sin(t * 4.0)) * 0.7);
    col += beam * steps(reach * lit * 1.15, 6.0);
    float own = 0.0;

    // ---- the portal
    if (open > 0.01) {
        vec2 q = toGate / (vec2(31.0, 57.0) * open);
        float a = atan(q.y, q.x);
        float r = length(q) * (1.0 + 0.055 * sin(a * 5.0 + t * 2.6) + 0.04 * sin(a * 9.0 - t * 3.9) + (0.05 + 0.10 * rush) * sin(a * 17.0 + t * 7.0) * (0.4 + kick * song + rush));
        if (r < 1.0) {
            float z = 1.0 / (r + 0.16);
            float arm = sin(a * 3.0 + z * 4.4 + t * (2.1 + 5.0 * rush));
            float arm2 = sin(a * 7.0 + z * 7.0 + t * 3.3);
            float g = 0.44 + 0.36 * arm + 0.10 * arm2 + 0.30 * pow(r, 6.0) - 0.60 * smoothstep(0.46, 0.05, r);
            g = mix(g, 0.10 + 0.10 * arm, lost);
            col = GLOW[int(clamp(floor(g * 5.0 + dither * 0.9), 0.0, 5.0))] * mix(vec3(1.0), hue, 0.35);
            float ring = fract(z * 0.5 - t * 0.55), spoke = floor(a * 11.0); // sparks that come up out of the depth
            if (hash1(spoke + floor(z * 0.5 - t * 0.55) * 13.0) > 0.86 && ring < 0.30 && r > 0.12 && lost < 0.5) col = vec3(1.0);
            own = 1.0;
        } else if (r < 1.085) { col = mix(vec3(.90, 1.0, 1.0), vec3(.45, .30, .70), lost * 0.8); own = 1.0; }
        else if (r < 1.17 && dither > 0.35) { col = mix(vec3(.30, .85, 1.0), vec3(.95, .28, .85), step(0.0, sin(a * 4.0 + t * 2.0))) * (1.0 - 0.6 * lost); own = 1.0; }
        else {
            float halo = steps(0.62 * power * exp(-(r - 1.0) * 2.0), 6.0) * step(p.y, GROUND);
            col += beam * halo * 0.62;
            own = max(own, halo * 1.5);
        }
        for (int i = 0; i < 22; i++) { // stray pixels leak out
            float n = float(i), life = fract(hash1(n) + t * (0.05 + 0.07 * hash1(n + 3.0)) * (1.0 + 3.0 * rush));
            float turn = floor(hash1(n) + t * (0.05 + 0.07 * hash1(n + 3.0)) * (1.0 + 3.0 * rush));
            float b = 6.283 * hash1(n + turn * 3.7);
            vec2 at = GATE + vec2(cos(b) * 31.0, sin(b) * 57.0) * min(open, 1.0) * 1.05 + vec2(-1.0, 0.2) * life * (24.0 + 74.0 * hash1(n + 6.0)) * (1.0 + rush)
                    + vec2(3.0 * sin(t * 1.3 + n), -14.0 * life + 4.0 * sin(t * 0.9 + n * 2.0));
            vec2 d = p - floor(at);
            float big = hash1(n + 1.0) > 0.7 ? 2.0 : 1.0;
            if (d.x >= 0.0 && d.y >= 0.0 && d.x < big && d.y < big && life < 0.72 + 0.28 * dither && p.y < GROUND && lost < 0.5) {
                col = hash1(n + 2.0) > 0.5 ? vec3(.40, .95, 1.0) : vec3(1.0, .42, .88);
                own = 1.0;
            }
        }
    }

    // ---- who is about
    for (int i = 0; i < 8; i++) {
        vec4 w = i < 4 ? who0[i] : who1[i - 4];
        vec4 s = figure(p, w);
        if (s.a > 0.5) {
            col = i == 0 ? dye(s.rgb) : s.rgb;
            col += beam * min(reach, 1.0) * 0.16 * step(0.12, s.g);
        }
    }
    float heat;
    if (shards(p, burst0, heat) > 0.5) col = mix(vec3(1.0, .85, .35), vec3(1.0, .40, .85), step(0.5, fract(heat * 7.0)));
    if (shards(p, burst1, heat) > 0.5) col = mix(vec3(.55, 1.0, .70), vec3(1.0), step(0.6, fract(heat * 7.0)));
    if (shards(p, burst2, heat) > 0.5) col = mix(vec3(.45, .95, 1.0), vec3(1.0, .95, .60), step(0.5, fract(heat * 7.0)));

    if (flash > 0.0) col = mix(col, vec3(1.0, .97, 1.0), step(dither, flash));
    fragColor = vec4(clamp(col, 0.0, 1.0), min(own, 1.0)) * qt_Opacity;
    if (qt_Opacity >= 1.0) fragColor = vec4(clamp(col, 0.0, 1.0), min(own, 1.0));
}
