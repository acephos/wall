// The water wall: a modelled mountain and lake, seen by one camera over both
// monitors. model/ builds it and renders what each light alone does to it; here
// the lights are put together again, and all that moves is worked out: the sky,
// the water, the trees. Places are in the world units both walls share.
// What the points of the picture read comes first, in one piece: the chip has that at hand and need not fetch it.
layout(std140) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;       // seconds into the hour
    float song;    // 1 while music plays
    float sung;    // 1 while words stand in the sky
    float voice;
    float kick;    // the last drum, dying away
    float snap;    // the last sharp sound
    float level;   // 1 on the landscape wall
    vec4 box;      // what the pictures of the land cover
    vec4 board;    // where the words stand
    vec4 low;      // eight bands, followed softly, the bass first
    vec4 high;
    vec4 drum;     // how far the drums have things swinging
    vec4 rings0;   // seconds since the last eight drums that reached the water, or -1
    vec4 rings1;
    vec4 pulses[4];  // the ring of light each drum sends over the lake: how far out it is, how thin, how bright
    vec4 surge, surge2, when, when2; // the water it sends down the fall: how much, and when
    vec4 wakes[8];   // the rings where a fish left the water and where it fell back: from where (meters across and away from us), how far out, how thin
    vec4 tips, tips2; // and how much they tip it
    vec4 glowAt[4];  // a fish of light lights the water under it: where, and how small
    vec4 glowOf[4];  // in its color
    // What is the same for the whole picture, worked out once (Stage.lake)
    vec3 hue; float skyLeft;    // the sky's light, and how bright it is over the left
    vec3 hue2; float skyRight;  // the one above it, and over the right
    vec3 clear; float bass;     // the curtains' color, as bright to the eye whatever it is; the light a beat sends into the water
    vec3 core; float more;      // that of their hem, and how much a song adds to it
    vec3 tops; float most;      // that of their tops, and the same
    vec3 airy; float push;      // what they spread into the air; how hard a beat drives the fall
    vec3 between; float lathers; // the bed's color; how much of the light is in the lather
    vec3 deep; float swell1;    // the water itself has the cover's color; where the swells from the fall are in their way
    vec3 glints; float swell2;  // where the sky catches a slope just so
    vec4 veils;                 // on thin cloud
    vec4 hazeLeft, hazeRight;   // on the haze
    vec4 landLeft, landRight, landLake; // on the land, and the glowing lake's on its shore
    vec4 wet;                   // on falling water
    vec4 drops0;   // the last six notes: seconds since, or -1, and where over both walls
    vec4 drops1;
    vec4 drops2;
    vec4 area;     // what this part covers: left, top, right, bottom
    vec4 rays;     // the first ray of the aurora and how many units they span; how large one point of its picture is
    vec3 bankAt; float leaping; // where the points of the lake before the shores are; how many wakes there are
    vec2 off;      // this screen's place in the world, and its size
    vec2 size;
    float loud;
    float energy;  // chats at work
    vec4 leapt[4]; // the last fish to leap: where it was, which way it went, seconds since or -1
    vec4 neons[4]; // to music each is a creature of light, of its own color; a number of its own
    vec4 dusk;     // the water is darker under the small text: from which row of the screen down, over how many, where it bends, how much of it
};
const vec3 DUSK = vec3(4.0, 12.0, 18.0) / 255.0;
float dusked(float x) { return x < dusk.z ? max(x, 0.0) * (0.5725 / dusk.z) * dusk.w : mix(0.5725, 0.6902, (x - dusk.z) / (1.0 - dusk.z)) * dusk.w; } // x: 0 at its top, 1 at its foot
// Time as an angle, kept small: Intel's chip loses the fine part of a large angle, and waves came out in steps
float spin(float k) { return mod(t * k, 6.2831853); }
const float EYE = 6.0, F = 2146.0, CX = 1647.0, HY = 880.0; // as in model/land.py

// Between the bands without corners
float bandAt(float x) {
    float f = clamp(x, 0.0, 1.0) * 7.0, i = floor(f), g = f - i; g = g * g * (3.0 - 2.0 * g);
    int a = int(i), b = min(a + 1, 7);
    return mix(a < 4 ? low[a] : high[a - 4], b < 4 ? low[b] : high[b - 4], g);
}
vec4 noteAt(int k) { return k == 0 ? drops0 : k == 1 ? drops1 : drops2; }
// The picture of the aurora: where it begins and ends. The lake shows more of the sky than the screen does
const vec2 SKY = vec2(-210.0, 1090.0);
const float SIDE = 40.0, RAYS = 1024.0;
const vec4 PATCH = vec4(104.0, 214.0, 650.0, 1092.0); // around the fall and its spray
// Mist boils up where the fall lands: thick low over the water, rolling up and drifting off with the air,
// lit from below by the lake's light. It stands about 250 m off: what is nearer hides it.
float mist(vec2 p, sampler2D grain) {
    if (level > 0.5) return 0.0;
    vec2 m = (p - vec2(330.0, 930.0)) / vec2(230.0, 260.0), rim = smoothstep(PATCH.xy, PATCH.xy + 60.0, p) * smoothstep(PATCH.zw, PATCH.zw - 60.0, p);
    float pile = exp(-m.x * m.x * 2.2) * smoothstep(-0.95, -0.05, m.y) * (m.y > 0.0 ? exp(-m.y * 9.0) : 1.0) * rim.x * rim.y;
    if (pile <= 0.002) return 0.0;
    vec2 roll = vec2(p.x * 0.0042 - t * 0.010, p.y * 0.0050 + t * 0.045), warp = textureLod(grain, roll * 0.6 + vec2(t * 0.004, 0.0), 0.4).rg - 0.5;
    float d1 = textureLod(grain, roll + warp * 0.35, 1.2).b, d2 = textureLod(grain, roll * 2.3 + warp * 0.6 + vec2(0.4, t * 0.03), 2.5).g;
    return smoothstep(0.30, 0.85, 0.62 * d1 + 0.38 * d2) * pile * (0.70 + 0.35 * push);
}
const vec2 PLUNGE = vec2(-147.0, 250.0); // where it meets the lake, in meters
// The night sky without its lights
vec3 plain(vec2 p) {
    float e = clamp((HY - p.y) / HY, 0.0, 1.0);
    float west = exp(-pow((p.x - 2250.0) / 1500.0, 2.0)); // the last of the day, behind the far shore
    vec3 c = mix(vec3(0.0085, 0.0150, 0.0280), vec3(0.0009, 0.0018, 0.0052), smoothstep(0.0, 0.75, e));
    c += west * exp(-e * 8.5) * vec3(0.034, 0.018, 0.015) + west * exp(-e * 4.2) * vec3(0.006, 0.007, 0.016);
    return c;
}
// The air before what is far: it only changes from left to right, and slowly
vec3 airAt(float x) { return plain(vec2(x, HY - 40.0)) * vec3(0.14, 0.17, 0.20) + hazeLeft.rgb * smoothstep(2200.0, 300.0, x) + hazeRight.rgb * smoothstep(900.0, 2900.0, x); }
