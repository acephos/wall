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
    vec4 leaps;    // the last fish to leap, two to each: seconds since, and where (x over both walls, plus
    vec4 leaps2;   // a fraction that is how far out, see leapY)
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
    vec4 bankAt;   // where the points of the lake before the shores are
    vec2 off;      // this screen's place in the world, and its size
    vec2 size;
    float loud;
    float energy;  // chats at work
    float dance;   // 1 when the fish have found their places to music
};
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
// Where a fish leaps: how far away (meters) and which way it goes, from where over both walls
float leapX(float where) { return floor(where); }
float leapY(float where) { return fract(where) * 400.0; } // World.qml picks it, wherever there is open water
vec2 leapOf(int i) { return i == 0 ? leaps.xy : i == 1 ? leaps.zw : i == 2 ? leaps2.xy : leaps2.zw; }
vec3 leapNeon(float where) { // to music a leaping fish is a creature of light, each its own color
    float h = fract(where * 0.6180339 + 0.37);
    vec3 c = clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
    return mix(c, vec3(1.0), 0.12);
}
float leapWay(float where) { return fract(sin(floor(where) * 12.9898 + 4.1) * 43758.5453) > 0.5 ? 1.0 : -1.0; }
const vec2 PLUNGE = vec2(-147.0, 250.0); // where it meets the lake, in meters
