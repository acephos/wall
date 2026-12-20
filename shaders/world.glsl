// Both walls look into one world, in wall units, with `t` from the system
// clock. Everything here depends only on a point and that time, so the two
// screens always show the same moment of it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;        // seconds into the hour
    float bond;     // 0 each on its own, 1 the two machines together
    float energy;   // how much is being worked on, 0 to 1
    float song;     // 0 the figures, 1 a song
    float head;     // the song's playhead, in world units
    float lineY;    // the line the strings sound along
    float ends;
    vec2 off;       // this screen's place in the world
    vec2 size;
    vec2 touch;     // between the two fingertips, in the gap between the monitors
    vec2 from;      // x where the strings begin, y how far they may swing
    vec4 halo;      // around the head on this screen when alone: center, radius
    vec4 low;       // loudness in eight bands
    vec4 high;
    vec4 news;      // a wave with news: x, y, seconds since, 1 gold or 2 rose
    vec4 shade;     // how dark the wall is behind the text, at four heights
    vec4 stops;     // x and y: where the two middle ones are, z: dimming over all
    vec4 drips;     // the paint that runs on this screen: center, half width, top, height
};

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

const float SPEED = 1250.0;
// The front of a ring spreading from `o`: x its strength here, y which side.
vec2 ring(vec2 p, vec2 o, float age, float width) {
    if (age < 0.0 || age > 4.2) return vec2(0.0);
    float d = length(p - o) - SPEED * age * (1.0 - 0.06 * age);
    float fade = smoothstep(4.2, 1.2, age) * smoothstep(0.0, 0.12, age);
    return vec2(exp(-d * d / (width * width)) * fade, d / width);
}
// Every full minute a wave leaves the clock; on the hour a stronger one.
float minuteAge() { return mod(t, 60.0); }
float minutePower() { return mod(t, 3600.0) < 30.0 ? 1.8 : 1.0; }
// The clock stands below the painting, and above the cover during a song.
#define CLOCK vec2(540.0, mix(915.0, 240.0, song))
