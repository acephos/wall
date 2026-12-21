// What the camera sees. Drawn in parts, as one program for all of it is too long
// for omace's chip to run at full width. Each says what it has in it: LAKE if it
// lies below the horizon, LAND if there is some (on the lake, a shore), FALL.
layout(location = 0) in vec2 at;
layout(location = 1) flat in vec3 hue;
layout(location = 2) flat in vec3 hue2;
layout(location = 3) flat in vec3 lights;
layout(location = 4) in vec4 hems;
layout(location = 5) in vec4 glows;
layout(location = 6) in vec4 falls;
layout(location = 7) in vec4 last;
layout(location = 8) in vec2 swell;
layout(location = 0) out vec4 fragColor;
layout(binding = 2) uniform sampler2D grain;  // noise: three plain kinds, mipmapped
layout(binding = 4) uniform sampler2D lit;    // what moon, left and right sky do to the land; where it is
layout(binding = 5) uniform sampler2D tone;   // its color; how much of it the haze leaves
layout(binding = 6) uniform sampler2D life;   // how far trees lean, which tree, and stars
layout(binding = 7) uniform sampler2D litBelow;  // the same land seen from below the water, for its reflection
layout(binding = 8) uniform sampler2D toneBelow;
layout(binding = 9) uniform sampler2D flow;   // the fall: covering, and seconds on the way
layout(binding = 11) uniform sampler2D words; // what is sung: light in the sky
layout(binding = 10) uniform sampler2D bed;   // meters off the middle, how hard it lands, its light

const vec4 SHEET = vec4(110.0, 220.0, 520.0, 750.0); // as AREA in model/water.py

