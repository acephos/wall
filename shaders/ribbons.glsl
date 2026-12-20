// The ribbons: eight of them fall down the portrait wall, turn a quarter circle
// around the middle of the gap, and run out level over the landscape one. Every
// place on them is (lane, u): u follows the bundle, and is the same for all
// eight, so whatever travels along it takes the corner as one front.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;       // seconds into the hour
    float part;    // 1 opened for the line that is sung
    float song;    // 1 while music plays
    float energy;  // a comet for every chat at work
    float alarm;   // 1 while a chat waits for its owner
    float head;    // how far the song is, along u
    float kick;    // the last drum hit, dying away
    float voice;   // how hard is being sung
    float snap;    // the last sharp sound, dying away
    float spark;   // a throw of the dice for it
    float light;   // of all of it
    float tint;    // 1 in the colors of the cover
    vec2 off;      // this screen's place in the world
    vec2 span;     // the part of u it shows
    vec4 waves;    // seconds since the last four drum hits, or -1
    vec4 news;     // x: where it began, z: seconds since, w: kind
    vec4 low;      // loudness now in eight bands, the bass first
    vec4 high;
    vec4 drum;     // how far the drums have the light, middle and heavy ribbons lifted, and all of them aside
    vec4 string0;  // how far the string of the low notes swings in each of its four shapes
    vec4 string1;  // the same for the middle notes
    vec4 string2;  // and the high ones
    vec4 lamp0;    // the last two low notes: how bright, and their pitch
    vec4 lamp1;
    vec4 lamp2;
    vec4 claps;    // the last two: how far they wring, and where along u
};

const float PI = 3.14159265;
const int LANES = 8, ROWS = 190;
const vec2 HUB = vec2(1107.0, 310.0); // the middle of the turn, in the gap
const float NEAR = 40.0, PITCH = 70.0; // from the hub to the first lane, and between lanes
const float ARM = NEAR + PITCH * 4.0;
const float TURN = ARM * PI * 0.5;     // the length of the turn, along u
// The music has the lanes between it: 0 and 1 the treble, 2 to 4 the notes,
// 5 to 7 the bass, so on the wide wall it is stacked as it is written.
// Old chips lose their precision on large angles, late in the hour.
float wsin(float x) { return sin(x - 6.2831853 * floor(x * 0.15915494)); }
float wcos(float x) { return cos(x - 6.2831853 * floor(x * 0.15915494)); }
