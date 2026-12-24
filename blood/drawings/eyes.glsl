// The strange wall: skin full of eyes and mouths, all watching the same bugs
// fly over both monitors. Like world.glsl, everything here depends only on a
// place and the shared clock. The dice are whole numbers, so two graphics
// chips of different makes always throw the same.
layout(std140) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;        // seconds into the hour
    float bond;     // 0 each on its own, 1 the two machines together
    float energy;   // how much is being worked on: one bug for every chat
    float song;     // 1 while music plays
    float alarm;    // 1 while a chat waits for its owner
    vec2 off;       // this screen's place in the world
    vec2 size;
    vec2 home;      // the middle of the great eye
    vec4 low;       // loudness in eight bands
    vec4 high;
    vec4 news;      // a wave with news: x, y, seconds since, kind
    vec4 shade;     // how dark it is behind the text, at four heights
    vec4 stops;     // x and y: where the two middle ones are, z: dimming, w: cover
    vec4 waves;     // music: seconds since the last four hits, or -1
    vec4 strikes;   // and where on the line they struck
    vec2 from;      // x where the player line begins, y how far it may swing
    float lineY;
    float ends;
    float head;     // how far the song is
    float kick;     // the last hit, dying away
    float snap;     // the same for sharp sounds
    float turn;     // a throw of the dice for each hit
    float loud;
    vec4 sing;      // the great mouth: its middle, how open, how hard it sings
    float lipsTall; // half the height of the words in it
    vec2 first;     // the first place of the table of eyes
};

const float PI = 3.14159265;
const float BLOCK = 324.0; // a block of the skin, and a quarter of it: the smallest eye
const float SMALL = 81.0;
const ivec2 TABLE = ivec2(48, 45); // so many places, the last row for the great eye; seven tables side by side
const float RIM = 8.0;     // what is worked out for every few points goes this far beyond the screen
// Old chips lose their precision on large angles, late in the hour.
float turns(float x) { return x - 6.2831853 * floor(x * 0.15915494); }
vec2 turns(vec2 x) { return x - 6.2831853 * floor(x * 0.15915494); }
float wsin(float x) { return sin(turns(x)); }
vec2 wsin(vec2 x) { return sin(turns(x)); }
float wcos(float x) { return cos(turns(x)); }

uint pcg(uint v) {
    v = v * 747796405u + 2891336453u;
    uint w = ((v >> ((v >> 28u) + 4u)) ^ v) * 277803737u;
    return (w >> 22u) ^ w;
}
uint dice(ivec2 c, int k) { return pcg(uint(c.x + 4096) + pcg(uint(c.y + 4096) + pcg(uint(k)))); }
vec4 four(uint h) { return vec4(uvec4(h, h >> 8u, h >> 16u, h >> 24u) & 255u) / 255.0; }

// Where a bug rests before it darts on
vec2 perch(int i, int k) {
    vec2 h = four(dice(ivec2(i, k), 900)).xy;
    float x = 70.0 + 3150.0 * h.x;
    vec2 wide = vec2(x, mix(x > 1060.0 ? 370.0 : 80.0, 1140.0, h.y));
    vec2 here = home + (h - 0.5) * vec2(min(size.x, 1700.0) * 0.86, 820.0);
    return mix(here, wide, bond);
}
vec2 bug(float s, int k) {
    s = s * (0.58 + 0.09 * float(k)) + float(k) * 13.7;
    int i = int(floor(s));
    float f = fract(s), way = smoothstep(0.12, 0.86, f);
    vec2 p = mix(perch(i, k), perch(i + 1, k), way);
    float flight = sin(PI * way);
    p += vec2(wsin(s * 8.3), wcos(s * 6.7)) * 26.0;
    p += vec2(wcos(s * 17.0), wsin(s * 17.0)) * 74.0 * flight;
    // Music throws them about.
    p += song * (30.0 * loud + 60.0 * kick) * vec2(wsin(s * 31.0 + float(k) * 2.0), wcos(s * 27.0 + float(k)));
    return p;
}
// The first is always there, another comes with every chat at work, and all come for a song.
float here(int k) { return k == 0 ? 1.0 : max(song, smoothstep(float(k), float(k) + 0.8, energy * 4.0)); }
vec3 bugColor(int k) {
    return k == 0 ? vec3(0.86, 1.0, 0.36) : k == 1 ? vec3(1.0, 0.48, 0.36) : k == 2 ? vec3(0.38, 0.92, 1.0) : vec3(1.0, 0.42, 0.86);
}