const vec3 LOOK = vec3(0.30, 0.59, 0.11);
const float GLOW = 0.8; // how strong the light of the lake and the fall is, all of it
vec3 curtain(float size, float y, float grown, float hem, float glow, float fall) {
    float up = (hem - y) / size, high = (hem - y) * fall * (1.45 - 0.9 * grown);
    // A soft bright hem, and above it rays that fade far up into the other color
    float rise = smoothstep(-28.0, 24.0, up), low_ = exp(-max(up, 0.0) / 34.0), tall = exp(-max(high, 0.0) * 1.2);
    vec3 clear = hue * (0.45 / (0.18 + dot(hue, LOOK))); // as bright to the eye whatever the color
    vec3 core = mix(clear, vec3(0.85, 0.95, 0.85), 0.20 - 0.12 * tint);
    return rise * glow * (core * low_ * (0.16 + 0.40 * grown) * (1.0 + 0.7 * song) + mix(clear, hue2 * 1.2, smoothstep(0.10, 1.7, high)) * tall * (0.08 + 0.25 * grown) * (1.0 + 0.5 * song));
}
vec3 curtains(vec2 p) { // shaders/aurora.glsl has hung them
    // Light wells up and dies in them, nowhere the same from foot to top
    float x = p.x * 0.00055, y = p.y, g = 0.6 * texture(grain, vec2(x - t * 0.0013, y * 0.0011 + t * 0.0022)).r + 0.4 * texture(grain, vec2(x * 3.1 + t * 0.0021, y * 0.0019 + t * 0.0040)).g;
    g = smoothstep(0.22, 0.78, g);
    vec3 c = curtain(1.45, y, g, hems.x, glows.x, falls.x) + curtain(1.05, y, g, hems.y, glows.y, falls.y) + curtain(0.76, y, g, hems.z, glows.z, falls.z)
           + curtain(0.54, y, g, hems.w, glows.w, falls.w) + curtain(0.38, y, g, last.x, last.y, last.z);
    float a = (y - 300.0) / 300.0;
    c += (hue * 0.75 + hue2 * 0.25) * last.w * 0.007 * exp(-a * a); // the air around them glows too
    return c / (1.0 + 0.30 * max(c.r, max(c.g, c.b)));
}
vec3 plain(vec2 p) {
    float e = clamp((HY - p.y) / HY, 0.0, 1.0);
    float west = exp(-pow((p.x - 2250.0) / 1500.0, 2.0)); // the last of the day, behind the far shore
    vec3 c = mix(vec3(0.0085, 0.0150, 0.0280), vec3(0.0009, 0.0018, 0.0052), smoothstep(0.0, 0.75, e));
    c += west * exp(-e * 8.5) * vec3(0.034, 0.018, 0.015) + west * exp(-e * 4.2) * vec3(0.006, 0.007, 0.016);
    return c;
}
vec3 sky(vec2 p) {
    float e = clamp((HY - p.y) / HY, 0.0, 1.0);
    vec3 c = plain(p);
    // The Milky Way, and thin cloud low over the land
    float b = (p.y - 330.0 + 0.22 * (p.x - 1500.0)) / 190.0, n = texture(grain, p * vec2(0.00062, 0.00078) + 0.2).r, m = texture(grain, p * vec2(0.0023, 0.0026)).b;
    c += exp(-b * b) * smoothstep(0.30, 0.85, 0.55 * n + 0.45 * m) * vec3(0.0060, 0.0064, 0.0092);
    float veil = smoothstep(0.46, 0.86, 0.6 * texture(grain, vec2(p.x * 0.00028 - t * 0.0006, p.y * 0.0017)).g + 0.4 * m) * smoothstep(0.02, 0.22, e) * smoothstep(0.78, 0.35, e);
    c += veil * (vec3(0.0022, 0.0030, 0.0046) + (hue * lights.x + hue2 * lights.y) * 0.0045);
    return c;
}
vec3 written(vec2 p) {
    vec2 q = (p - board.xy) / board.zw;
    if (sung <= 0.0 || level < 0.5) return vec3(0.0);
    vec2 e = smoothstep(vec2(-0.02, -0.16), vec2(0.03, 0.05), q) * smoothstep(vec2(1.02, 1.16), vec2(0.97, 0.95), q);
    q = clamp(q, 0.0, 1.0);
    vec3 tone = mix(vec3(0.80, 0.88, 1.0), hue, 0.16);
    vec4 a = texture(words, q), b = textureLod(words, q, 3.6), c = textureLod(words, q, 5.2);
    return e.x * e.y * sung * (a.rgb * a.rgb * tone * 0.74 + (b.rgb * 0.07 + c.rgb * 0.10) * (hue * 0.8 + 0.08) * (0.6 + 0.9 * voice));
}
vec3 haze(vec2 p) { return plain(vec2(p.x, HY - 40.0)) * vec3(0.14, 0.17, 0.20) + (hue * lights.x * smoothstep(2200.0, 300.0, p.x) + hue2 * lights.y * smoothstep(900.0, 2900.0, p.x)) * 0.022; }

vec3 land(vec4 l, vec4 c, vec2 p) {
    vec3 v = l.rgb / max(l.a, 0.004); v *= v;
    // Deep night: a thin moon, and the aurora, which may brighten with the music but never turns it to day
    vec3 light = v.r * vec3(0.36, 0.46, 0.66) * lights.z * 0.15 + (v.g * hue * min(lights.x, 0.8) + v.b * hue2 * min(lights.y, 0.8)) * 0.07;
    light += GLOW * hue * (0.08 + 0.30 * song * (low.x + 0.6 * kick)) * exp(-max(HY - p.y, 0.0) / 38.0) * v.r; // the glowing lake lights its shore
    light = light * light / (light + mix(0.012, 0.06, level)) * mix(1.15, 0.85, level); // what is barely lit falls into shadow; only what the light finds shows. The cliff on the tall wall faces away from the light, so its shadows are gentler
    float clear = c.a;
    vec3 k = c.rgb / max(clear, 0.004);
    return mix(haze(p), light * k * 0.95, smoothstep(0.0, 1.0, clear));
}

