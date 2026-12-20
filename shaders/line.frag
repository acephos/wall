#version 440
// The line of light between the walls: the line, the song so far, the pulse
// that crosses and this machine's node. LinkLine.qml says where they are.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float node;       // x of the node
    float nodeFirst;  // 1: the line runs right from the node, 0: left to it
    float linked;
    float song;
    float head;       // x of how far the song is
    float pulse;      // x of the pulse
    float way;        // 1 rightward, -1 leftward, 0 no pulse
    float near;       // how close the pulse is to the node, 0 to 1
    vec4 ink;
    vec4 accent;
};

const vec4 PALE = vec4(1.0, 0.953, 0.839, 1.0); // #fff3d6
const vec4 DARK = vec4(0.071, 0.063, 0.055, 1.0); // #12100e

vec4 light = vec4(0.0);
void lay(vec4 color, float cover) {
    color *= cover * qt_Opacity;
    light = color + light * (1.0 - color.a);
}

void main() {
    vec2 p = vec2(qt_TexCoord0.x * size.x, (qt_TexCoord0.y - 0.5) * size.y);
    float px = fwidth(p.x);
    float high = abs(p.y);
    // Most of the strip is empty
    if (high > 2.0 && abs(p.x - node) > 24.0 && abs(p.x - (song > 0.5 ? head : pulse)) > 28.0) discard;
    float first = nodeFirst > 0.5 ? node : 0.0;
    float last = nodeFirst > 0.5 ? size.x : node;

    if (high < 2.0) {
        if (p.x > first && p.x < last) {
            float along = (p.x - first) / (last - first);
            // Away: the line fades out before it reaches the other screen.
            if (high < 1.0) lay(linked > 0.5 ? accent * (song > 0.5 ? 0.28 : 0.55) : ink * 0.3 * (nodeFirst > 0.5 ? 1.0 - along : along), 1.0);
            if (song > 0.5 && p.x < head) lay(accent, 1.0);
        }
        float behind = (pulse - p.x) * way;
        if (behind > 0.0 && behind < 420.0) lay(PALE * (1.0 - behind / 420.0), 1.0);
    }
    if (song > 0.5) {
        float d = length(p - vec2(head, 0.0));
        lay(accent * 0.28, clamp(0.5 - (d - 27.0) / px, 0.0, 1.0));
        lay(PALE, clamp(0.5 - (d - 11.0) / px, 0.0, 1.0));
    }
    if (way != 0.0) lay(PALE, clamp(0.5 - (length(p - vec2(pulse, 0.0)) - 5.0) / px, 0.0, 1.0));

    float d = length(p - vec2(node, 0.0));
    lay(accent * 0.32 * near, clamp(0.5 - (d - 23.0) / px, 0.0, 1.0));
    float r = song > 0.5 ? 5.0 : 9.0;
    vec4 fill = linked > 0.5 ? accent : mix(DARK, ink * 0.5, clamp(0.5 + (d - r + 3.0) / px, 0.0, 1.0));
    lay(fill, clamp(0.5 - (d - r) / px, 0.0, 1.0));
    fragColor = light;
}
