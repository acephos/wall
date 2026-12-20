// The ribbons: eight of them fall down the portrait wall, turn a quarter circle
// around the middle of the gap, and run out level over the landscape one. Every
// place on them is (lane, u): u follows the bundle, and is the same for all
// eight, so whatever travels along it takes the corner as one front.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;       // seconds into the hour
    float bend;    // 1 turns to the other wall, 0 falls straight down
    float slim;    // 1 squeezed to the edge, out of the way of a song's words
    float part;    // 1 opened for the line that is sung
    float song;    // 1 while music plays
    float energy;  // a comet for every chat at work
    float alarm;   // 1 while a chat waits for its owner
    float head;    // how far the song is, along u
    float kick;    // the last drum hit, dying away
    float voice;   // how hard is being sung
    float phase;   // how far into its step the newest sound is
    float light;   // of all of it
    float tint;    // 1 in the colors of the cover
    vec2 off;      // this screen's place in the world
    vec2 span;     // the part of u it shows
    vec4 waves;    // seconds since the last four drum hits, or -1
    vec4 news;     // x: where it began, z: seconds since, w: kind
    mat4 h0; mat4 h1; mat4 h2; mat4 h3; mat4 h4; mat4 h5; mat4 h6; mat4 h7; // what was heard
};

const float PI = 3.14159265;
const int LANES = 8, ROWS = 132;
const vec2 HUB = vec2(1107.0, 310.0); // the middle of the turn, in the gap
const float NEAR = 40.0, PITCH = 70.0; // from the hub to the first lane, and between lanes
const float ARM = NEAR + PITCH * 4.0;
const float TURN = ARM * PI * 0.5;     // the length of the turn, along u
const float SPEED = 1500.0;            // of sound along the ribbons
// Old chips lose their precision on large angles, late in the hour.
float wsin(float x) { return sin(x - 6.2831853 * floor(x * 0.15915494)); }