// A ring that runs out over the lake from one place: how the water tips there
vec2 ring(vec2 p, vec2 from, float age, float speed, float wave, float spread) {
    vec2 d = p - from; float r = length(d) + 0.001, x = r - speed * age, s = spread * (0.6 + age);
    float k = x / s;
    if (abs(k) > 2.8) return vec2(0.0);
    return d / r * exp(-k * k) * cos(x * 6.2831853 / wave);
}

void main() {
    vec2 p = at, uv = (p - box.xy) / box.zw;
    vec3 col, deeper = vec3(0.0);
#if !defined(FALL) && defined(LAND)
    if (level < 0.5 && p.x > PATCH.x && p.x < PATCH.z && p.y > PATCH.y && p.y < PATCH.w) discard;
#endif

#ifdef LAND
    // Trees lean with the wind, and swing as the drums strike them
    vec4 f = uv.y < 1.0 ? texture(life, uv) : vec4(0.0);
    float lean = 0.0;
    if (f.r > 0.004) {
        float ph = f.g * 6.2831853, gust = texture(grain, vec2(p.x * 0.00022 - t * 0.021, 0.37)).r;
        float own = bandAt(0.15 + 0.7 * f.g);
        lean = (gust - 0.35) * 0.9 + 0.17 * sin(spin(1.5 + f.g * 0.7) + ph) + 0.06 * sin(spin(4.3) + ph * 3.0 + p.y * 0.05);
        lean += song * (0.62 * mix(drum.y, drum.z, f.g) + 0.30 * drum.w + 0.34 * own * sin(spin(4.4 + 1.6 * f.g) + ph) + 0.10 * snap * sin(spin(23.0) + ph * 5.0));
        lean *= f.r * 34.0;
    }
    vec2 us = uv - vec2(lean, -abs(lean) * 0.10) / box.zw;
    vec4 l = uv.y < 1.0 ? texture(lit, us) : vec4(0.0);
#else
    vec4 l = vec4(0.0);
#endif

    if (l.a < 0.996) {
#ifndef LAKE
        {
            float s = f.b; s *= s;
            float blink = 0.75 + 0.5 * texture(grain, p * 0.013 + vec2(t * 0.011, t * 0.007)).b;
            vec3 a = curtains(p);
            if (level > 0.5 && sung > 0.0) a *= 1.0 - 0.20 * sung * smoothstep(620.0, 480.0, p.y) * smoothstep(1250.0, 1650.0, p.x) * smoothstep(3180.0, 2780.0, p.x);
            col = sky(p) + a + s * blink * 0.75 * vec3(0.85, 0.92, 1.0) * (1.0 - min(0.55, 1.6 * max(a.r, max(a.g, a.b))));
        }
#else
        {
            // ---- the lake: where on it this is, how it tips there, and what it shows
            float down = p.y - HY, dist = EYE * F / down;
            vec2 w = vec2((p.x - CX) / F * dist, dist);
            float foot = dist * dist / (F * EYE); // how much of it, away from us, one pixel holds
            float far = 1.0 / (1.0 + foot * 0.9);
            vec2 n = vec2(0.0);
            n += (texture(grain, w * 0.016 + vec2(t * 0.0060, t * 0.0085)).rg - 0.5) * 0.020;
            n += (texture(grain, w * 0.047 - vec2(t * 0.0130, t * 0.0090)).gr - 0.5) * 0.020 * far;
            n += (texture(grain, w * 0.140 + vec2(-t * 0.026, t * 0.033)).rg - 0.5) * 0.016 * far * far * 0.7;
            // Always, from the fall
            vec2 q = w - PLUNGE; float r = length(q);
            float near = exp(-r / 34.0);
            n += swell;
            vec2 calm = n;
            float spread = exp(-r / 170.0) * smoothstep(0.0, 6.0, r) * smoothstep(420.0, 300.0, r); // how much of the fall's push is left here
            float ang = 0.0;
            if (spread > 0.04) {
                ang = atan(q.y, q.x); float go = r - t * 2.2; // boils and chop that ride outward
                vec3 c1 = texture(grain, vec2(ang * 0.45, go * 0.11)).rgb, c2 = texture(grain, vec2(ang * 1.15 + 0.065, go * 0.31 - t * 0.2)).grb;
                vec2 chop = (c1.xy - 0.5) * 0.9 + (c2.xy - 0.5) * 0.6;
                float broken = smoothstep(0.25, 0.75, c1.z); // the rings come apart in places, as they go
                n += (chop * 0.060 + q / r * 0.040 * sin(go * 0.9) * broken) * spread;
            }
            vec3 leapLight = vec3(0.0); // a fish of light, leaping to the music, lights the water under it
            for (int j = 0; j < 4; j++) { vec2 L = leapOf(j); if (L.x < 0.0) continue; // a fish leaves the water, and falls back in a meter and a half on
                float Y = leapY(L.y), way = leapWay(L.y), g = L.x - 0.95; vec2 o = vec2((leapX(L.y) - CX) / F * Y, Y);
                vec2 off_ = w - o; if (dot(off_, off_) > 64.0) continue; // nothing of it reaches this far
                float end_ = smoothstep(3.5, 2.6, L.x); // World.qml lets a leap go at 3.5 s: its rings are gone by then
                n += ring(w, o, L.x - 0.10, 0.9, 0.30, 0.18) * 0.10 * exp(-L.x * 0.9) * step(0.10, L.x) * end_;
                if (g > 0.0) n += ring(w, o + vec2(way * 1.36, 0.0), g, 0.9, 0.32, 0.20) * 0.14 * exp(-g * 0.9) * end_;
                if (song > 0.0 && L.x < 1.6) {
                    float a_ = L.x - 0.10, high_ = max(-0.30 + 4.2 * a_ - 4.9 * a_ * a_, 0.0);
                    vec2 d = (w - o - vec2(way * 1.6 * a_, 0.0)) / (0.8 + 1.3 * high_); d.y *= 0.35; // a long glint toward us, as light on water lies
                    leapLight += leapNeon(L.y) * exp(-dot(d, d)) * smoothstep(0.0, 0.15, L.x) * smoothstep(1.6, 1.0, L.x) * (0.5 + 0.5 / (1.0 + high_));
                }
            }
            float up = clamp(down / sqrt(down * down + F * F) - n.y * 0.9, 0.0, 1.0), k = 1.0 - up, k2 = k * k;
            float mirror = 0.02 + 0.98 * k2 * k2 * k;
            // The light in the water, under its surface
            float bass = song * (0.95 * low.x * low.x + 0.20 * low.y + 0.45 * kick);
            float stir = clamp(length(n - calm) * 14.0, 0.0, 1.0) + near * 0.8 + spread * 0.55;
            vec2 wv = w + n * 30.0; // the light in the water, bent by the waves
            float v1 = texture(grain, wv * 0.0125 + vec2(t * 0.0016, -t * 0.0012)).r, v2 = texture(grain, wv * 0.0290 + vec2(-t * 0.0030, t * 0.0022) + v1 * 0.10).g;
            float thread = max(1.0 - abs(v1 * 1.1 + v2 * 0.9 - 1.0) * 10.0, 0.0); thread *= thread * thread;
            // The bed glows, and is seen through the water. It shelves up to the banks (where land is near
            // on the map) and falls away to some 8 m out in the lake. Seen from above, the waves bend it more
            // the deeper it lies; the water dims it along the way the light comes up, and softens it.
            float shelf = uv.y < 1.0 ? textureLod(lit, uv, 4.0).a * 0.6 + textureLod(lit, uv, 6.0).a * 0.8 : 0.0;
            float depth = mix(4.0, 0.30, smoothstep(0.0, 0.50, shelf)) + 5.0 * near; // meters
            float cosI = EYE / sqrt(EYE * EYE + dist * dist), sinT = sqrt(1.0 - cosI * cosI) / 1.33;
            float path = depth / sqrt(1.0 - sinT * sinT); // the way up through the water, as it is bent at the surface
            vec2 wb = w + n * (3.0 + 9.0 * depth) * dist / EYE * 0.08; // where on the bed this is, through the waves
            float soft = log2(1.0 + depth * 0.6); // the deeper, the more the water blurs it
            float pebble = texture(grain, wb * 0.42, soft).b, vein = texture(grain, wb * 0.11 + vec2(t * 0.0009, -t * 0.0007), soft * 0.7).r;
            vein = max(1.0 - abs(vein * 2.0 - 1.0) * 5.0, 0.0); vein *= vein; // veins of brighter light in the bed
            float stones = smoothstep(0.40, 0.60, pebble); // stones, with dark silt between
            float bedGlow = (0.12 + 0.88 * stones) * (0.30 + 2.2 * vein) * exp(-path * 0.16);
            float spark = texture(grain, wv * 0.21 + vec2(t * 0.011, -t * 0.008)).b * texture(grain, wv * 0.083 - vec2(t * 0.006, t * 0.004)).r;
            spark = smoothstep(0.34, 0.62, spark) * far;
            float pulse = 0.0; // every drum sends a ring of light out over the lake from under the fall
            if (song > 0.0) for (int i = 0; i < 4; i++) { float age = rings0[i]; if (age < 0.0) continue; float x = (r - 45.0 * age) / (6.0 + 10.0 * age); pulse += exp(-x * x) * exp(-age * 0.8) * smoothstep(0.0, 0.1, age); }
            pulse *= song;
            float through = (1.0 - mirror) * 1.35; // light from under the surface gets out where it is not reflected
            vec3 tone_ = mix(hue, hue2, 0.30 * smoothstep(0.4, 0.7, v2));
            vec3 glow = (tone_ * 0.75 * thread * (0.30 + 0.60 * bass + 1.4 * stir + 2.2 * pulse) + vec3(0.35, 0.48, 0.55) * thread * thread * (0.08 + 0.4 * bass)
                    + tone_ * spark * (0.04 + thread) * (0.5 + 2.5 * stir + 0.8 * bass)
                    + mix(hue, hue2, 0.25) * bedGlow * (0.045 + 0.40 * bass + 0.70 * pulse)) * through * 0.55 * smoothstep(0.0, 90.0, down);
            // The aurora overhead comes down into the water too: bent at the surface it lies in wavering
            // bands under where it hangs, and lights the stones of the bed
            float cau = smoothstep(0.30, 0.85, 0.55 * v1 + 0.45 * v2);
            glow += (hue * 0.75 + hue2 * 0.25) * last.w * (0.0030 + 0.010 * cau + 0.012 * stones * exp(-path * 0.20)) * through * smoothstep(0.0, 60.0, down);
            // Foam and spray drift out from under the fall
            if (spread > 0.06 && r < 75.0) {
                // Foam stays at the fall's foot: a few streaks of it tear away, gone within some 60 m
                vec3 sv = texture(grain, vec2(ang * 3.2, r * 0.010 - t * 0.018)).rgb;
                float foam = smoothstep(0.62, 0.86, sv.g * sv.r * 1.9) * spread * smoothstep(5.0, 25.0, r) * smoothstep(70.0, 30.0, r), c2 = sv.b;
                float boil = 0.0;
                if (r < 80.0) { // lather: cells of foam that boil up under the fall and drift outward, tearing apart
                    float c1 = texture(grain, vec2(ang * 0.56, (r - t * 1.6) * 0.22)).b; c2 = texture(grain, q * 0.16 + vec2(t * 0.02, -t * 0.03) + c1 * 0.3).r;
                    float cells = smoothstep(0.38, 0.62, 0.55 * c1 + 0.45 * c2); boil = exp(-r * r / 90.0);
                    foam = max(foam, clamp(boil * (0.55 + 0.8 * c2) + near * cells * (1.0 - smoothstep(0.0, 70.0, r)) * 0.9, 0.0, 1.0));
                }
                vec3 lather = vec3(0.085, 0.10, 0.12) * (0.7 + 0.6 * c2) + hue * (0.10 + 0.25 * song * (low.x + kick) * boil);
                glow = glow * (1.0 - 0.85 * foam) + lather * foam * 0.85; // over the dark water, lather adds its light
            }
            deeper = glow; // added at the end: dimmed less than the surface behind what is written, and none over the land
            // A mirror tipped by n shows what is twice as far from level
            // about the far shore's own waterline, where the plates put the horizon (a little above HY)
            float H2 = level > 0.5 ? 784.0 : 858.0;
            vec2 m = vec2(p.x + n.x * F * 0.30, 2.0 * H2 - p.y - n.y * F * 1.6);
            m.y = H2 - max(abs(H2 - m.y), 3.0);
            vec2 b = (m - box.xy) / vec2(box.z, HY + 12.0 - box.y);
            vec3 shown = vec3(0.0), said = written(m), aur = vec3(0.0);
            b.x = 1.0 - abs(1.0 - abs(b.x));
            vec4 lb = texture(litBelow, b) * step(0.0, b.y);
            if (lb.a < 0.996) {
                // The aurora's rays stand upright, so in the water they hang down in long columns; the waves
                // break them into strokes that shiver up and down, and smear them along the way we look
                vec2 ma = vec2(m.x - n.x * F * 0.18, m.y + (texture(grain, vec2(p.x * 0.004, p.y * 0.0009 - t * 0.010)).g - 0.5) * 60.0);
                aur = curtains(ma) * (1.0 - lb.a);
                shown = plain(m) * (1.0 - lb.a);
            }
            if (lb.a > 0.004) shown += land(lb, texture(toneBelow, b), m) * lb.a;
            shown += said * 0.45 * smoothstep(1330.0, 1190.0, p.y);
            vec3 deep = vec3(0.0012, 0.0026, 0.0040) + hue * 0.0045 + hue2 * 0.0012; // the water itself has the cover's color
            // Water gives back what lies low over it as well as a mirror; only what is under the surface is dark
            col = mix(deep, shown * 0.55, mirror) + aur * (0.26 + 2.2 * mirror) + leapLight * song * 0.30;
            // Where the sky catches a slope just so
            float glint = smoothstep(0.018, 0.050, n.y + 0.5 * n.x) * far;
            col += (hue * lights.x + hue2 * lights.y * 0.6) * glint * 0.035;
        }
#endif
    } else col = vec3(0.0);
#ifdef LAND
    vec4 tn = vec4(1.0);
    if (l.a > 0.004) { tn = texture(tone, us); col = mix(col, land(l, tn, p), l.a); }
    // Mist lies on the far water where it meets the far shore, in two banks: a far one hugging the shore in
    // small slow puffs and rising in wisps before the woods, and a nearer one lower down, in larger billows
    // that drift faster, as nearer things seem to. Each folds and rolls along at its own pace, and their tops
    // catch the light. Only what stands far off is behind them.
    float line_ = level > 0.5 ? 792.0 : 866.0;
    for (int b_ = 0; b_ < 2; b_++) {
        float near_ = float(b_), dy = p.y - line_ - near_ * (level > 0.5 ? 78.0 : 52.0);
        float lay = dy < 0.0 ? exp(dy / mix(24.0, 18.0, near_)) : exp(-dy * dy / (2.0 * mix(30.0, 44.0, near_) * mix(30.0, 44.0, near_)));
        if (lay < 0.015) continue;
        float sc = mix(1.5, 0.6, near_), go = mix(0.7, 1.8, near_);
        vec2 m0 = vec2(p.x * 0.0011, dy * 0.0105) * sc + near_ * vec2(0.37, 0.61);
        float w1 = texture(grain, m0 * 0.55 + vec2(t * 0.0021, -t * 0.0007) * go).r, w2 = texture(grain, m0 * 0.5 - vec2(t * 0.0013, 0.0) * go).g;
        vec2 mw = m0 + (vec2(w1, w2) - 0.5) * 0.5; // the banks fold over
        float b1 = texture(grain, mw * 0.8 + vec2(-t * 0.0034, t * 0.0008) * go).g, b2 = texture(grain, mw * 1.9 + vec2(t * 0.0052, 0.0) * go).b, b3 = texture(grain, mw * 4.3 - vec2(t * 0.0080, t * 0.002) * go).r;
        float puff = smoothstep(0.26, 0.76, b1 * 0.55 + b2 * 0.30 + b3 * 0.15);
        float thick = (0.10 + 0.9 * puff * puff) * (dy < 0.0 ? 0.45 + 0.55 * puff : 1.0); // above the shore only the puffs rise
        float m = (1.0 - exp(-mix(0.75, 0.40, near_) * thick * lay)) * mix(1.0, smoothstep(0.96, 0.87, tn.a), l.a);
        vec3 mist = haze(p) * (1.7 + 1.1 * smoothstep(0.45, 0.9, b2 * 0.6 + b3 * 0.4)) * mix(1.0, 0.8, near_) + vec3(0.010, 0.013, 0.018);
        col = mix(col, mist, min(m, mix(0.28, 0.14, near_))); // thin: the far shore always shows through
    }
#endif

#ifdef FALL
    // ---- the fall. Every place on it knows how long the water took to get there,
    // so a pattern in time runs down it as fast as the water does.
    vec3 wet = vec3(0.40, 0.48, 0.60) * 0.45 * lights.z + hue * lights.x * 0.23 + hue2 * lights.y * 0.10;
    vec2 q = (p - SHEET.xy) / SHEET.zw;
    if (level < 0.5 && q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
        ivec2 sz = textureSize(flow, 0), ip = ivec2(q * vec2(sz));
        vec4 a = texelFetch(flow, ip, 0), c = texelFetch(bed, ip, 0);
        if (a.r > 0.004) {
            float s = (a.g * 255.0 * 256.0 + a.b * 255.0) / 65535.0 * 64.0 - t, o = (c.r - 0.5) * 64.0;
            float n1 = texture(grain, vec2(o * 0.060, s * 0.200)).r, n2 = texture(grain, vec2(o * 0.170 + 0.3, s * 0.31 + n1 * 0.10)).g;
            float n3 = texture(grain, vec2(o * 0.42, s * 0.47 + 0.6)).b, n4 = texture(grain, vec2(o * 0.034 + 0.1, s * 0.66)).g;
            float body = 0.36 * n1 + 0.34 * n2 + 0.16 * n3 + 0.14 * n4;
            float fine = texture(grain, vec2(o * 1.30 + 0.17, s * 0.11)).g * texture(grain, vec2(o * 0.55 + 0.6, s * 0.05)).r; float streak = smoothstep(0.30, 0.62, fine * 1.4) * smoothstep(0.30, 0.75, body);
            // A drum sends more water down, and it can be seen falling
            float surge = 0.0;
            for (int i = 0; i < 8; i++) {
                float age = i < 4 ? rings0[i] : rings1[i - 4];
                if (age < 0.0) continue;
                float x = fract((s + t - age) / 2.6 + 0.5) - 0.5; // from every ledge at once
                surge += exp(-x * x * 160.0) * exp(-age * 0.9) * smoothstep(0.0, 0.08, age);
            }
            surge *= song;
            float thick = a.r * (0.80 + 0.25 * surge) + 0.06 * c.g;
            float shown = smoothstep(0.74 - 0.60 * thick, 1.20 - 0.60 * thick, body + 0.12 * surge + 0.05) * smoothstep(0.0, 0.40, a.r) * (0.70 + 0.30 * streak);
            float relief = 0.22 + 1.05 * smoothstep(0.28, 0.80, body) + 0.45 * (n3 - 0.5) + 0.25 * (n2 - n1);
            float pulse = song * (0.6 * low.x + 0.5 * kick);
            // Mostly dark water, as at night; the light is in its threads, which run down it with the water
            vec3 white = wet * 0.55 * relief * (0.62 + 0.45 * c.g + 0.70 * surge) + GLOW * (hue * (streak * (0.75 + 0.9 * pulse) + 0.12 * relief + 0.40 * surge) + vec3(0.40, 0.50, 0.58) * streak * streak * 0.25);
            col = mix(col, white, clamp(shown * 0.94, 0.0, 1.0));
        }
    }
    { // White water churns where the fall meets the lake: a band of lather that boils and breaks
        vec2 fo = (p - vec2(300.0, 932.0)) / vec2(120.0, 8.0);
        float band = exp(-fo.x * fo.x * 1.5) * exp(-fo.y * fo.y);
        if (band > 0.003) {
            float b1 = texture(grain, vec2(p.x * 0.030 + t * 0.07, p.y * 0.09 - t * 0.4)).b, b2 = texture(grain, vec2(p.x * 0.011 - t * 0.03, p.y * 0.05 + t * 0.2)).r;
            float churn = smoothstep(0.45, 0.80, 0.6 * b1 + 0.4 * b2) * band * (1.0 - l.a * smoothstep(0.944, 0.957, tn.a));
            col = mix(col, vec3(0.16, 0.18, 0.20) * (0.6 + 0.8 * b1) + hue * (0.10 + 0.25 * song * (low.x + kick)), clamp(churn, 0.0, 0.9));
        }
    }
    { // Mist boils up where the fall lands: thick low over the water, rolling up and drifting off with the air,
      // lit from below by the lake's light. It stands about 250 m off: what is nearer hides it.
        vec2 m0 = (p - vec2(330.0, 930.0)) / vec2(230.0, 260.0); float nearWater = exp(-max(m0.y, 0.0) * 6.0);
        float pile = exp(-m0.x * m0.x * 2.2) * smoothstep(-0.95, -0.05, m0.y) * (m0.y > 0.0 ? exp(-m0.y * 9.0) : 1.0);
        vec2 rim = smoothstep(PATCH.xy, PATCH.xy + 60.0, p) * smoothstep(PATCH.zw, PATCH.zw - 60.0, p); pile *= rim.x * rim.y;
        if (pile > 0.002) {
            vec2 roll = vec2(p.x * 0.0042 - t * 0.010, p.y * 0.0050 + t * 0.045);
            vec2 warp = texture(grain, roll * 0.6 + vec2(t * 0.004, 0.0)).rg - 0.5;
            float d1 = texture(grain, roll + warp * 0.35).b, d2 = texture(grain, roll * 2.3 + warp * 0.6 + vec2(0.4, t * 0.03)).g;
            float dense = smoothstep(0.30, 0.85, 0.62 * d1 + 0.38 * d2) * pile * (0.70 + 0.35 * song * (0.6 * low.x + 0.5 * kick));
            float hidden = l.a * smoothstep(0.944, 0.957, tn.a); // trees and rock nearer than the plunge
            dense *= 1.0 - hidden;
            vec3 air_ = vec3(0.030, 0.038, 0.048) * lights.z + hue * (0.06 + 0.10 * nearWater) + hue2 * 0.015;
            col = mix(col, air_, clamp(dense * 0.95, 0.0, 0.85));
        }
    }
#endif

    // What is sung stands in the air over the lake
#ifndef LAKE
    col += written(p);
#endif
    col *= 1.0 - 0.66 * smoothstep(1060.0, 1300.0, p.y);
    col += GLOW * deeper * (1.0 - l.a) * (1.0 - 0.45 * smoothstep(1170.0, 1290.0, p.y)); // not dimmed as much behind what is written
    col *= 1.0 - 0.42 * (1.0 - level) * smoothstep(470.0, 800.0, p.x) * smoothstep(430.0, 540.0, p.y) * smoothstep(850.0, 720.0, p.y);

    col = 1.0 - exp(-col * 2.3);
    col = pow(col, vec3(1.0 / 2.2));
    col += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
