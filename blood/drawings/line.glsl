// The continuous cross-monitor player & link line.
// style 0: classic calm line
// style 1: clockwork — taut brass harpsichord wire + engraved ticks + rotating sun-wheel playhead
// style 2: prism     — chromatic 3-filament refracted laser fiber + diamond crystal playhead
// style 3: mercury   — a thread of the aurora's light on the lake
// style 4: tectonic  — live volcanic seismograph trace + incandescent magma epicenter playhead
// style 5: synapse   — dual myelinated neural strands firing action potentials + pulsing ganglion playhead

in vec2 qt_TexCoord0;
layout(std140) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float fromX;      // world X offset of this screen
    float node;       // x of this monitor's endpoint node
    float nodeFirst;  // 1: line runs right from node, 0: left to node
    float linked;
    float song;
    float head;       // local x of playhead
    float pulse;      // local x of idle sync pulse
    float way;        // 1 rightward, -1 leftward, 0 none
    float near;       // proximity of idle pulse to node
    float style;      // 0..5
    float t;
    float kick;
    float snap;
    float voice;
    float loud;
    vec4 low;
    vec4 high;
    vec4 string0;
    vec4 string1;
    vec4 string2;
    vec4 waves;
    vec4 claps;
    vec4 ink;
    vec4 accent;
    vec4 vivid; // the cover's strongest color, and how much of it there is
    float tint;
};
