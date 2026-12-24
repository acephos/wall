// Which eye is where, how far it is open and where it looks: one place in this
// table for the smallest that there can be, and seven tables side by side.
out vec4 fragColor;
uniform sampler2D cover;

vec3 wet(float x) { // the colors of the irises
    x *= 6.0;
    return x < 1.0 ? vec3(0.72, 0.95, 0.12) : x < 2.0 ? vec3(1.0, 0.36, 0.16) : x < 3.0 ? vec3(0.08, 0.78, 0.92)
        : x < 4.0 ? vec3(1.0, 0.72, 0.10) : x < 5.0 ? vec3(0.95, 0.20, 0.62) : vec3(0.42, 0.34, 1.0);
}

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    int table = at.x / TABLE.x;
    at.x -= table * TABLE.x;
    bool giant = at.y == TABLE.y - 1; // the great eye

    // Blocks split in four, and some of those again; every twenty seconds
    // a block shuts and opens divided another way.
    ivec2 f = at + ivec2(floor(first + 0.5)), block = f >> 2;
    int row = block.y;
    vec2 cell = vec2(f & 3) + 0.5, mid = vec2(block) * 4.0;
    float age = t / 21.0 + four(dice(block, 1)).x, S = 4.0;
    int life = int(floor(age));
    age = fract(age);
    float lids = smoothstep(0.0, 0.028, age) * smoothstep(1.0, 0.980, age);
    uint h = dice(block, life + 10);
    if ((h & 255u) < 176u) {
        S = 2.0;
        vec2 s = step(vec2(S), cell);
        cell -= s * S; mid += s * S;
        block = block * 2 + ivec2(s);
        h = dice(block, life + 400);
        if ((h & 255u) < 84u) {
            S = 1.0;
            s = step(vec2(S), cell);
            mid += s * S;
            block = block * 2 + ivec2(s);
            h = dice(block, life + 800);
        }
    }
    mid += S * 0.5;
    vec4 r = four(pcg(h));
    float band = r.w < 0.25 ? low.y : r.w < 0.5 ? low.z : r.w < 0.75 ? high.x : high.y;
    float tilt = (r.x - 0.5) * 1.5;
    bool mouth = r.w > 0.90 - 0.13 * song && S * SMALL > 100.0;
    vec2 c = giant ? home : whereIs(mid * SMALL - vec2((row & 1) == 0 ? 0.0 : BLOCK * 0.5, 0.0));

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
    if (giant) {
        mouth = false; band = loud; S = 1980.0 / SMALL; tilt = 0.0; open = great.x * 1.02;
        r = four(dice(ivec2(int(t / 60.0), 5), 60)); r.y = fract(r.y * 0.33);
    }

    // The nearest bug
    vec2 spots[4] = vec2[4](bugsA.xy, bugsA.zw, bugsB.xy, bugsB.zw);
    vec2 seen = spots[0];
    float nearest = 1e9;
    for (int k = 0; k < 4; k++) {
        if (there[k] <= 0.0) continue;
        vec2 a = spots[k] - c;
        float d = dot(a, a) / max(there[k], 0.01);
        if (d < nearest) { nearest = d; seen = spots[k]; }
    }
    float wide = S * SMALL;
    if (!giant) open *= 1.0 - 0.75 * exp(-nearest / (wide * wide * 0.16)); // they flinch

    // ---- Colors
    vec3 tint = wet(fract(r.x * 3.7 + r.z)), air = vec3(0.0);
    float own = 0.75 + 0.5 * (giant ? 0.5 : r.y);
    if (song > 0.0) {
        air = texture(cover, c * vec2(1.0 / 3296.0, 1.0 / 1920.0)).rgb;
        float most = max(air.r, max(air.g, air.b));
        tint = mix(tint, mix(tint, air / max(most, 0.2), 0.5), stops.w);
        tint = mix(tint, acid(r.x + turn), song * 0.55); // another color with every hit
        own *= 1.0 - 0.7 * stops.w;
        air *= 0.55 * stops.w;
    }
    tint = mix(tint, vec3(1.0, 0.10, 0.06), alarm * 0.92);

    // ---- Lids: how far the upper and the lower one are from the middle, and what is taken from both
    vec3 lid;
    if (mouth) {
        float say = song > 0.5 ? 0.06 + 1.15 * band + 0.5 * kick : 0.10 + 0.34 * energy * abs(wsin(t * 7.0 + r.x * 9.0) * wsin(t * 2.3 + r.z * 5.0));
        say = max(say, mood.z * 0.8) * lids;
        if (great.y < 8.0) say *= 0.2;
        lid = vec3(0.16 - 0.34 * say, 0.21 + 0.60 * say, 0.10);
    } else {
        lid.y = 0.40 * (0.55 + 0.45 * clamp(open, 0.0, 1.0));
        lid.x = mix(lid.y, -0.60, min(open, 1.15));
        lid.z = 0.0;
    }

    // ---- Where it looks: at the nearest bug, unless they all have a fit
    float cs = cos(tilt), sn = sin(tilt);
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
    float g = sqrt(1.0 - look.y * look.y), z = sqrt(1.0 - dot(look, look));

    // Pupils: round, a cat's, a goat's
    float kind = giant ? 0.0 : r.z, R = giant ? 0.42 : 0.40 + 0.12 * r.z;
    vec2 slit = kind < 0.55 ? vec2(1.0) : kind < 0.8 ? vec2(2.7, 0.72) : vec2(0.75, 2.5);
    float pupil = R * (0.34 + 0.14 * r.x + song * (0.30 * band + 0.26 * kick) + 0.16 * alarm - 0.12 * clamp(lampAt(c).g, 0.0, 1.0));
    float shine = 0.30 + 0.5 * alarm + song * (0.25 + 0.7 * band + 0.6 * kick);

    fragColor = table == 0 ? vec4(mid - vec2(f), cs, sn)
        : table == 1 ? vec4(lid, 2.0 / S)
        : table == 2 ? vec4(air, own)
        : table == 3 ? vec4(tint, pupil)
        : table == 4 ? vec4(z / g, look.x / g, look.y, g)
        : table == 5 ? vec4(shine, r.x, R, float(block.x))
        : vec4(to, slit);
}
